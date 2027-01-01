import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islam_app/domain/sealed/local_notification.dart';
import 'package:islam_app/domain/usecase/setup_local_notification_when_app_open_usecase.dart';
import 'package:islam_app/my_app/locator.dart';
import 'package:islam_app/presentation/pray_notification_setting/bloc/pray_notification_setting_bloc.dart';
import 'package:preferences/preferences.dart';

import '../../helpers/place_fakes.dart';

const _todayPause = LocalNotificationConstant.disableAllForTodayDate;
const _weekPause = LocalNotificationConstant.disableAllForWeekDate;

/// Everything but the five adhans, switched off.
const Map<String, Object> _adhansOnly = {
  LocalNotificationConstant.disableNotificationBefore15Min: false,
  LocalNotificationConstant.disableSunriseTime: false,
  LocalNotificationConstant.disableQeyamAlLayel: false,
  LocalNotificationConstant.disableJom3aAlkahf: false,
  LocalNotificationConstant.disableJom3aDo3aa: false,
};

bool _isOpenTheAppReminder(NotificationTypeState type) =>
    type is NotificationTypeReminderToOpenTheApp1 ||
    type is NotificationTypeReminderToOpenTheApp2;

/// The moment the phone, on UTC+3, shows this time in 2027, whatever the time
/// zone of the machine that runs the test.
DateTime _onPhone(int month, int day, int hour, [int minute = 0]) =>
    DateTime.utc(2027, month, day, hour - 3, minute);

/// A pause turned on as March begins, as the app saves it: the phone's clock.
final String _startOfMarch = DateTime(2027, 3, 1, 0, 30).toString();

void main() {
  late FakeNotifications notifications;

  /// March 2027: Amman keeps one clock all year.
  late DateTime now;

  setUp(() {
    notifications = FakeNotifications();
    // A Monday, half an hour after midnight: the whole day is still ahead.
    now = _onPhone(3, 1, 0, 30);
  });

  tearDown(() async => locator.reset());

  Future<void> start([Map<String, Object> changes = const {}]) =>
      registerPlaceServices(
        saved: {...savedAmman, ...changes},
        location: FakeLocation(),
        notifications: notifications,
        now: () => now,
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

  /// The days of March, on Amman's clock, that have a prayer notification.
  /// Not the machine's clock: GitHub runs on UTC, where an adhan just after
  /// midnight in Amman still falls on the day before.
  Set<int> plannedDays() => {
    for (final entry in notifications.scheduled.entries)
      if (!_isOpenTheAppReminder(notifications.types[entry.key]!))
        entry.value.toUtc().add(const Duration(hours: 3)).day,
  };

  group('what an iPhone keeps', () {
    testWidgets('never more than 64, and the last two are the reminders', (
      tester,
    ) async {
      await start();

      await plan(tester);

      expect(notifications.scheduled, hasLength(64));
      final reminders = [
        for (final entry in notifications.types.entries)
          if (_isOpenTheAppReminder(entry.value))
            notifications.scheduled[entry.key]!,
      ];
      final prayers = [
        for (final entry in notifications.types.entries)
          if (!_isOpenTheAppReminder(entry.value))
            notifications.scheduled[entry.key]!,
      ]..sort();
      expect(prayers, hasLength(62));
      expect(reminders, [
        prayers.last.add(const Duration(hours: 5)),
        prayers.last.add(const Duration(hours: 10)),
      ]);
    });

    testWidgets('the 62 are the soonest ones, with no gap', (tester) async {
      await start();
      await plan(tester);
      final all = [
        for (final entry in notifications.types.entries)
          if (!_isOpenTheAppReminder(entry.value))
            notifications.scheduled[entry.key]!,
      ];

      // The same plan a little later keeps every one that is still ahead.
      now = _onPhone(3, 3, 0, 30);
      await plan(tester);
      final later = notifications.scheduled.values.toSet();

      expect(later, containsAll(all.where((time) => time.isAfter(now))));
    });

    testWidgets('with the adhans alone, two weeks are planned', (tester) async {
      await start(_adhansOnly);

      await plan(tester);

      expect(plannedDays(), {for (var day = 1; day <= 13; day++) day});
      // 12 full days, two of the 13th and the two reminders make 64.
      expect(notifications.scheduled, hasLength(64));
    });
  });

  group('"off for today"', () {
    testWidgets('is still there after planning twice', (tester) async {
      await start({_todayPause: _startOfMarch});

      await plan(tester);
      await plan(tester);

      expect(savedValue(_todayPause, ''), _startOfMarch);
      expect(plannedDays(), isNot(contains(1)));
      expect(plannedDays(), contains(2));
    });

    testWidgets('is over the next day', (tester) async {
      await start({_todayPause: DateTime(2027, 2, 28, 23, 59).toString()});

      await plan(tester);

      expect(savedValue(_todayPause, ''), '');
      expect(plannedDays(), contains(1));
    });
  });

  group('"off for one week"', () {
    // A Thursday: the week must not end on the next Monday.
    final thursday = DateTime(2027, 3, 4, 21);

    testWidgets('holds for seven days from its start', (tester) async {
      now = _onPhone(3, 4, 21);
      await start({_weekPause: thursday.toString()});

      await plan(tester);
      await plan(tester);

      expect(savedValue(_weekPause, ''), thursday.toString());
      // 4 to 10 March are silent; the adhan is back on the 11th.
      expect(plannedDays().reduce((a, b) => a < b ? a : b), 11);
    });

    testWidgets('is still on at the end of the seventh day', (tester) async {
      now = _onPhone(3, 10, 23, 30);
      await start({_weekPause: thursday.toString()});

      await plan(tester);

      expect(savedValue(_weekPause, ''), thursday.toString());
      expect(plannedDays(), isNot(contains(10)));
      expect(plannedDays(), contains(11));
    });

    testWidgets('is over on the eighth day', (tester) async {
      now = _onPhone(3, 11, 0, 30);
      await start({_weekPause: thursday.toString()});

      await plan(tester);

      expect(savedValue(_weekPause, ''), '');
      expect(plannedDays(), contains(11));
    });
  });

  group('the settings screen', () {
    Future<PrayNotificationSettingState> shown() async {
      final bloc = PrayNotificationSettingBloc()
        ..add(
          const PrayNotificationSettingEvent.initialPrayNotificationSettings(),
        );
      await pumpEventQueue();
      final state = bloc.state;
      await bloc.close();
      return state;
    }

    test('shows a running pause after the app planned', () async {
      await start({_todayPause: _startOfMarch, _weekPause: _startOfMarch});

      final state = await shown();

      expect(state.allNotificationForToday, _startOfMarch);
      expect(state.allNotificationForWeekDay, _startOfMarch);
    });

    test('shows a finished pause as off, before any plan', () async {
      await start({
        _todayPause: DateTime(2027, 2, 28, 10).toString(),
        _weekPause: DateTime(2027, 2, 22, 10).toString(),
      });

      final state = await shown();

      expect(state.allNotificationForToday, '');
      expect(state.allNotificationForWeekDay, '');
    });
  });
}
