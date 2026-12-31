import 'package:islam_app/domain/repository/pray_manager.dart';
import 'package:islam_app/domain/sealed/salah_time_state.dart';
import 'package:islam_app/domain/usecase/pray_manager/all_pray_time_usecase.dart';
import 'package:islam_mob_adhan/adhan.dart';

/// Finds the last prayer whose time has come, for the azkar after prayer.
///
/// Sunrise, the middle and the last third of the night are not prayers, so
/// Fajr stays the last prayer until Dhuhr, and Isha until Fajr.
class LastPrayUsecase {
  final PrayManagerRepository prayManager;

  LastPrayUsecase(this.prayManager);

  /// [now] is the moment to answer for; the default is this moment.
  SalahTimeState lastPrayerType({DateTime? now}) {
    // The same clock as the prayer times: UTC plus the saved difference.
    final localNow = (now ?? DateTime.now()).toUtc().add(prayManager.utcOffset);

    // Yesterday is needed before Fajr, and where Isha falls after midnight.
    final prayers = [
      ..._prayersOf(localNow.subtract(const Duration(days: 1))),
      ..._prayersOf(localNow),
    ];

    return prayers
        .lastWhere(
          (prayer) => !prayer.$2.isAfter(localNow),
          orElse: () => prayers.first,
        )
        .$1;
  }

  /// The five prayers of [day] in order, with the minutes the user added.
  List<(SalahTimeState, DateTime)> _prayersOf(DateTime day) {
    final times = AllPrayTimeUsecase(
      PrayManagerRepository(
        coordinates: prayManager.coordinates,
        utcOffset: prayManager.utcOffset,
        // Yesterday's own clock: summer time can start between the two days.
        offsetOn: prayManager.offsetOn,
        calculationMethod: prayManager.calculationMethod,
        madhab: prayManager.madhab,
        highLatitudeRule: prayManager.highLatitudeRule,
        specificDate: DateComponents.from(day),
      ),
    ).getAllPrayTimeAsDateTimeForToday();

    return [
      (const SalahTimeState.fajir(), times.fajir),
      (const SalahTimeState.zhur(), times.dhuhr),
      (const SalahTimeState.asr(), times.asr),
      (const SalahTimeState.maghrib(), times.maghrib),
      (const SalahTimeState.isha(), times.isha),
    ];
  }
}
