import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hijri/hijri_calendar.dart';
import 'package:intl/intl.dart';
import 'package:islam_app/domain/model/calender.dart';
import 'package:islam_app/domain/services/place_clock.dart';
import 'package:islam_app/domain/usecase/countries_location_manually_usecase.dart';
import 'package:islam_app/domain/usecase/hijri_usecase.dart';
import 'package:islam_app/domain/usecase/timing_usecase.dart';
import 'package:islam_app/l10n/gen/app_localizations.dart';
import 'package:islam_app/my_app/locator.dart';
import 'package:islam_app/presentation/calender/bloc/calender_bloc.dart';
import 'package:islam_app/presentation/calender/calender_screen.dart';
import 'package:islam_mob_adhan/adhan.dart';
import 'package:preferences/preferences.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences/shared_preferences.dart';

/// Onboarding finished in Amman with a phone on UTC+3.
const _amman = <String, Object>{
  DatabaseFieldLocationConstant.selectedCountryCode: 'JO',
  DatabaseFieldLocationConstant.selectedCountry: 'Jordan',
  DatabaseFieldLocationConstant.selectedLat: 31.9516,
  DatabaseFieldLocationConstant.selectedLong: 35.9236,
  DatabaseFieldPrayCalculationConstant.selectedDifferenceWithUTCHour: '3',
  DatabaseFieldPrayCalculationConstant.selectedDifferenceWithUTCMin: '0',
};

/// Cairo picked from the country list.
Map<String, Object> _pickedCairo({String savedHours = '3'}) => {
  DatabaseFieldLocationConstant.selectedLocationByHand: true,
  DatabaseFieldLocationConstant.selectedCountry: 'مصر',
  DatabaseFieldLocationConstant.selectedLat: 30.0444,
  DatabaseFieldLocationConstant.selectedLong: 31.2357,
  DatabaseFieldPrayCalculationConstant.selectedCalculationMethod:
      'PrayCalculationMethodState.egypt()',
  DatabaseFieldPrayCalculationConstant.selectedDifferenceWithUTCHour:
      savedHours,
  DatabaseFieldPrayCalculationConstant.selectedDifferenceWithUTCMin: '0',
};

Future<void> _save(Map<String, Object> values) async {
  await locator.reset();
  SharedPreferences.setMockInitialValues(values);
  locator
    ..registerSingleton<IslamPreferences>(await IslamPreferencesImpl.create())
    ..registerSingleton<TimingUseCase>(TimingUseCase());
}

Duration _inAmman(DateTime _) => const Duration(hours: 3);

/// London in 2027.
Duration _inLondon(DateTime moment) =>
    !moment.toUtc().isBefore(DateTime.utc(2027, 3, 28, 1)) &&
        moment.toUtc().isBefore(DateTime.utc(2027, 10, 31, 1))
    ? const Duration(hours: 1)
    : Duration.zero;

/// Cairo in 2027.
Duration _inCairo(DateTime moment) =>
    !moment.toUtc().isBefore(DateTime.utc(2027, 4, 29, 22)) &&
        moment.toUtc().isBefore(DateTime.utc(2027, 10, 28, 21))
    ? const Duration(hours: 3)
    : const Duration(hours: 2);

PlaceClock _clock(
  DateTime now, {
  Duration Function(DateTime) offsetAt = _inAmman,
}) => PlaceClock(now: () => now, offsetAt: offsetAt);

Future<CalenderBloc> _open(PlaceClock clock) async {
  final bloc = CalenderBloc(clock: clock)
    ..add(const CalenderEvent.prepareSalahTiming());
  await pumpEventQueue();
  return bloc;
}

Future<void> _send(CalenderBloc bloc, CalenderEvent event) async {
  bloc.add(event);
  await pumpEventQueue();
}

/// The model holds the Gregorian date as `MM/dd` and the Hijri one as `M/d`.
DateTime _gregorian(CalenderModel row, int year) {
  final [month, day] = row.dateHijri.split('/').map(int.parse).toList();
  return DateTime(year, month, day);
}

