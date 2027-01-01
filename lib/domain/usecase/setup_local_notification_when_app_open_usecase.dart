import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:islam_app/domain/model/pray_timing.dart';
import 'package:islam_app/domain/repository/local_notifications.dart';
import 'package:islam_app/domain/sealed/local_notification.dart';
import 'package:islam_app/domain/services/place_clock.dart';
import 'package:islam_app/domain/usecase/adhan_pause.dart';
import 'package:islam_app/domain/usecase/notify_adhan_notification_usecase.dart';
import 'package:islam_app/my_app/locator.dart';
import 'package:preferences/preferences.dart';

/// One prayer-related notification that is due. `warnsOf` is set on a "15
/// minutes before" warning only: the time of the adhan it announces.
typedef _Reminder = ({
  DateTime time,
  NotificationTypeState type,
  DateTime? warnsOf,
});

/// This UseCase schedules up to 64 local notifications, which is all an iPhone
/// keeps:
/// - The 62 soonest prayer-related ones:
///   - Up to 5 prayers x 2 notifications each (main + 15min before) => 10/day
///   - Sunrise (1/day)
///   - Last-third-of-the-night (1/day)
///   - Friday-specific (2 total if it happens on that day)
///   - Repeated over as many days as needed until we reach 62 or hit max days
///   - Where the 62 end between a warning and its adhan, the adhan is kept
/// - 2 final reminders, scheduled after the last prayer notification.
///
/// Nothing is due on a date of the phone that a pause covers.
///
class SetupLocalNotificationWhenAppOpenUseCase {
  final _localNotificationRepository = locator<LocalNotificationRepository>();
  final NotifyAdhanNotificationUsecase _notifyAdhanNotificationUsecase =
      locator<NotifyAdhanNotificationUsecase>();

  /// Maximum number of prayer-related notifications to schedule.
  ///
  /// The system schedules up to 62 prayer notifications, with the final 2 slots
  /// reserved for app reminder notifications.
  static const int maxPrayerNotifications = 62;

  /// Maximum number of days to extend scheduling if notification limit not reached.
  ///
  /// If we haven't reached the 62 notification limit, we'll continue scheduling
  /// for up to this many days (e.g., up to 2 weeks).
  static const int maxDayCount = 14;

  int _notificationCount =
      0; // will increment each time we schedule a notification

  /// We'll store the maximum time we schedule a prayer notification,
  /// so the final 2 reminders can come *after* that.
  DateTime? _lastScheduledTime;

  /// Flag to track if countdown notification has been scheduled for Android.
  ///
  /// Ensures only one countdown notification is scheduled to avoid duplicates.
  bool nextCounttdownNotificationScheduled = false;

  /// The saved starts of the pauses that are still running, or "".
  String _pausedToday = '';
  String _pausedWeek = '';

  static Future<void>? _running;
  static int _latestRequest = 0;
  static BuildContext? _latestContext;

  /// Entry method: cancels existing notifications, then schedules new ones.
  ///
  /// Only one plan runs at a time, so an older one (for the old place) can
  /// never write over a newer one. Requests made together, or while a plan is
  /// running, become one.
  Future<void> call({required BuildContext context}) async {
    final request = ++_latestRequest;
    _latestContext = context;
    // Home and the Prayer tab ask at the same moment: let both arrive, so one
    // plan serves them.
    await Future<void>.delayed(Duration.zero);
    while (_running != null) {
      await _running;
    }

    // Nothing is cancelled unless this request can also schedule again.
    if (!context.mounted) return;
    // A newer request does the same work, if its screen is still there.
    if (request != _latestRequest && (_latestContext?.mounted ?? false)) return;

    final done = Completer<void>();
    _running = done.future;
    try {
      await _plan(context);
    } finally {
      _running = null;
      done.complete();
    }
  }

