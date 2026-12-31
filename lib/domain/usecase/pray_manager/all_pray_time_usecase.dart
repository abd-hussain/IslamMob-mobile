import 'package:intl/intl.dart';
import 'package:islam_app/domain/model/calender.dart';
import 'package:islam_app/domain/model/pray_timing.dart';
import 'package:islam_app/domain/repository/pray_manager.dart';
import 'package:islam_app/domain/services/place_clock.dart';
import 'package:islam_app/domain/usecase/hijri_usecase.dart';
import 'package:islam_app/my_app/locator.dart';
import 'package:islam_mob_adhan/adhan.dart';
import 'package:preferences/preferences.dart';

/// A use case class that handles prayer time calculations and retrieval.
///
/// This class provides functionality to:
/// - Get prayer times for today as DateTime objects
/// - Get prayer times for a range of dates (monthly calendar)
/// - Apply user-configured time adjustments to each prayer
/// - Handle both Islamic prayer times and Sunnah times
class AllPrayTimeUsecase {
  /// The repository responsible for managing prayer time calculations and configurations.
  ///
  /// This repository provides access to prayer time calculations, user preferences,
  /// and location-based prayer time data.
  final PrayManagerRepository prayManager;

  /// Creates an instance of [AllPrayTimeUsecase].
  ///
  /// Requires a [prayManager] repository that provides prayer time calculations
  /// and user configuration data.
  AllPrayTimeUsecase(this.prayManager);

  /// Retrieves all prayer times for today as DateTime objects.
  ///
  /// This method calculates and returns today's prayer times including:
  /// - The five daily prayers (Fajr, Sunrise, Dhuhr, Asr, Maghrib, Isha)
  /// - Sunnah times (Middle of the Night, Last Third of the Night)
  /// - User-configured time adjustments applied to each prayer
  ///
  /// All times are returned as [DateTime] objects with any user-defined
  /// minute adjustments already applied from the database settings.
  ///
  /// Returns a [PrayTimingDateTimeModel] containing all prayer times for today.
  PrayTimingDateTimeModel getAllPrayTimeAsDateTimeForToday() {
    final prayerTimes = prayManager.getPrayerTimes();
    final sunnahTimes = prayManager.getSunnahTimes(prayerTimes);

    return PrayTimingDateTimeModel(
      fajir: prayerTimes.fajr.add(_fajirAddedMinutes()),
      sunrise: prayerTimes.sunrise.add(_sunriseAddedMinutes()),
      dhuhr: prayerTimes.dhuhr.add(_zhurAddedMinutes()),
      asr: prayerTimes.asr.add(_asrAddedMinutes()),
      maghrib: prayerTimes.maghrib.add(_maghribAddedMinutes()),
      isha: prayerTimes.isha.add(_ishaAddedMinutes()),
      middleOfTheNight: sunnahTimes.middleOfTheNight.add(
        _middleOfTheNightAddedMinutes(),
      ),
      lastThirdOfTheNight: sunnahTimes.lastThirdOfTheNight.add(
        _lastThirdOfTheNightAddedMinutes(),
      ),
    );
  }

