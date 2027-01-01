import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hijri/hijri_calendar.dart';
import 'package:islam_app/domain/model/pray_timing.dart';
import 'package:islam_app/domain/services/place_clock.dart';
import 'package:islam_app/domain/services/place_refresh_service.dart';
import 'package:islam_app/domain/services/pray_settings_changes.dart';
import 'package:islam_app/domain/usecase/countries_location_manually_usecase.dart';
import 'package:islam_app/domain/usecase/notify_adhan_notification_usecase.dart';
import 'package:islam_app/domain/usecase/pray_manager/pray_usecase.dart';
import 'package:islam_app/domain/usecase/setup_local_notification_when_app_open_usecase.dart';
import 'package:islam_app/l10n/gen/app_localizations.dart';
import 'package:islam_app/my_app/locator.dart';
import 'package:islam_mob_adhan/adhan.dart';
import 'package:preferences/preferences.dart';

import '../../helpers/place_fakes.dart';

const _hours =
    DatabaseFieldPrayCalculationConstant.selectedDifferenceWithUTCHour;
const _zone = DatabaseFieldPrayCalculationConstant.placeZoneOffsets;
const _lastMinutes =
    DatabaseFieldPrayCalculationConstant.lastDeviceUtcOffsetMinutes;
const _code = DatabaseFieldLocationConstant.selectedCountryCode;

const _cairo = (latitude: 30.0444, longitude: 31.2357);
const _jakarta = (latitude: -6.2088, longitude: 106.8456);

/// A country picked from the list in version 2.1.0, with the difference the
/// phone had on that day. Nothing of this version's is recorded.
Map<String, Object> _picked(
  ({double latitude, double longitude}) city, {
  String hours = '3',
}) => {
  ...{...savedAmman}
    ..remove(_lastMinutes)
    ..remove(_zone)
    ..remove(DatabaseFieldPrayCalculationConstant.praySettingsCountryCode),
  _code: '',
  _hours: hours,
  DatabaseFieldLocationConstant.selectedLat: city.latitude,
  DatabaseFieldLocationConstant.selectedLong: city.longitude,
};

/// A phone whose clock goes an hour forward on 25 April 2031.
Duration _summerFromApril25(DateTime time) => Duration(
  hours: time.isBefore(DateTime(2031, 4, 25)) || time.month > 10 ? 2 : 3,
);

PrayTimingDateTimeModel _shownOn(int month, int day) => PrayUsecase(
  specificDate: DateComponents(2031, month, day),
).getAllPrayTimeAsDateTimeForToday();

PrayTimingDateTimeModel _plannedOn(int month, int day) =>
    NotifyAdhanNotificationUsecase().getPrayTimingForSpesificDates(
      listOfDates: [DateTime.utc(2031, month, day)],
    ).single;