  Future<void> _plan(BuildContext context) async {
    _notificationCount = 0;
    _lastScheduledTime = null;
    nextCounttdownNotificationScheduled = false;

    // 1. Cancel all existing notifications
    await _localNotificationRepository.cancelAllNotifications();

    // 2. Collect what is due, day by day, until there is enough
    // The place's today, which can be another date than the phone's.
    final today = PlaceClock.current.now();
    final now = PlaceClock.current.moment();
    _pausedToday = await AdhanPause.today.running(
      PlaceClock.current.phoneTimeAt(now),
    );
    _pausedWeek = await AdhanPause.week.running(
      PlaceClock.current.phoneTimeAt(now),
    );

    final due = <_Reminder>[];
    for (
      int dayIndex = 0;
      dayIndex < maxDayCount && due.length < maxPrayerNotifications;
      dayIndex++
    ) {
      // Get prayer timing for this specific day
      final prayTimingForDay = _notifyAdhanNotificationUsecase
          .getPrayTimingForSpesificDates(
            listOfDates: [today.add(Duration(days: dayIndex))],
          );
      if (prayTimingForDay.isEmpty) continue;

      due.addAll(
        _dailyNotifications(prayTimingForDay.first).where(
          (reminder) =>
              reminder.time.isAfter(now) && !_isPaused(reminder.time),
        ),
      );
    }

    // A day can add 14, so the limit counts each notification, soonest first:
    // the next adhans and the two "open the app" reminders are never the ones
    // an iPhone drops.
    due.sort((a, b) => a.time.compareTo(b.time));
    final planned = due.take(maxPrayerNotifications).toList();
    // A warning never takes the place of its own adhan: where the limit falls
    // between the two, the adhan gets the warning's place.
    for (final reminder in due.skip(maxPrayerNotifications)) {
      final warning = planned.indexWhere((it) => it.warnsOf == reminder.time);
      if (warning != -1) planned[warning] = reminder;
    }
    for (final reminder in planned) {
      await _scheduleSingleTimeNotification(
        // ignore: use_build_context_synchronously
        context: context,
        time: reminder.time,
        type: reminder.type,
      );
    }

    // 3. Schedule final 2 reminders AFTER the last scheduled prayer notification
    //    If we never scheduled anything, default to "now" so we at least schedule them.
    final referenceTime = _lastScheduledTime ?? now;
    await _scheduleAppReminders(
      // ignore: use_build_context_synchronously
      context: context,
      referenceDate: referenceTime,
    );
  }

  /// Tests a notification by scheduling it immediately with ID 111.
  ///
  /// This method is used for testing notification functionality. It cancels
  /// any existing notification with ID 111 and then schedules a new test
  /// notification with the specified parameters.
  ///
  /// Parameters:
  /// - [context]: The build context for localization and UI access
  /// - [type]: The type of notification to test
  /// - [soundFileName]: The sound file to play with the notification
  ///
  /// This is typically used in settings or debug screens to allow users
  /// to preview how notifications will appear and sound.
  Future<void> testNotification({
    required BuildContext context,
    required NotificationTypeState type,
    required String soundFileName,
  }) async {
    await _localNotificationRepository.cancelSpesificNotifications(111);
    await _localNotificationRepository.testNotification(
      id: 111,
      type: type,
      // ignore: use_build_context_synchronously
      context: context,
      soundFileName: soundFileName,
    );
  }

  // ---------------------------------------------------------------------------
  //                           DAILY NOTIFICATIONS
  // ---------------------------------------------------------------------------

  /// Every notification the user wants for one day, past ones included.
  List<_Reminder> _dailyNotifications(PrayTimingDateTimeModel model) {
    final before15Min = _isWarningBefore15MinNotificationAllowed();

    // The adhan itself, and the "15 minutes before" warning if allowed.
    List<_Reminder> prayer(DateTime time, NotificationTypeState type) => [
      if (before15Min)
        (
          time: time.subtract(const Duration(minutes: 15)),
          type: const NotificationTypeState.before15Minutes(),
          warnsOf: time,
        ),
      (time: time, type: type, warnsOf: null),
    ];

    final isFriday =
        PlaceClock.current.wallTimeAt(model.sunrise).weekday == DateTime.friday;

    return [
      if (_isFajirNotificationAllowed())
        ...prayer(model.fajir, const NotificationTypeState.fajir()),
      if (_isSunriseNotificationAllowed())
        (
          time: model.sunrise,
          type: const NotificationTypeState.sunrise(),
          warnsOf: null,
        ),
      if (_isZhurNotificationAllowed())
        ...prayer(model.dhuhr, const NotificationTypeState.zuhr()),
      if (_isAsrNotificationAllowed())
        ...prayer(model.asr, const NotificationTypeState.asr()),
      if (_isMagreebNotificationAllowed())
        ...prayer(model.maghrib, const NotificationTypeState.maghrib()),
      if (_isIshaNotificationAllowed())
        ...prayer(model.isha, const NotificationTypeState.isha()),
      if (_isMidNightPrayNotificationAllowed())
        (
          time: model.lastThirdOfTheNight,
          type: const NotificationTypeState.midnight(),
          warnsOf: null,
        ),
      // Friday: Al-Kahf 30 minutes after sunrise, and the hour for do3aa
      // halfway between Asr and Maghrib.
      if (isFriday && _isJom3aAlkahfNotificationAllowed())
        (
          time: model.sunrise.add(const Duration(minutes: 30)),
          type: const NotificationTypeState.jom3aSoratAlKahfReminder(),
          warnsOf: null,
        ),
      if (isFriday && _isJom3aDoaaNotificationAllowed())
        (
          time: _getAverageDate(model.asr, model.maghrib),
          type: const NotificationTypeState.jom3aLastHourForDoaa(),
          warnsOf: null,
        ),
    ];
  }

