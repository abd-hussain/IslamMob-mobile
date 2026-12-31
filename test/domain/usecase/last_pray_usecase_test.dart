import 'package:flutter_test/flutter_test.dart';
import 'package:islam_app/domain/model/pray_timing.dart';
import 'package:islam_app/domain/sealed/salah_time_state.dart';
import 'package:islam_app/domain/services/place_clock.dart';
import 'package:islam_app/domain/usecase/pray_manager/pray_usecase.dart';
import 'package:islam_app/my_app/locator.dart';
import 'package:islam_mob_adhan/adhan.dart';
import 'package:preferences/preferences.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _fajr = SalahTimeState.fajir();
const _dhuhr = SalahTimeState.zhur();
const _asr = SalahTimeState.asr();
const _maghrib = SalahTimeState.maghrib();
const _isha = SalahTimeState.isha();

const _minute = Duration(minutes: 1);

/// UTC+7 until 21 June and UTC+8 from 22 June, which is today. It doesn't
/// depend on the time zone of the machine that runs the test.
class _ForwardOn22June extends PlaceClock {
  @override
  DateTime now() => DateTime.utc(2026, 6, 22);

  @override
  Duration offsetOn(DateTime day) => Duration(hours: day.day < 22 ? 7 : 8);
}

/// Saves the settings of a user at [latitude], [longitude].
Future<void> _setUp({
  double latitude = 31.963158,
  double longitude = 35.930359,
  int hoursFromUtc = 3,
  Map<String, Object> more = const {},
}) async {
  SharedPreferences.setMockInitialValues({
    DatabaseFieldLocationConstant.selectedLat: latitude,
    DatabaseFieldLocationConstant.selectedLong: longitude,
    DatabaseFieldPrayCalculationConstant.selectedDifferenceWithUTCHour:
        '$hoursFromUtc',
    DatabaseFieldPrayCalculationConstant.selectedDifferenceWithUTCMin: '0',
    ...more,
  });
  await locator.reset();
  locator.registerSingleton<IslamPreferences>(
    await IslamPreferencesImpl.create(),
  );
}

PrayTimingDateTimeModel _times(int year, int month, int day) => PrayUsecase(
  specificDate: DateComponents(year, month, day),
).getAllPrayTimeAsDateTimeForToday();

/// The answer when the user's clock shows [local].
SalahTimeState _lastAt(DateTime local, {int hoursFromUtc = 3}) =>
    PrayUsecase().getLastPrayType(
      now: local.subtract(Duration(hours: hoursFromUtc)),
    );

void main() {
  group('Last prayer in Amman', () {
    late PrayTimingDateTimeModel today;

    setUp(() async {
      await _setUp();
      today = _times(2026, 12, 28);
    });

    test('changes at each prayer and not a minute before', () {
      final changes = [
        (today.fajir, _isha, _fajr),
        (today.dhuhr, _fajr, _dhuhr),
        (today.asr, _dhuhr, _asr),
        (today.maghrib, _asr, _maghrib),
        (today.isha, _maghrib, _isha),
      ];

      for (final (time, before, after) in changes) {
        expect(_lastAt(time.subtract(_minute)), before, reason: '$time -1');
        expect(_lastAt(time), after, reason: '$time');
        expect(_lastAt(time.add(_minute)), after, reason: '$time +1');
      }
    });

    test('is the same all through each gap between two prayers', () {
      final gaps = [
        (today.fajir, today.dhuhr, _fajr),
        (today.dhuhr, today.asr, _dhuhr),
        (today.asr, today.maghrib, _asr),
        (today.maghrib, today.isha, _maghrib),
        (today.isha, _times(2026, 12, 29).fajir, _isha),
      ];

      for (final (from, to, expected) in gaps) {
        final middle = from.add(to.difference(from) ~/ 2);
        expect(_lastAt(middle), expected, reason: '$middle');
      }
    });

    test('is Isha before midnight, at midnight and after it', () {
      expect(_lastAt(DateTime.utc(2026, 12, 28, 23, 59)), _isha);
      expect(_lastAt(DateTime.utc(2026, 12, 29)), _isha);
      expect(_lastAt(DateTime.utc(2026, 12, 29, 0, 1)), _isha);
      expect(_lastAt(today.middleOfTheNight.add(_minute)), _isha);
      expect(_lastAt(today.lastThirdOfTheNight.add(_minute)), _isha);
    });

    test('is Isha before Fajr on the first day of a year', () {
      expect(_lastAt(DateTime.utc(2027, 1, 1, 0, 30)), _isha);
    });

    test('stays Fajr at sunrise and until Dhuhr', () {
      expect(_lastAt(today.sunrise.subtract(_minute)), _fajr);
      expect(_lastAt(today.sunrise), _fajr);
      expect(_lastAt(today.sunrise.add(_minute)), _fajr);
      expect(_lastAt(today.dhuhr.subtract(_minute)), _fajr);
    });
  });

  test('counts the minutes the user added, as the adhan does', () async {
    await _setUp(
      more: {DatabaseFieldPrayCalculationConstant.selectedTimeMaghribMin: '10'},
    );
    // Includes the 10 added minutes.
    final maghrib = _times(2026, 12, 28).maghrib;

    expect(_lastAt(maghrib.subtract(_minute)), _asr);
    expect(_lastAt(maghrib), _maghrib);
  });

  // A clock that goes forward an hour between yesterday and today. Kashgar's
  // June Isha is near midnight, so the hour shows in the answer.
  test('reads yesterday with its own clock after a clock change', () async {
    await _setUp(latitude: 39.47, longitude: 75.99, hoursFromUtc: 8);
    locator.registerSingleton<PlaceClock>(_ForwardOn22June());
    final isha = _times(2026, 6, 21).isha;
    expect(isha.day, 21);
    expect(isha.add(const Duration(hours: 1)).day, 22);

    // Midnight that begins 22 June, on the new clock.
    expect(_lastAt(DateTime.utc(2026, 6, 22), hoursFromUtc: 8), _isha);
  });

  // Kashgar on China's clock: in June Isha comes after midnight.
  test('is Maghrib after midnight while Isha has not come yet', () async {
    await _setUp(latitude: 39.47, longitude: 75.99, hoursFromUtc: 8);
    final isha = _times(2026, 6, 21).isha;
    expect(isha.day, 22, reason: 'Isha of 21 June falls after midnight');

    SalahTimeState lastAt(DateTime local) => _lastAt(local, hoursFromUtc: 8);

    expect(lastAt(DateTime.utc(2026, 6, 22, 0, 1)), _maghrib);
    expect(lastAt(isha.subtract(_minute)), _maghrib);
    expect(lastAt(isha), _isha);
    expect(lastAt(isha.add(const Duration(hours: 1))), _isha);
  });
}
