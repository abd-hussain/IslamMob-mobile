import 'package:flutter_test/flutter_test.dart';
import 'package:islam_app/domain/repository/pray_manager.dart';
import 'package:islam_app/domain/sealed/salah_time_state.dart';
import 'package:islam_app/domain/usecase/pray_manager/next_pray_usecase.dart';
import 'package:islam_app/domain/usecase/pray_manager/pray_usecase.dart';
import 'package:islam_app/my_app/locator.dart';
import 'package:islam_mob_adhan/adhan.dart';
import 'package:preferences/preferences.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences/shared_preferences.dart';

const Duration _offset = Duration(hours: 3);

/// The next prayer on Home and Prayer must count the minutes the user added,
/// like the lists and the adhan do.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final manager = PrayManagerRepository(
    coordinates: Coordinates(31.963158, 35.930359),
    utcOffset: _offset,
    specificDate: DateComponents(2026, 12, 29),
  );
  final calculated = manager.getPrayerTimes();

  setUp(() async {
    SharedPreferences.setMockInitialValues({
      DatabaseFieldPrayCalculationConstant.selectedTimeFajirMin: '5',
      DatabaseFieldPrayCalculationConstant.selectedTimeZhurMin: '5',
      DatabaseFieldPrayCalculationConstant.selectedTimeAsrMin: '-10',
      DatabaseFieldPrayCalculationConstant.selectedTimeIshaMin: '5',
    });
    locator.registerSingleton<IslamPreferences>(
      await IslamPreferencesImpl.create(),
    );
  });

  tearDown(() async => locator.reset());

  /// The next prayer when the wall clock shows [time].
  NextPrayUsecase at(DateTime time) =>
      NextPrayUsecase(manager, clock: () => time.subtract(_offset));

  test('a prayer moved later is still to come', () {
    final next = at(calculated.dhuhr.add(const Duration(minutes: 2)));

    expect(next.nextPrayerType(), const SalahTimeState.zhur());
    expect(
      next.nextPrayerTime(),
      calculated.dhuhr.add(const Duration(minutes: 5)),
    );
  });

  test('a prayer moved earlier has already passed', () {
    final next = at(calculated.asr.subtract(const Duration(minutes: 5)));

    expect(next.nextPrayerType(), const SalahTimeState.maghrib());
    expect(next.nextPrayerTime(), calculated.maghrib);
  });

  test('Isha moved later is still to come, then nothing is left', () {
    expect(
      at(calculated.isha.add(const Duration(minutes: 2))).nextPrayerType(),
      const SalahTimeState.isha(),
    );

    final after = at(calculated.isha.add(const Duration(minutes: 6)));
    expect(after.nextPrayerType(), const SalahTimeState.none());
    expect(after.nextPrayerTime(), isNull);
  });

  test('tomorrow\'s Fajr, shown after Isha, has the added minutes', () {
    // A day that has not started yet, so its Fajr is the next prayer.
    final usecase = PrayUsecase(specificDate: DateComponents(2099, 1, 1));

    expect(usecase.getNextPrayType(), const SalahTimeState.fajir());
    expect(
      usecase.getNextPrayTime(),
      usecase.getAllPrayTimeAsDateTimeForToday().fajir,
    );
  });
}
