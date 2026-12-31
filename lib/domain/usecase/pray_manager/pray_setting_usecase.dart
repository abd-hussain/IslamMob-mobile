import 'package:islam_app/domain/model/pray_timing.dart';
import 'package:islam_app/domain/repository/pray_manager.dart';
import 'package:islam_app/domain/services/place_clock.dart';
import 'package:islam_app/domain/usecase/pray_manager/pray_calculation_db_parser.dart';
import 'package:islam_app/my_app/locator.dart';
import 'package:islam_mob_adhan/adhan.dart';
import 'package:preferences/preferences.dart';

/// A use case class that manages prayer time settings and configurations.
///
/// This class handles the configuration of prayer time calculations based on
/// user preferences including calculation method, madhab, timezone offset,
/// and high latitude rules. It initializes the prayer manager repository
/// with the specified settings and provides access to prayer times.
class PraySettingUsecase {
  /// The UTC offset for the user's timezone.
  ///
  /// This duration represents the difference between the user's local time
  /// and UTC time, used for accurate prayer time calculations.
  final Duration utcOffset;

  /// The calculation method used for prayer time calculations.
  ///
  /// This string identifier specifies which Islamic calculation method
  /// to use (e.g., "MuslimWorldLeague", "Egyptian", "Karachi", etc.).
  final String calculationMethod;

  /// The madhab (Islamic school of jurisprudence) for prayer calculations.
  ///
  /// This affects the calculation of Asr prayer time. Common values
  /// include "Shafi" and "Hanafi".
  final String madhab;

  /// The rule to apply for high latitude locations.
  ///
  /// This string specifies how to handle prayer time calculations
  /// in locations with extreme daylight variations (e.g., "MiddleOfTheNight",
  /// "SeventhOfTheNight", "TwilightAngle").
  final String highLatitudeRule;

  /// Creates an instance of [PraySettingUsecase] with the specified settings.
  ///
  /// All parameters are required and will be used to configure the
  /// prayer time calculations:
  /// - [madhab]: The Islamic school of jurisprudence
  /// - [calculationMethod]: The prayer time calculation method
  /// - [utcOffset]: The timezone offset from UTC
  /// - [highLatitudeRule]: The rule for high latitude locations
  ///
  /// The constructor automatically initializes the prayer manager
  /// repository with these settings.
  PraySettingUsecase({
    required this.madhab,
    required this.calculationMethod,
    required this.utcOffset,
    required this.highLatitudeRule,
  }) {
    _initalize();
  }
  late PrayManagerRepository _prayManager;

  void _initalize() {
    _prayManager = PrayManagerRepository(
      coordinates: _retrieveCoordinates(),
      utcOffset: utcOffset,
      now: PlaceClock.current.now,
      calculationMethod: PrayDBParser.parseCalculationMethod(calculationMethod),
      madhab: PrayDBParser.parseMadhab(madhab),
      highLatitudeRule: PrayDBParser.parseHighLatitudeRule(highLatitudeRule),
    );
  }

  /// Retrieves the selected coordinates (latitude and longitude) from the Hive box.
  Coordinates _retrieveCoordinates() {
    final double latitude = locator<IslamPreferences>().getValue(
      key: DatabaseFieldLocationConstant.selectedLat,
      defaultValue: 0,
    );
    final double longitude = locator<IslamPreferences>().getValue(
      key: DatabaseFieldLocationConstant.selectedLong,
      defaultValue: 0,
    );

    return Coordinates(latitude, longitude);
  }

  /// Today's times for the settings being edited, without any added minutes.
  ///
  /// The settings screen adds the minutes shown on it, saved or not, so adding
  /// the saved ones here too would count them twice.
  PrayTimingDateTimeModel getPrayTimeWithoutAddedMinutes() {
    final prayerTimes = _prayManager.getPrayerTimes();
    final sunnahTimes = _prayManager.getSunnahTimes(prayerTimes);

    return PrayTimingDateTimeModel(
      fajir: prayerTimes.fajr,
      sunrise: prayerTimes.sunrise,
      dhuhr: prayerTimes.dhuhr,
      asr: prayerTimes.asr,
      maghrib: prayerTimes.maghrib,
      isha: prayerTimes.isha,
      middleOfTheNight: sunnahTimes.middleOfTheNight,
      lastThirdOfTheNight: sunnahTimes.lastThirdOfTheNight,
    );
  }
}
