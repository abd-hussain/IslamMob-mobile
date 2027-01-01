import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islam_app/domain/model/pray_timing.dart';
import 'package:islam_app/domain/sealed/local_notification.dart';
import 'package:islam_app/domain/usecase/notify_adhan_notification_usecase.dart';
import 'package:islam_app/domain/usecase/setup_local_notification_when_app_open_usecase.dart';
import 'package:islam_app/my_app/locator.dart';
import 'package:preferences/preferences.dart';

import '../../helpers/place_fakes.dart';

const _todayPause = LocalNotificationConstant.disableAllForTodayDate;
const _weekPause = LocalNotificationConstant.disableAllForWeekDate;

/// The moment a phone on UTC+[offset] shows this time, whatever the time zone
/// of the machine that runs the test.
DateTime _onPhone(int day, int hour, [int minute = 0, int offset = 3]) =>
    DateTime.utc(2027, 1, day, hour - offset, minute);

/// A pause turned on at this time, as the app saves it: the phone's own clock.
String _pausedAt(int day, int hour, [int minute = 0]) =>
    DateTime(2027, 1, day, hour, minute).toString();

void main() {
  late FakeNotifications notifications;
  late DateTime now;

  /// The phone's difference from UTC, in hours.
  late int phoneOffset;

  setUp(() {
    notifications = FakeNotifications();
    phoneOffset = 3;
    // Friday 1 January 2027 in Amman, before Fajr.
    now = _onPhone(1, 3);
  });

  tearDown(() async => locator.reset());

  Future<void> start(Map<String, Object> changes) => registerPlaceServices(
    saved: {...savedAmman, ...changes},
    location: FakeLocation(),
    notifications: notifications,
    now: () => now,
    offsetAt: (_) => Duration(hours: phoneOffset),
  );

  Future<void> plan(WidgetTester tester) async {
    late BuildContext context;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (c) {
            context = c;
            return const SizedBox();
          },
        ),
      ),
    );
    final done = locator<SetupLocalNotificationWhenAppOpenUseCase>().call(
      context: context,
    );
    await tester.pump(const Duration(milliseconds: 1));
    await done;
  }

  PrayTimingDateTimeModel amman(int day) =>
      locator<NotifyAdhanNotificationUsecase>()
          .getPrayTimingForSpesificDates(listOfDates: [DateTime(2027, 1, day)])
          .single;

  group('where the 62 end between a warning and its adhan', () {
    /// Five prayers, their warnings and the Friday dua.
    const fridayWithWarnings = {
      LocalNotificationConstant.disableSunriseTime: false,
      LocalNotificationConstant.disableQeyamAlLayel: false,
      LocalNotificationConstant.disableJom3aAlkahf: false,
    };

    testWidgets('the adhan is kept, not the warning', (tester) async {
      // 11 on Friday and 10 a day until the 6th make 61: the 62nd is the
      // warning before Fajr on the 7th.
      await start(fridayWithWarnings);

      await plan(tester);

      final fajr = amman(7).fajir;
      final planned = {
        for (final entry in notifications.scheduled.entries)
          entry.value: notifications.types[entry.key]!,
      };
      expect(planned[fajr], const NotificationTypeState.fajir());
      expect(
        planned,
        isNot(contains(fajr.subtract(const Duration(minutes: 15)))),
      );
      // 62 and the two reminders, which now follow that adhan.
      expect(notifications.scheduled, hasLength(64));
      expect(planned.keys, contains(fajr.add(const Duration(hours: 5))));
      expect(planned.keys, contains(fajr.add(const Duration(hours: 10))));
    });

    testWidgets('every warning planned has its adhan', (tester) async {
      await start(fridayWithWarnings);

      await plan(tester);

      final times = notifications.scheduled.values.toSet();
      final warnings = [
        for (final entry in notifications.types.entries)
          if (entry.value is NotificationTypeStateBefore15Minutes)
            notifications.scheduled[entry.key]!,
      ];
      expect(warnings, isNotEmpty);
      for (final warning in warnings) {
        expect(times, contains(warning.add(const Duration(minutes: 15))));
      }
    });
  });

  group('Amman picked by hand, the phone on UTC-5', () {
    /// The listed city, whose clock is 8 hours ahead of this phone.
    const pickedAmman = {
      DatabaseFieldLocationConstant.selectedLocationByHand: true,
      DatabaseFieldLocationConstant.selectedLat: 31.9516,
      DatabaseFieldLocationConstant.selectedLong: 35.9236,
    };

    /// Friday 1 January, 20:00 on the phone: Saturday 04:00 in Amman.
    setUp(() {
      phoneOffset = -5;
      now = _onPhone(1, 20, 0, -5);
    });

    /// The date on the phone when [moment] comes.
    int phoneDay(DateTime moment) =>
        moment.toUtc().subtract(const Duration(hours: 5)).day;

    testWidgets('without a pause, Fajr of the 2nd rings on the 1st', (
      tester,
    ) async {
      await start(pickedAmman);

      await plan(tester);

      expect(phoneDay(amman(2).fajir), 1);
      expect(notifications.scheduled.values, contains(amman(2).fajir));
      expect(notifications.countdowns, [const NotificationTypeState.fajir()]);
    });

    for (final (name, key, firstDay) in [
      ('off for today', _todayPause, 2),
      ('off for one week', _weekPause, 8),
    ]) {
      testWidgets('$name goes by the date the phone delivers', (tester) async {
        await start({...pickedAmman, key: _pausedAt(1, 19, 59)});

        await plan(tester);

        final times = notifications.scheduled.values.toList()..sort();
        expect(phoneDay(times.first), firstDay);
        // Fajr in Amman is still the evening before on this phone, so it is
        // paused; Dhuhr of the same Amman day is back.
        expect(phoneDay(amman(firstDay).fajir), firstDay - 1);
        expect(times, isNot(contains(amman(firstDay).fajir)));
        expect(times, contains(amman(firstDay).dhuhr));
        // The countdown shows at once, and today is paused.
        expect(notifications.countdowns, isEmpty);
      });
    }

    // With every prayer reminder off, only the two "open the app" ones are
    // left, 5 and 10 hours from now.
    const nothingOn = {
      LocalNotificationConstant.disableFajr: false,
      LocalNotificationConstant.disableDuher: false,
      LocalNotificationConstant.disableAsr: false,
      LocalNotificationConstant.disableMagrieb: false,
      LocalNotificationConstant.disableIsha: false,
      LocalNotificationConstant.disableSunriseTime: false,
      LocalNotificationConstant.disableQeyamAlLayel: false,
      LocalNotificationConstant.disableJom3aAlkahf: false,
      LocalNotificationConstant.disableJom3aDo3aa: false,
    };

    testWidgets('off for today also holds the last reminders', (tester) async {
      now = _onPhone(1, 17, 0, -5);
      await start({
        ...pickedAmman,
        ...nothingOn,
        _todayPause: _pausedAt(1, 16),
      });

      await plan(tester);

      // 22:00 on the 1st is paused, 03:00 on the 2nd is not.
      expect(notifications.scheduled.values, [
        now.add(const Duration(hours: 10)),
      ]);
    });

    testWidgets('off for one week also holds the last reminders', (
      tester,
    ) async {
      await start({
        ...pickedAmman,
        ...nothingOn,
        _weekPause: _pausedAt(1, 16),
      });

      await plan(tester);

      expect(notifications.scheduled, isEmpty);
    });
  });
}
