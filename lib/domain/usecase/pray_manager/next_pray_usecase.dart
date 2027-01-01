import 'package:islam_app/domain/repository/pray_manager.dart';
import 'package:islam_app/domain/sealed/salah_time_state.dart';
import 'package:islam_app/domain/usecase/pray_manager/all_pray_time_usecase.dart';

/// Use case for determining the next Islamic prayer time and type.
///
/// It uses the same times the user sees in the lists and hears in the adhan,
/// so the minutes added in the settings are included.
class NextPrayUsecase {
  /// The prayer manager repository for calculating prayer times.
  final PrayManagerRepository prayManager;

  /// The current moment. Tests replace it.
  final DateTime Function() clock;

  /// Creates a [NextPrayUsecase] with the specified prayer manager.
  NextPrayUsecase(this.prayManager, {this.clock = DateTime.now});

  /// Returns the time of the next prayer, or null when all of the day's
  /// prayers have passed.
  DateTime? nextPrayerTime() => _next()?.time;

  /// Returns the next prayer, sunrise included, or none when all of the day's
  /// prayers have passed.
  SalahTimeState nextPrayerType() =>
      _next()?.type ?? const SalahTimeStateNone();

  /// The earliest of the day's times that is still to come.
  ({SalahTimeState type, DateTime time})? _next() {
    final today = AllPrayTimeUsecase(
      prayManager,
    ).getAllPrayTimeAsDateTimeForToday();
    // Prayer times are the wall clock written as UTC, so "now" must be too.
    final now = clock().toUtc().add(prayManager.utcOffset);

    ({SalahTimeState type, DateTime time})? next;
    for (final candidate in [
      (type: const SalahTimeStateFajir(), time: today.fajir),
      (type: const SalahTimeStateSunrise(), time: today.sunrise),
      (type: const SalahTimeStateZhur(), time: today.dhuhr),
      (type: const SalahTimeStateAsr(), time: today.asr),
      (type: const SalahTimeStateMaghrib(), time: today.maghrib),
      (type: const SalahTimeStateIsha(), time: today.isha),
    ]) {
      if (candidate.time.isAfter(now) &&
          (next == null || candidate.time.isBefore(next.time))) {
        next = candidate;
      }
    }
    return next;
  }
}