  // ---------------------------------------------------------------------------
  //                           APP REMINDER NOTIFICATIONS
  // ---------------------------------------------------------------------------

  /// Schedules the final 2 reminders **after** the last prayer notification
  /// we've scheduled. If no notifications were scheduled at all,
  /// we fallback to 'now'.
  Future<void> _scheduleAppReminders({
    required BuildContext context,
    required DateTime referenceDate,
  }) async {
    // Example: 5 and 10 hours after the last scheduled prayer notification
    for (final (hours, type) in const [
      (5, NotificationTypeState.reminderToOpenTheApp1()),
      (10, NotificationTypeState.reminderToOpenTheApp2()),
    ]) {
      final time = referenceDate.add(Duration(hours: hours));
      if (_isPaused(time)) continue;
      await _scheduleSingleTimeNotification(
        // ignore: use_build_context_synchronously
        context: context,
        time: time,
        type: type,
      );
    }
  }

  // ---------------------------------------------------------------------------
  //                            SHARED HELPERS
  // ---------------------------------------------------------------------------

  /// Whether a pause covers the date the phone has at [moment].
  bool _isPaused(DateTime moment) {
    final phone = PlaceClock.current.phoneTimeAt(moment);
    return AdhanPause.today.covers(_pausedToday, phone) ||
        AdhanPause.week.covers(_pausedWeek, phone);
  }

  /// Schedules a single notification if [time] is in the future.
  Future<void> _scheduleSingleTimeNotification({
    required BuildContext context,
    required DateTime time,
    required NotificationTypeState type,
  }) async {
    // The screen that asked was replaced: the new one plans everything again.
    if (!context.mounted) return;

    if (time.isAfter(PlaceClock.current.moment())) {
      await _localNotificationRepository.scheduleNotification(
        id: _notificationCount++,
        type: type,
        scheduledTime: time,
        context: context,
        soundFileName: _getSoundFileName(type),
      );
      // Update our `_lastScheduledTime` to be the max of itself and this time
      if (_lastScheduledTime == null || time.isAfter(_lastScheduledTime!)) {
        _lastScheduledTime = time;
      }

      // Optionally handle countdown on Android. It shows at once, so not while
      // the phone's date today is paused.
      if (defaultTargetPlatform == TargetPlatform.android &&
          context.mounted &&
          !nextCounttdownNotificationScheduled &&
          !_isPaused(PlaceClock.current.moment())) {
        if (type == const NotificationTypeStateFajir() ||
            type == const NotificationTypeStateZuhr() ||
            type == const NotificationTypeStateAsr() ||
            type == const NotificationTypeStateMaghrib() ||
            type == const NotificationTypeStateIsha()) {
          final diff = time.difference(PlaceClock.current.moment());
          final minutes = diff.inMinutes;
          await _localNotificationRepository.countdownNotificationForAndroid(
            id: _notificationCount++,
            // ignore: use_build_context_synchronously
            context: context,
            minites: minutes,
            // As the screens show it.
            nextSalahTime: DateFormat(
              'hh:mm a',
            ).format(PlaceClock.current.wallTimeAt(time)),
            type: type,
            soundFileName: _getSoundFileName(type),
          );
          nextCounttdownNotificationScheduled = true;
        }
      }
    }
  }