/// The real moment of a wall time in a place [hours] ahead of UTC.
DateTime _moment(DateTime wall, int hours) => DateTime.utc(
  wall.year,
  wall.month,
  wall.day,
  wall.hour,
  wall.minute,
).subtract(Duration(hours: hours)).toLocal();

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeLocation location;
  late FakeNotifications notifications;
  late DateTime now;
  late Duration Function(DateTime) offsetAt;

  Future<void> start(Map<String, Object> saved) => registerPlaceServices(
    saved: saved,
    location: location,
    notifications: notifications,
    now: () => now,
    offsetAt: (time) => offsetAt(time),
  );

  Future<void> refresh() => locator<PlaceRefreshService>().refresh();
  PlaceClock clock() => locator<PlaceClock>();
  int timesToldToReload() => locator<PraySettingsChanges>().value;

  setUp(() {
    location = FakeLocation()..here = null;
    notifications = FakeNotifications();
    now = DateTime.utc(2027, 12, 1, 12);
    offsetAt = (_) => const Duration(hours: 3);
  });

  tearDown(() async => locator.reset());

  group('a country picked from the list', () {
    // Picked in an Egyptian summer, +3. In December Egypt is on +2.
    for (final (name, phone) in [
      ('a phone in Cairo', 2),
      ('a phone somewhere else', 3),
    ]) {
      test('on 2.1.0 in summer is not an hour late in winter, $name', () async {
        offsetAt = (_) => Duration(hours: phone);
        await start(_picked(_cairo));

        await refresh();
        await refresh();

        expect(savedValue(_hours, ''), '2');
        expect(timesToldToReload(), 1);
        expect(location.reads, 0);
      });
    }

    test("has its city's clock, on screen and for the reminders", () async {
      await start(_picked(_jakarta));
      await refresh();

      expect(savedValue(_hours, ''), '7');
      expect(clock().wallTimeAt(now), DateTime.utc(2027, 12, 1, 19));
      expect(clock().until(DateTime.utc(2027, 12, 1, 20)).inMinutes, 60);

      final shown = _shownOn(12, 1);
      // Fajr in Jakarta is at about 4 in the morning there.
      expect(shown.fajir.hour, inInclusiveRange(3, 5));
      expect(_plannedOn(12, 1).fajir, _moment(shown.fajir, 7));
    });

    // Version 2.1.0 recorded no difference of its own: 9 is neither the
    // phone's nor Jakarta's.
    for (final (name, recorded) in <(String, Map<String, Object>)>[
      ('in this version', {_lastMinutes: 180}),
      ('in version 2.1.0', {}),
    ]) {
      test('keeps a time difference picked by hand $name', () async {
        await start({..._picked(_jakarta, hours: '9'), ...recorded});

        await refresh();

        expect(savedValue(_hours, ''), '9');
        expect(clock().offsetOn(DateTime(2027, 12)), const Duration(hours: 9));
      });
    }

    testWidgets('has a time zone for every city', (tester) async {
      late BuildContext context;
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: IslamMobLocalizations.localizationsDelegates,
          supportedLocales: IslamMobLocalizations.supportedLocales,
          home: Builder(
            builder: (c) {
              context = c;
              return const SizedBox();
            },
          ),
        ),
      );
      await start(savedAmman);

      final list =
          CountriesLocationManuallyUseCase.getCountriesCitiesLocationManually(
            context,
          );
      for (final place in list) {
        final zone = PlaceClock.zoneOfCity(place.latitude, place.longitude);
        if (place.latitude == 0 && place.longitude == 0) {
          expect(zone, isNull, reason: place.countryName);
        } else {
          expect(zone, isNotNull, reason: place.countryName);
          // Throws for a name the time zone data doesn't know.
          clock().zoneOffset(zone!, now);
        }
      }
    });

    // Catches time zone data inside the app that is wrong or out of date.
    test("knows each listed country's winter and summer time", () async {
      await start(savedAmman);
      // Minutes ahead of UTC in January and in July 2027.
      const expected = <String, (int, int)>{
        'Asia/Kabul': (270, 270),
        'Europe/Tirane': (60, 120),
        'Africa/Algiers': (60, 60),
        'Asia/Baku': (240, 240),
        'Asia/Bahrain': (180, 180),
        'Asia/Dhaka': (360, 360),
        'Asia/Brunei': (480, 480),
        'Africa/Ouagadougou': (0, 0),
        'Africa/Ndjamena': (60, 60),
        'Indian/Comoro': (180, 180),
        'Africa/Djibouti': (180, 180),
        'Africa/Cairo': (120, 180),
        'Africa/Banjul': (0, 0),
        'Africa/Conakry': (0, 0),
        'Asia/Jakarta': (420, 420),
        'Asia/Tehran': (210, 210),
        'Asia/Baghdad': (180, 180),
        'Asia/Amman': (180, 180),
        'Asia/Almaty': (300, 300),
        'Asia/Kuwait': (180, 180),
        'Asia/Bishkek': (360, 360),
        'Asia/Beirut': (120, 180),
        'Africa/Tripoli': (120, 120),
        'Asia/Kuala_Lumpur': (480, 480),
        'Indian/Maldives': (300, 300),
        'Africa/Bamako': (0, 0),
        'Africa/Nouakchott': (0, 0),
        'Africa/Casablanca': (0, 0),
        'Africa/Lagos': (60, 60),
        'Asia/Muscat': (240, 240),
        'Asia/Karachi': (300, 300),
        'Asia/Hebron': (120, 180),
        'Asia/Qatar': (180, 180),
        'Asia/Riyadh': (180, 180),
        'Africa/Dakar': (0, 0),
        'Africa/Mogadishu': (180, 180),
        'Africa/Khartoum': (120, 120),
        'Asia/Damascus': (180, 180),
        'Asia/Dushanbe': (300, 300),
        'Africa/Tunis': (60, 60),
        'Europe/Istanbul': (180, 180),
        'Asia/Ashgabat': (300, 300),
        'Asia/Dubai': (240, 240),
        'Asia/Tashkent': (300, 300),
        'Asia/Aden': (180, 180),
      };

      for (final MapEntry(key: zone, value: (winter, summer))
          in expected.entries) {
        int on(int month) =>
            clock().zoneOffset(zone, DateTime.utc(2027, month, 15)).inMinutes;
        expect((on(1), on(7)), (winter, summer), reason: zone);
      }
    });

    test('Morocco is on GMT since 20 September 2026', () async {
      await start(savedAmman);
      Duration casablanca(DateTime time) =>
          clock().zoneOffset('Africa/Casablanca', time);

      expect(casablanca(DateTime.utc(2026, 7, 15)), const Duration(hours: 1));
      expect(casablanca(DateTime.utc(2026, 9, 21)), Duration.zero);
      expect(casablanca(DateTime.utc(2027, 7, 15)), Duration.zero);
    });
  });

  group('each day has its own clock', () {
    // Egypt's summer time of 2031 starts on Friday 25 April.
    for (final (name, saved, phone) in <(String, Map<String, Object>, bool)>[
      ('Cairo picked from the list', _picked(_cairo, hours: '2'), false),
      (
        "following the phone's clock",
        {
          ...savedAmman,
          _hours: '2',
          _lastMinutes: 120,
          _zone: '120,180',
          DatabaseFieldLocationConstant.selectedLat: _cairo.latitude,
          DatabaseFieldLocationConstant.selectedLong: _cairo.longitude,
        },
        true,
      ),
    ]) {
      test(name, () async {
        now = DateTime.utc(2031, 4, 23, 9);
        offsetAt = phone ? _summerFromApril25 : (_) => const Duration(hours: 3);
        await start(saved);

        final before = _shownOn(4, 24);
        final after = _shownOn(4, 25);
        // The clock on the wall jumps an hour, less the day's own shift.
        int minuteOfDay(DateTime time) => time.hour * 60 + time.minute;
        expect(
          minuteOfDay(after.dhuhr) - minuteOfDay(before.dhuhr),
          inInclusiveRange(58, 61),
        );
        expect(_plannedOn(4, 24).dhuhr, _moment(before.dhuhr, 2));
        expect(_plannedOn(4, 25).dhuhr, _moment(after.dhuhr, 3));
        // The real moments are still a day apart.
        expect(
          _plannedOn(4, 25).fajir.difference(_plannedOn(4, 24).fajir).inMinutes,
          closeTo(24 * 60, 3),
        );
        // The evening before, the countdown to tomorrow's Fajr is true too.
        expect(
          clock().until(after.fajir),
          _moment(after.fajir, 3).difference(now),
        );
      });
    }

    test('in the month calendar', () async {
      now = DateTime.utc(2031, 4, 23, 9);
      offsetAt = _summerFromApril25;
      await start({
        ...savedAmman,
        _hours: '2',
        _lastMinutes: 120,
        _zone: '120,180',
      });

      final month = PrayUsecase().getAllPrayTimeAsDateTimeForPassedMonth(
        HijriCalendar.fromDate(DateTime(2031, 4, 25)),
      );
      // "MM/dd" is the Gregorian date there.
      int dhuhr(String date) {
        final parts = month
            .singleWhere((day) => day.dateHijri == date)
            .zhurTime
            .split(':');
        final hour = int.parse(parts.first) % 12;
        return hour * 60 + int.parse(parts.last);
      }

      // A 12 hour clock: from 11:55 to 12:55 is one hour too.
      expect(
        (dhuhr('04/25') - dhuhr('04/24')) % (12 * 60),
        inInclusiveRange(58, 61),
      );
    });

    testWidgets('in the planned reminders', (tester) async {
      now = DateTime.utc(2031, 4, 23, 9);
      offsetAt = _summerFromApril25;
      await start({
        ...savedAmman,
        _hours: '2',
        _lastMinutes: 120,
        _zone: '120,180',
      });
      late BuildContext context;
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: IslamMobLocalizations.localizationsDelegates,
          supportedLocales: IslamMobLocalizations.supportedLocales,
          home: Builder(
            builder: (c) {
              context = c;
              return const SizedBox();
            },
          ),
        ),
      );

      final plan = locator<SetupLocalNotificationWhenAppOpenUseCase>().call(
        context: context,
      );
      await tester.pump(const Duration(milliseconds: 1));
      await plan;

      expect(
        notifications.scheduled.values,
        containsAll([
          _moment(_shownOn(4, 24).dhuhr, 2),
          _moment(_shownOn(4, 25).dhuhr, 3),
        ]),
      );
    });
  });

  // The place's date can differ from the phone's, which the pause was saved
  // with. The phone's date of each delivery decides.
  testWidgets('"off for today" holds for a picked city in another zone', (
    tester,
  ) async {
    // Late evening on the phone, already the next day in Jakarta.
    now = DateTime.utc(2027, 12, 1, 20);
    await start({
      ..._picked(_jakarta, hours: '7'),
      // 23:00 on 1 December, as the phone on UTC+3 shows it.
      LocalNotificationConstant.disableAllForTodayDate: DateTime(
        2027,
        12,
        1,
        23,
      ).toIso8601String(),
    });
    late BuildContext context;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: IslamMobLocalizations.localizationsDelegates,
        supportedLocales: IslamMobLocalizations.supportedLocales,
        home: Builder(
          builder: (c) {
            context = c;
            return const SizedBox();
          },
        ),
      ),
    );

    final plan = locator<SetupLocalNotificationWhenAppOpenUseCase>().call(
      context: context,
    );
    await tester.pump(const Duration(milliseconds: 1));
    await plan;

    DateTime dhuhr(int day) => _moment(
      PrayUsecase(
        specificDate: DateComponents(2027, 12, day),
      ).getAllPrayTimeAsDateTimeForToday().dhuhr,
      7,
    );
    // Jakarta's Dhuhr of 2 December rings on the phone's 2nd, so it is not
    // paused. Nothing rings on the phone's 1st.
    expect(notifications.scheduled.values, contains(dhuhr(2)));
    expect([
      for (final time in notifications.scheduled.values)
        time.toUtc().add(const Duration(hours: 3)).day,
    ], isNot(contains(1)));
  });

  group('minutes the user added', () {
    const fajr = DatabaseFieldPrayCalculationConstant.selectedTimeFajirMin;
    const isha = DatabaseFieldPrayCalculationConstant.selectedTimeIshaMin;
    const asr = DatabaseFieldPrayCalculationConstant.selectedTimeAsrMin;
    final added = <String, Object>{...savedAmman, fajr: '0', isha: '-3'};

    bool told() => locator<PlaceRefreshService>().minutesCleared.value;

    Future<void> moveTo(String code) async {
      location
        ..here = makkahPosition
        ..details = place(code, 'Country', 'City');
      await refresh();
    }

    test('go back to zero in a new country, and the user is told', () async {
      await start({...added, asr: '5'});

      await moveTo('SA');

      expect(savedValue(fajr, ''), '0');
      expect(savedValue(isha, ''), '0');
      expect(savedValue(asr, ''), '0');
      expect(told(), isTrue);

      await locator<PlaceRefreshService>().dismissMinutesCleared();
      await refresh();
      expect(told(), isFalse);
    });

    // "Unknown" is what the lookup says when it can't tell the country.
    for (final code in ['JO', 'Unknown']) {
      test('stay when the country is $code', () async {
        await start(added);

        await moveTo(code);

        expect(savedValue(isha, ''), '-3');
        expect(savedValue(_code, ''), 'JO');
        expect(told(), isFalse);
      });
    }

    test('stay when only the name of the country arrives late', () async {
      // Set up without internet: the position was saved, the country not.
      await start({
        ...added,
        _code: '',
        DatabaseFieldLocationConstant.selectedLocationByHand: false,
        DatabaseFieldLocationConstant.placeNamePending: true,
      });
      location.details = place('JO', 'Jordan', 'Amman');
      location.here = ammanPosition;

      await refresh();

      expect(savedValue(_code, ''), 'JO');
      expect(savedValue(isha, ''), '-3');
      expect(told(), isFalse);
    });

    test('without any added, there is nothing to tell', () async {
      await start({...savedAmman, fajr: '0'});

      await moveTo('SA');

      expect(told(), isFalse);
    });
  });
}