  /// Retrieves prayer times for a range of dates as a list of calendar models.
  ///
  /// This method calculates prayer times for each day within the specified date range
  /// and returns them formatted as [CalenderModel] objects. Each model contains:
  /// - All five daily prayer times (Fajr, Sunrise, Dhuhr, Asr, Maghrib, Isha)
  /// - Hijri and Gregorian dates
  /// - Day name and today indicator
  /// - User-configured time adjustments applied to each prayer
  ///
  /// Parameters:
  /// - [fromDate]: The start date of the range (inclusive)
  /// - [toDate]: The end date of the range (inclusive)
  /// - [offsetOn]: The UTC difference of each day, where days can differ
  ///   (summer time). Without it the repository's.
  /// - [today]: The date at the place, for the today mark. Without it, the
  ///   saved place's.
  ///
  /// Returns a [List<CalenderModel>] containing prayer times for each day in the range.
  ///
  /// Throws [ArgumentError] if [fromDate] is after [toDate].
  List<CalenderModel> getAllPrayTimeAsDateTimeForMonth({
    required DateTime fromDate,
    required DateTime toDate,
    Duration Function(DateTime day)? offsetOn,
    DateTime? today,
  }) {
    final List<CalenderModel> monthlyPrayerTimes = [];

    // Ensure the `fromDate` is before or equal to `toDate`
    if (fromDate.isAfter(toDate)) {
      throw ArgumentError("fromDate must be before or equal to toDate");
    }

    // Loop through each calendar day in the range
    final lastDay = HijriUsecase.calendarDay(toDate);
    for (
      DateTime currentDate = HijriUsecase.calendarDay(fromDate);
      !currentDate.isAfter(lastDay);
      currentDate = HijriUsecase.calendarDay(currentDate, dayOffset: 1)
    ) {
      final prayerTimes = PrayManagerRepository(
        coordinates: prayManager.coordinates,
        utcOffset: prayManager.utcOffset,
        offsetOn: offsetOn ?? prayManager.offsetOn,
        calculationMethod: prayManager.calculationMethod,
        madhab: prayManager.madhab,
        highLatitudeRule: prayManager.highLatitudeRule,
        specificDate: DateComponents.from(currentDate),
      ).getPrayerTimes();

      // The row's dates are those of its day, never of its Isha, which can
      // fall after midnight.
      final hijriDate = HijriUsecase.getHijriDateForThisDate(currentDate);

      // Add the day's prayer times to the list
      monthlyPrayerTimes.add(
        CalenderModel(
          ishaTime: DateFormat(
            'hh:mm',
          ).format(prayerTimes.isha.add(_ishaAddedMinutes())),
          magribTime: DateFormat(
            'hh:mm',
          ).format(prayerTimes.maghrib.add(_maghribAddedMinutes())),
          asrTime: DateFormat(
            'hh:mm',
          ).format(prayerTimes.asr.add(_asrAddedMinutes())),
          zhurTime: DateFormat(
            'hh:mm',
          ).format(prayerTimes.dhuhr.add(_zhurAddedMinutes())),
          sunriseTime: DateFormat(
            'hh:mm',
          ).format(prayerTimes.sunrise.add(_sunriseAddedMinutes())),
          fajirTime: DateFormat(
            'hh:mm',
          ).format(prayerTimes.fajr.add(_fajirAddedMinutes())),
          dayName: DateFormat('EEEE').format(currentDate),
          dateHijri: DateFormat('MM/dd').format(currentDate),
          dateMilady: "${hijriDate.hMonth}/${hijriDate.hDay}",
          isToday: _isSameDay(currentDate, today ?? PlaceClock.current.now()),
        ),
      );
    }

    return monthlyPrayerTimes;
  }

  bool _isSameDay(DateTime first, DateTime second) =>
      first.year == second.year &&
      first.month == second.month &&
      first.day == second.day;

  Duration _fajirAddedMinutes() {
    final String selectedTimeFajirMin = locator<IslamPreferences>().getValue(
      key: DatabaseFieldPrayCalculationConstant.selectedTimeFajirMin,
      defaultValue: "0",
    );

    return Duration(minutes: int.tryParse(selectedTimeFajirMin) ?? 0);
  }

  Duration _sunriseAddedMinutes() {
    final String selectedTimeSunriseMin = locator<IslamPreferences>().getValue(
      key: DatabaseFieldPrayCalculationConstant.selectedTimeSunriseMin,
      defaultValue: "0",
    );

    return Duration(minutes: int.tryParse(selectedTimeSunriseMin) ?? 0);
  }

  Duration _zhurAddedMinutes() {
    final String selectedTimeZhurMin = locator<IslamPreferences>().getValue(
      key: DatabaseFieldPrayCalculationConstant.selectedTimeZhurMin,
      defaultValue: "0",
    );

    return Duration(minutes: int.tryParse(selectedTimeZhurMin) ?? 0);
  }

  Duration _asrAddedMinutes() {
    final String selectedTimeAsrMin = locator<IslamPreferences>().getValue(
      key: DatabaseFieldPrayCalculationConstant.selectedTimeAsrMin,
      defaultValue: "0",
    );

    return Duration(minutes: int.tryParse(selectedTimeAsrMin) ?? 0);
  }

  Duration _maghribAddedMinutes() {
    final String selectedTimeMaghribMin = locator<IslamPreferences>().getValue(
      key: DatabaseFieldPrayCalculationConstant.selectedTimeMaghribMin,
      defaultValue: "0",
    );

    return Duration(minutes: int.tryParse(selectedTimeMaghribMin) ?? 0);
  }

  Duration _ishaAddedMinutes() {
    final String selectedTimeIshaMin = locator<IslamPreferences>().getValue(
      key: DatabaseFieldPrayCalculationConstant.selectedTimeIshaMin,
      defaultValue: "0",
    );

    return Duration(minutes: int.tryParse(selectedTimeIshaMin) ?? 0);
  }

  Duration _middleOfTheNightAddedMinutes() {
    final String selectedTimeMidnightMin = locator<IslamPreferences>().getValue(
      key: DatabaseFieldPrayCalculationConstant.selectedTimeMidnightMin,
      defaultValue: "0",
    );

    return Duration(minutes: int.tryParse(selectedTimeMidnightMin) ?? 0);
  }

  Duration _lastThirdOfTheNightAddedMinutes() {
    final String
    selectedTimeLast3thOfNightMin = locator<IslamPreferences>().getValue(
      key: DatabaseFieldPrayCalculationConstant.selectedTimeLast3thOfNightMin,
      defaultValue: "0",
    );

    return Duration(minutes: int.tryParse(selectedTimeLast3thOfNightMin) ?? 0);
  }
}
