import 'package:flutter_test/flutter_test.dart';
import 'package:hijri/hijri_calendar.dart';
import 'package:islam_app/domain/repository/pray_manager.dart';
import 'package:islam_app/domain/usecase/hijri_usecase.dart';
import 'package:islam_app/domain/usecase/pray_manager/all_pray_time_usecase.dart';
import 'package:islam_app/domain/usecase/timing_usecase.dart';
import 'package:islam_app/my_app/locator.dart';
import 'package:islam_mob_adhan/adhan.dart';
import 'package:preferences/preferences.dart';

import '../../helpers/memory_preferences.dart';

String dayMonthYear(HijriCalendar date) =>
    '${date.hDay}/${date.hMonth}/${date.hYear}';

void main() {
  late MemoryPreferences preferences;

  setUp(() {
    preferences = MemoryPreferences();
    locator.registerSingleton<IslamPreferences>(preferences);
  });

  tearDown(() => locator.reset());

  AllPrayTimeUsecase makkahTimes() => AllPrayTimeUsecase(
    PrayManagerRepository(
      coordinates: Coordinates(21.4225, 39.8262),
      utcOffset: const Duration(hours: 3),
      calculationMethod: CalculationMethod.ummAlQura,
    ),
  );

  group('Umm al-Qura date', () {
    test('matches the dates the team has checked', () {
      expect(
        dayMonthYear(
          HijriUsecase.getHijriDateForThisDate(DateTime(2026, 12, 29)),
        ),
        '20/7/1448',
      );
      expect(
        dayMonthYear(
          HijriUsecase.getHijriDateForThisDate(DateTime(2027, 2, 8)),
        ),
        '1/9/1448',
      );
      // Eid al-Fitr and Eid al-Adha 1448, as Umm al-Qura calculates them.
      expect(
        dayMonthYear(
          HijriUsecase.getHijriDateForThisDate(DateTime(2027, 3, 9)),
        ),
        '1/10/1448',
      );
      expect(
        dayMonthYear(
          HijriUsecase.getHijriDateForThisDate(DateTime(2027, 5, 16)),
        ),
        '10/12/1448',
      );
    });

    test('is the same from the first to the last minute of a day', () {
      for (final time in [
        DateTime(2026, 12, 29),
        DateTime(2026, 12, 29, 23, 59),
      ]) {
        expect(
          dayMonthYear(HijriUsecase.getHijriDateForThisDate(time)),
          '20/7/1448',
        );
      }
    });

    test('a day offset is counted in calendar days, also over clock changes', () {
      // Just before and after midnight on every day of two years, which holds
      // every clock change of the zone the test runs in.
      for (var day = 1; day <= 730; day++) {
        for (final (hour, minute) in [(0, 30), (23, 30)]) {
          final now = DateTime(2026, 1, day, hour, minute);
          final timing = TimingUseCase(now: () => now);
          for (var offset = -3; offset <= 4; offset++) {
            final expected = DateTime(2026, 1, day + offset, 12);
            final shown = timing.getDateWithDayOffset(dayOffset: offset);
            expect(
              (shown.year, shown.month, shown.day),
              (expected.year, expected.month, expected.day),
              reason: '$now $offset',
            );
            expect(
              dayMonthYear(timing.getHijriDateWithDayOffset(dayOffset: offset)),
              dayMonthYear(HijriCalendar.fromDate(expected)),
              reason: '$now $offset',
            );
          }
        }
      }
    });
  });

  group('calendar screen', () {
    test('month names match the ones the arrows step through', () {
      for (var month = 1; month <= 12; month++) {
        final date = HijriCalendar()
          ..hYear = 1448
          ..hMonth = month;
        expect(HijriUsecase.getMonthNames()[month - 1], date.getLongMonthName());
      }
    });

    test('every month picked with the arrows has all its own days', () {
      for (final name in HijriUsecase.getMonthNames()) {
        final month = HijriUsecase.getHijriDateFromMonthName(name);
        final last = HijriUsecase.getLastDayNumberForThisMonth(month);
        final first = month.hijriToGregorian(month.hYear, month.hMonth, 1);
        final after = HijriUsecase.getHijriDateForThisDate(
          DateTime(first.year, first.month, first.day + last),
        );

        expect(after.hDay, 1, reason: '$name has $last days');
        expect(after.hMonth, month.hMonth % 12 + 1, reason: name);
      }
    });

    test('shows the date Home shows, on the row marked as today', () {
      final today = DateTime.now();
      final rows = makkahTimes().getAllPrayTimeAsDateTimeForMonth(
        fromDate: DateTime(today.year, today.month, today.day - 2),
        toDate: DateTime(today.year, today.month, today.day + 2),
      );
      final home = TimingUseCase().getHijriDateWithDayOffset(dayOffset: 0);

      final marked = rows.where((row) => row.isToday).single;
      expect(marked.dateMilady, '${home.hMonth}/${home.hDay}');
    });

    test('keeps each day on its own date when Isha is after midnight', () {
      // Added minutes push Isha into the next day, as high latitudes can.
      preferences.values[DatabaseFieldPrayCalculationConstant
              .selectedTimeIshaMin] =
          '360';

      final rows = makkahTimes().getAllPrayTimeAsDateTimeForMonth(
        fromDate: DateTime(2027, 2, 8),
        toDate: DateTime(2027, 2, 9),
      );

      // dateMilady holds the Hijri date and dateHijri the Gregorian one.
      expect(rows.map((row) => row.dateMilady), ['9/1', '9/2']);
      expect(rows.map((row) => row.dateHijri), ['02/08', '02/09']);
      expect(rows.map((row) => row.dayName), ['Monday', 'Tuesday']);
    });

    test('lists every day once over a whole year', () {
      final rows = makkahTimes().getAllPrayTimeAsDateTimeForMonth(
        fromDate: DateTime(2027),
        toDate: DateTime(2027, 12, 31),
      );

      expect(rows.length, 365);
      expect(rows.map((row) => row.dateHijri).toSet().length, 365);
    });
  });
}