  /// Calculates the average of two DateTime values (midpoint).
  DateTime _getAverageDate(DateTime d1, DateTime d2) {
    final ms1 = d1.millisecondsSinceEpoch;
    final ms2 = d2.millisecondsSinceEpoch;
    final averageMs = ((ms1 + ms2) / 2).floor();
    return DateTime.fromMillisecondsSinceEpoch(averageMs);
  }

  // ---------------------------------------------------------------------------
  //                     DATABASE CHECKS FOR ALLOWED NOTIFICATIONS
  // ---------------------------------------------------------------------------

  bool _isFajirNotificationAllowed() => locator<IslamPreferences>().getValue(
    key: LocalNotificationConstant.disableFajr,
    defaultValue: true,
  );

  bool _isSunriseNotificationAllowed() => locator<IslamPreferences>().getValue(
    key: LocalNotificationConstant.disableSunriseTime,
    defaultValue: true,
  );

  bool _isZhurNotificationAllowed() => locator<IslamPreferences>().getValue(
    key: LocalNotificationConstant.disableDuher,
    defaultValue: true,
  );

  bool _isAsrNotificationAllowed() => locator<IslamPreferences>().getValue(
    key: LocalNotificationConstant.disableAsr,
    defaultValue: true,
  );

  bool _isMagreebNotificationAllowed() => locator<IslamPreferences>().getValue(
    key: LocalNotificationConstant.disableMagrieb,
    defaultValue: true,
  );

  bool _isIshaNotificationAllowed() => locator<IslamPreferences>().getValue(
    key: LocalNotificationConstant.disableIsha,
    defaultValue: true,
  );

  bool _isWarningBefore15MinNotificationAllowed() =>
      locator<IslamPreferences>().getValue(
        key: LocalNotificationConstant.disableNotificationBefore15Min,
        defaultValue: true,
      );

  bool _isJom3aAlkahfNotificationAllowed() =>
      locator<IslamPreferences>().getValue(
        key: LocalNotificationConstant.disableJom3aAlkahf,
        defaultValue: true,
      );

  bool _isJom3aDoaaNotificationAllowed() =>
      locator<IslamPreferences>().getValue(
        key: LocalNotificationConstant.disableJom3aDo3aa,
        defaultValue: true,
      );

  bool _isMidNightPrayNotificationAllowed() =>
      locator<IslamPreferences>().getValue(
        key: LocalNotificationConstant.disableQeyamAlLayel,
        defaultValue: true,
      );

  // ---------------------------------------------------------------------------
  //                     DATABASE GET NOTIFICATIONS Sound
  // ---------------------------------------------------------------------------

  String _getSoundFileName(NotificationTypeState type) {
    switch (type) {
      case NotificationTypeStateFajir():
        return _fajirNotificationSound();
      case NotificationTypeStateZuhr():
        return _zhurNotificationSound();
      case NotificationTypeStateAsr():
        return _asrNotificationSound();
      case NotificationTypeStateMaghrib():
        return _magreebNotificationSound();
      case NotificationTypeStateIsha():
        return _ishaNotificationSound();
      case NotificationTypeStateBefore15Minutes():
        return "warning";
      case NotificationTypeStateSunrise():
        return "sunrise";
      default:
        return "";
    }
  }

  String _fajirNotificationSound() => locator<IslamPreferences>().getValue(
    key: DatabaseNotificationSoundConstant.fajirNotification,
    defaultValue: "adhan1",
  );

  String _zhurNotificationSound() => locator<IslamPreferences>().getValue(
    key: DatabaseNotificationSoundConstant.zhurNotification,
    defaultValue: "adhan2",
  );

  String _asrNotificationSound() => locator<IslamPreferences>().getValue(
    key: DatabaseNotificationSoundConstant.asrNotification,
    defaultValue: "adhan3",
  );

  String _magreebNotificationSound() => locator<IslamPreferences>().getValue(
    key: DatabaseNotificationSoundConstant.maghribNotification,
    defaultValue: "adhan4",
  );

  String _ishaNotificationSound() => locator<IslamPreferences>().getValue(
    key: DatabaseNotificationSoundConstant.ishaNotification,
    defaultValue: "adhan5",
  );
}