/// Every row is its own day, in order, with that day's dates and names.
void _expectMonth(CalenderBloc bloc) {
  final year = bloc.state.year;
  final month = bloc.state.month;
  final rows = bloc.state.list;
  final hijri = HijriCalendar();
  final first = hijri.hijriToGregorian(year, month, 1);

  expect(rows.length, hijri.getDaysInMonth(year, month), reason: '$year/$month');
  for (var i = 0; i < rows.length; i++) {
    final day = DateTime(first.year, first.month, first.day + i);
    expect(rows[i].dateMilady, '$month/${i + 1}', reason: '$year/$month');
    expect(rows[i].dateHijri, DateFormat('MM/dd').format(day));
    expect(rows[i].dayName, DateFormat('EEEE').format(day));
  }
}

/// The row's times are those of [offset], worked out apart from the app.
void _expectTimes(
  CalenderModel row,
  DateTime day,
  CalculationParameters params,
  Coordinates coordinates,
  Duration offset,
) {
  params.madhab = Madhab.hanafi;
  final times = PrayerTimes(
    coordinates,
    DateComponents.from(day),
    params,
    utcOffset: offset,
  );
  final format = DateFormat('hh:mm');
  expect(
    [
      row.fajirTime,
      row.sunriseTime,
      row.zhurTime,
      row.asrTime,
      row.magribTime,
      row.ishaTime,
    ],
    [
      times.fajr,
      times.sunrise,
      times.dhuhr,
      times.asr,
      times.maghrib,
      times.isha,
    ].map(format.format).toList(),
    reason: '$day at $offset',
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => _save(_amman));
  tearDown(() => locator.reset());

  group('months', () {
    test('two years of arrows give every month its own days', () async {
      // 14 Rajab 1448.
      final bloc = await _open(_clock(DateTime(2026, 12, 23, 10)));
      addTearDown(bloc.close);
      expect((bloc.state.year, bloc.state.month), (1448, 7));

      final lengths = <int>{};
      var expected = (1448, 7);
      for (var step = 0; step < 24; step++) {
        expect((bloc.state.year, bloc.state.month), expected);
        _expectMonth(bloc);
        lengths.add(bloc.state.list.length);
        await _send(bloc, const CalenderEvent.nextMonth());
        expected = expected.$2 == 12
            ? (expected.$1 + 1, 1)
            : (expected.$1, expected.$2 + 1);
      }
      expect(lengths, {29, 30});

      for (var step = 0; step < 30; step++) {
        await _send(bloc, const CalenderEvent.previousMonth());
        _expectMonth(bloc);
      }
      expect((bloc.state.year, bloc.state.month), (1448, 1));
      await _send(bloc, const CalenderEvent.previousMonth());
      expect((bloc.state.year, bloc.state.month), (1447, 12));
      _expectMonth(bloc);
    });

    test('nothing comes before Muharram 1356', () async {
      final bloc = await _open(_clock(DateTime(1937, 3, 20, 10)));
      addTearDown(bloc.close);
      expect((bloc.state.year, bloc.state.month), (1356, 1));
      expect(bloc.state.hasPreviousMonth, isFalse);

      await _send(bloc, const CalenderEvent.previousMonth());
      expect((bloc.state.year, bloc.state.month), (1356, 1));
      _expectMonth(bloc);
    });

    test('nothing comes after Dhu al-Hijjah 1500', () async {
      final bloc = await _open(_clock(DateTime(2077, 11, 1, 10)));
      addTearDown(bloc.close);
      expect((bloc.state.year, bloc.state.month), (1500, 12));
      expect(bloc.state.hasNextMonth, isFalse);

      await _send(bloc, const CalenderEvent.nextMonth());
      expect((bloc.state.year, bloc.state.month), (1500, 12));
      _expectMonth(bloc);
    });

    test('today is marked on one row, and the date changes at midnight', () async {
      for (final (now, date) in [
        (DateTime(2026, 12, 30, 23, 59), '12/30'),
        (DateTime(2026, 12, 31, 0, 1), '12/31'),
      ]) {
        final bloc = await _open(_clock(now));
        expect(
          bloc.state.list.where((row) => row.isToday).single.dateHijri,
          date,
        );
        await bloc.close();
      }
    });

    test('a row keeps its day when Isha is after midnight', () async {
      await _save({
        ..._amman,
        DatabaseFieldPrayCalculationConstant.selectedTimeIshaMin: '360',
      });
      final bloc = await _open(_clock(DateTime(2027, 2, 8, 10)));
      addTearDown(bloc.close);

      _expectMonth(bloc);
      expect(bloc.state.list.first.dateHijri, '02/08');
      expect(bloc.state.list.first.isToday, isTrue);
    });

    test('a row keeps its day when the calculated Isha is after midnight',
        () async {
      // London in June, with no minutes added: Isha is in the middle of the
      // night, which is after 12 on a summer clock.
      await _save({
        DatabaseFieldLocationConstant.selectedCountryCode: 'GB',
        DatabaseFieldLocationConstant.selectedLat: 51.5074,
        DatabaseFieldLocationConstant.selectedLong: -0.1278,
        DatabaseFieldPrayCalculationConstant.selectedCalculationMethod:
            'PrayCalculationMethodState.muslimWorldLeague()',
        DatabaseFieldPrayCalculationConstant.selectedHighLatitude:
            'PrayHightLatitudeCaluclationState.middleOfTheNight()',
        DatabaseFieldPrayCalculationConstant.selectedDifferenceWithUTCHour: '1',
        DatabaseFieldPrayCalculationConstant.selectedDifferenceWithUTCMin: '0',
      });
      // Muharram 1449, June 2027.
      final bloc = await _open(
        _clock(DateTime(2027, 6, 10, 10), offsetAt: _inLondon),
      );
      addTearDown(bloc.close);
      final params = CalculationMethod.muslimWorldLeague.getParameters()
        ..highLatitudeRule = HighLatitudeRule.middleOfTheNight;
      final coordinates = Coordinates(51.5074, -0.1278);

      _expectMonth(bloc);
      for (final row in bloc.state.list) {
        final day = _gregorian(row, 2027);
        _expectTimes(
          row,
          day,
          params,
          coordinates,
          const Duration(hours: 1),
        );
        final isha = PrayerTimes(
          coordinates,
          DateComponents.from(day),
          params,
          utcOffset: const Duration(hours: 1),
        ).isha;
        expect(
          DateTime(isha.year, isha.month, isha.day),
          DateTime(day.year, day.month, day.day + 1),
          reason: 'Isha of $day is not after midnight',
        );
      }
      expect(
        bloc.state.list.where((row) => row.isToday).single.dateHijri,
        '06/10',
      );
    });
  });

  group('clock changes', () {
    test('a picked city changes its clock on its own day', () async {
      await _save(_pickedCairo());
      // Dhu al-Qi'dah 1448, 8 April to 6 May 2027, seen from a phone in Amman.
      final bloc = await _open(_clock(DateTime(2027, 4, 10, 10)));
      addTearDown(bloc.close);

      for (final row in bloc.state.list) {
        final day = _gregorian(row, 2027);
        // Egypt moves its clocks forward on 30 April 2027.
        final summer = !day.isBefore(DateTime(2027, 4, 30));
        _expectTimes(
          row,
          day,
          CalculationMethod.egyptian.getParameters(),
          Coordinates(30.0444, 31.2357),
          Duration(hours: summer ? 3 : 2),
        );
        expect(row.zhurTime, startsWith(summer ? '12:' : '11:'));
      }
      _expectMonth(bloc);
    });

    test('the phone changes its clock on its own day, after a setup in summer',
        () async {
      // London, set up in summer: the saved difference is one hour.
      await _save({
        DatabaseFieldLocationConstant.selectedLat: 51.5074,
        DatabaseFieldLocationConstant.selectedLong: -0.1278,
        DatabaseFieldPrayCalculationConstant.selectedCalculationMethod:
            'PrayCalculationMethodState.muslimWorldLeague()',
        DatabaseFieldPrayCalculationConstant.selectedDifferenceWithUTCHour: '1',
        DatabaseFieldPrayCalculationConstant.selectedDifferenceWithUTCMin: '0',
      });
      // The month of 31 October 2027, opened in December.
      final bloc = await _open(
        _clock(DateTime(2027, 12, 1, 10), offsetAt: _inLondon),
      );
      addTearDown(bloc.close);
      while (!bloc.state.list.any((row) => row.dateHijri == '10/31')) {
        await _send(bloc, const CalenderEvent.previousMonth());
      }

      _expectMonth(bloc);
      for (final row in bloc.state.list) {
        final day = _gregorian(row, 2027);
        final summer = day.isBefore(DateTime(2027, 10, 31));
        _expectTimes(
          row,
          day,
          CalculationMethod.muslimWorldLeague.getParameters(),
          Coordinates(51.5074, -0.1278),
          Duration(hours: summer ? 1 : 0),
        );
      }
    });

    test('Cairo changes its clock on its own day, after a setup in summer',
        () async {
      // Set up in summer on 2.1.0: the saved difference is three hours.
      await _save({
        DatabaseFieldLocationConstant.selectedCountryCode: 'EG',
        DatabaseFieldLocationConstant.selectedLat: 30.0444,
        DatabaseFieldLocationConstant.selectedLong: 31.2357,
        DatabaseFieldPrayCalculationConstant.selectedCalculationMethod:
            'PrayCalculationMethodState.egypt()',
        DatabaseFieldPrayCalculationConstant.selectedDifferenceWithUTCHour: '3',
        DatabaseFieldPrayCalculationConstant.selectedDifferenceWithUTCMin: '0',
      });
      // The month of 29 October 2027, opened in December.
      final bloc = await _open(
        _clock(DateTime(2027, 12, 1, 10), offsetAt: _inCairo),
      );
      addTearDown(bloc.close);
      while (!bloc.state.list.any((row) => row.dateHijri == '10/29')) {
        await _send(bloc, const CalenderEvent.previousMonth());
      }

      _expectMonth(bloc);
      for (final row in bloc.state.list) {
        final day = _gregorian(row, 2027);
        final summer = day.isBefore(DateTime(2027, 10, 29));
        _expectTimes(
          row,
          day,
          CalculationMethod.egyptian.getParameters(),
          Coordinates(30.0444, 31.2357),
          Duration(hours: summer ? 3 : 2),
        );
      }
    });

    test('a time difference picked by hand stays on every day', () async {
      await _save(_pickedCairo(savedHours: '5'));
      final clock = _clock(DateTime(2027, 4, 10, 10));

      expect(clock.offsetOn(DateTime(2027, 4, 2)), const Duration(hours: 5));
      expect(clock.offsetOn(DateTime(2027, 6, 2)), const Duration(hours: 5));
    });

    test('Morocco stays on GMT after 20 September 2026', () async {
      await _save({
        ..._pickedCairo(),
        DatabaseFieldLocationConstant.selectedLat: 33.5731,
        DatabaseFieldLocationConstant.selectedLong: -7.5898,
      });
      final clock = _clock(DateTime(2026, 12, 30, 10));

      expect(clock.offsetOn(DateTime(2027, 6, 2)), Duration.zero);
    });

    test('today is the picked city\'s date', () async {
      await _save({
        ..._pickedCairo(),
        DatabaseFieldLocationConstant.selectedLat: 13.4549,
        DatabaseFieldLocationConstant.selectedLong: -16.5790,
      });
      // Half past midnight in Amman is still the evening before in Banjul.
      final clock = _clock(DateTime.utc(2026, 12, 30, 21, 30));

      expect(clock.now().day, 30);
      expect(clock.now().hour, 21);
    });

    testWidgets('every country in the list has its city\'s clock', (
      tester,
    ) async {
      late BuildContext context;
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: IslamMobLocalizations.localizationsDelegates,
          supportedLocales: IslamMobLocalizations.supportedLocales,
          home: Builder(
            builder: (builderContext) {
              context = builderContext;
              return const SizedBox();
            },
          ),
        ),
      );

      final places =
          CountriesLocationManuallyUseCase.getCountriesCitiesLocationManually(
            context,
          );
      for (final place in places) {
        // "Other" is nowhere.
        if (place.latitude == 0 && place.longitude == 0) continue;
        expect(
          PlaceClock.zoneOfCity(place.latitude, place.longitude),
          isNotNull,
          reason: place.countryName,
        );
      }
    });
  });

  group('screen', () {
    for (final locale in const [Locale('en'), Locale('ar')]) {
      testWidgets('names, dates and both arrows are right ($locale)', (
        tester,
      ) async {
        // A small phone.
        tester.view.physicalSize = const Size(640, 1136);
        tester.view.devicePixelRatio = 2;
        addTearDown(tester.view.reset);

        // The arrows sit on a picture, which gives them their room once loaded.
        // Loaded before the screen is up, so that no font is fetched for real.
        await tester.pumpWidget(const SizedBox());
        await tester.runAsync(
          () => precacheImage(
            const AssetImage('assets/images/calender.png'),
            tester.element(find.byType(SizedBox)),
          ),
        );

        await tester.pumpWidget(
          MaterialApp(
            locale: locale,
            localizationsDelegates:
                IslamMobLocalizations.localizationsDelegates,
            supportedLocales: IslamMobLocalizations.supportedLocales,
            // The app's own theme, which sizes the arrows.
            theme: ThemeData(useMaterial3: false),
            home: const CalenderScreen(),
          ),
        );
        await tester.pumpAndSettle();
        final localize = await IslamMobLocalizations.delegate.load(locale);
        final material = await GlobalMaterialLocalizations.delegate.load(
          locale,
        );
        final today = HijriUsecase.getHijriDateForThisDate(DateTime.now());
        var year = today.hYear;
        var month = today.hMonth;
        String name(int month) =>
            HijriUsecase.localizedMonthName(localize, month);

        void expectShown() {
          expect(find.text('${name(month)} $year'), findsOneWidget);
          final first = HijriCalendar().hijriToGregorian(year, month, 1);
          final gregorian = DateFormat.MMMM(locale.languageCode).format(first);
          expect(find.text('1 ${name(month)}'), findsOneWidget);
          expect(find.text('${first.day} $gregorian'), findsOneWidget);
          final dayName = locator<TimingUseCase>().localizeDayName(
            context: tester.element(find.byType(ListView)),
            dayName: DateFormat('EEEE').format(first),
          );
          expect(find.text(dayName), findsWidgets);
        }

        final next = find.byTooltip(material.nextMonthTooltip);
        final previous = find.byTooltip(material.previousMonthTooltip);
        expect(tester.getSize(next).shortestSide, greaterThanOrEqualTo(44));
        // In Arabic the month before is on the right.
        expect(
          tester.getCenter(previous).dx > tester.getCenter(next).dx,
          locale.languageCode == 'ar',
        );
        expectShown();

        // Over the end of the year and back.
        for (var step = 0; step < 13; step++) {
          await tester.tap(next);
          await tester.pumpAndSettle();
          if (month == 12) year++;
          month = month % 12 + 1;
          expectShown();
        }
        for (var step = 0; step < 14; step++) {
          await tester.tap(previous);
          await tester.pumpAndSettle();
          if (month == 1) year--;
          month = month == 1 ? 12 : month - 1;
          expectShown();
        }
      });
    }
  });
}
