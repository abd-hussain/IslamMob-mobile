import 'package:flutter/material.dart';
import 'package:islam_app/domain/model/quran_copy.dart';
import 'package:islam_app/domain/sealed/high_latitude_method.dart';
import 'package:islam_app/domain/sealed/madhab.dart';
import 'package:islam_app/domain/sealed/pray_calculation_method.dart';
import 'package:islam_app/domain/services/place_clock.dart';
import 'package:islam_app/domain/usecase/pray_country_setting_usecase.dart';
import 'package:islam_app/my_app/locator.dart';
import 'package:location_manager/location_manager.dart';
import 'package:preferences/preferences.dart';

/// A use case class that handles initial user setting configuration.
///
/// This class provides functionality to:
/// - Set up prayer calculation settings based on country
/// - Configure high latitude calculation rules
/// - Set up madhab (Islamic school of jurisprudence) preferences
/// - Configure UTC timezone offset
/// - Manage notification tokens
/// - Set up Quran copy preferences and page mappings
/// - Configure location settings
/// - Set user language preferences
///
/// All settings are automatically determined based on the user's country
/// code and stored in the local database for future use.
class SetupUserSettingUseCase {
  /// Sets up the high latitude calculation rule based on the user's country.
  ///
  /// This method retrieves the user's country code from the database,
  /// determines the appropriate high latitude calculation method for that
  /// country, and saves it to the database.
  ///
  /// High latitude rules are used for locations where normal prayer time
  /// calculations may not work properly due to extreme daylight variations
  /// (e.g., countries near the poles).
  ///
  /// Defaults to Jordan ("JO") if no country code is found.
  static Future<void> setupHighLatitudeRule() async {
    final countryCode = locator<IslamPreferences>().getValue(
      key: DatabaseFieldLocationConstant.selectedCountryCode,
      defaultValue: "JO",
    );

    final PrayHightLatitudeCaluclationState calculationMethod =
        PrayCountrySettingUsecase.setupPraySettingByCountryCode(
          countryCode,
        ).hightLatitudeCaluclationState;

    await locator<IslamPreferences>().setValue(
      key: DatabaseFieldPrayCalculationConstant.selectedHighLatitude,
      value: calculationMethod.toString(),
    );
  }

  /// Sets up the prayer calculation method based on the user's country.
  ///
  /// This method retrieves the user's country code from the database,
  /// determines the appropriate Islamic prayer calculation method for that
  /// country, and saves it to the database.
  ///
  /// Different countries and regions use different calculation methods
  /// (e.g., Muslim World League, Egyptian, Karachi, etc.) based on local
  /// Islamic authorities and geographical considerations.
  ///
  /// Defaults to Jordan ("JO") if no country code is found.
  static Future<void> setupPrayCalculationMethod() async {
    final countryCode = locator<IslamPreferences>().getValue(
      key: DatabaseFieldLocationConstant.selectedCountryCode,
      defaultValue: "JO",
    );

    final PrayCalculationMethodState calculationMethod =
        PrayCountrySettingUsecase.setupPraySettingByCountryCode(
          countryCode,
        ).calculationMethod;

    await locator<IslamPreferences>().setValue(
      key: DatabaseFieldPrayCalculationConstant.selectedCalculationMethod,
      value: calculationMethod.toString(),
    );
  }

  /// Sets up the madhab (Islamic school of jurisprudence) based on the user's country.
  ///
  /// This method retrieves the user's country code from the database,
  /// determines the appropriate madhab for that country, and saves it
  /// to the database.
  ///
  /// The madhab affects certain prayer time calculations, particularly
  /// the Asr prayer time. Common madhabs include Hanafi and Shafi.
  /// Different countries typically follow different madhabs based on
  /// their Islamic scholarly traditions.
  ///
  /// Defaults to Jordan ("JO") if no country code is found.
  static Future<void> setupMadhabByCountryCode() async {
    final countryCode = locator<IslamPreferences>().getValue(
      key: DatabaseFieldLocationConstant.selectedCountryCode,
      defaultValue: "JO",
    );

    final MadhabState calculationMethod =
        PrayCountrySettingUsecase.setupPraySettingByCountryCode(
          countryCode,
        ).madhab;

    await locator<IslamPreferences>().setValue(
      key: DatabaseFieldPrayCalculationConstant.selectedMadhab,
      value: calculationMethod.toString(),
    );
  }

  /// Saves the UTC difference at the first start: the phone's, or after a choice
  /// from the country list the chosen city's.
  static Future<void> setupUTCOffset() async {
    final clock = PlaceClock.current;
    final now = clock.moment();
    final Duration offset = clock.automaticOffset(now);

    // Convert to hours and minutes
    final int hours = offset.inHours;
    final int minutes = offset.inMinutes.remainder(60);

    debugPrint('Current UTC Offset: hours: $hours, minutes: $minutes');

    await locator<IslamPreferences>().saveMultiValue(
      data: {
        DatabaseFieldPrayCalculationConstant.selectedDifferenceWithUTCHour:
            hours.toString(),
        DatabaseFieldPrayCalculationConstant.selectedDifferenceWithUTCMin:
            minutes.toString(),
        DatabaseFieldPrayCalculationConstant.lastDeviceUtcOffsetMinutes:
            offset.inMinutes,
        DatabaseFieldPrayCalculationConstant.placeZoneOffsets: zoneOffsets(
          now.year,
          clock.automaticOffset,
        ),
      },
    );
  }

  /// Tells one time zone from another by its UTC difference in January and in
  /// July: Amman is "180,180", Cairo "120,180". Two places with the same
  /// difference today can still change their clocks differently.
  static String zoneOffsets(int year, Duration Function(DateTime) offsetAt) =>
      '${offsetAt(DateTime(year, 1, 15)).inMinutes},'
      '${offsetAt(DateTime(year, 7, 15)).inMinutes}';

  /// Updates the notification token in storage
  static Future<void> setNotificationToken(String token) async {
    await locator<IslamPreferences>().setValue(
      key: DatabaseFieldConstant.notificationToken,
      value: token,
    );
  }

  /// Updates location details in storage
  static Future<void> setQuranCopyInDB(QuranCopy copyName) async {
    final copyData = {
      DatabaseFieldQuranCopyConstant.quranKaremPrintNameToUse:
          copyName.fileName,
      DatabaseFieldQuranCopyConstant.quranKaremLastPageNumber:
          copyName.lastPageNumber,
      DatabaseFieldQuranCopyConstant.quranKaremJuz2ToPageNumbers:
          copyName.juz2ToPageNumbers,
      DatabaseFieldQuranCopyConstant.quranKaremSorahToPageNumbers:
          copyName.sorahToPageNumbers,
    };
    return locator<IslamPreferences>().saveMultiValue(data: copyData);
  }

  /// Updates location details in storage.
  ///
  /// [pickedByHand] is true for a choice from the country list. Automatic
  /// updates must check [isLocationPickedByHand] before calling this.
  static Future<void> setLocation(
    LocationModel location, {
    bool pickedByHand = false,
  }) async {
    final locationData = {
      DatabaseFieldLocationConstant.selectedLocationByHand: pickedByHand,
      DatabaseFieldLocationConstant.selectedCountryCode: location.countryCode,
      DatabaseFieldLocationConstant.selectedCountry: location.country,
      DatabaseFieldLocationConstant.selectedCity: location.city,
      DatabaseFieldLocationConstant.selectedSubCity: location.subCity,
      DatabaseFieldLocationConstant.selectedStreet: location.street,
      DatabaseFieldLocationConstant.selectedLat: location.latitude,
      DatabaseFieldLocationConstant.selectedLong: location.longitude,
      DatabaseFieldLocationConstant.selectedThoroughfare: location.thoroughfare,
    };

    await locator<IslamPreferences>().saveMultiValue(data: locationData);
  }

  /// Whether the user picked the location from the list, so GPS must not
  /// replace it until location is allowed in setup again.
  static bool isLocationPickedByHand() {
    final preferences = locator<IslamPreferences>();
    final bool? marked = preferences.getValue(
      key: DatabaseFieldLocationConstant.selectedLocationByHand,
      defaultValue: null,
    );
    if (marked != null) return marked;

    // Version 2.1.0 had no mark, but it saved a hand pick without a code.
    final String country = preferences.getValue(
      key: DatabaseFieldLocationConstant.selectedCountry,
      defaultValue: "",
    );
    final String countryCode = preferences.getValue(
      key: DatabaseFieldLocationConstant.selectedCountryCode,
      defaultValue: "",
    );
    return country.isNotEmpty && countryCode.isEmpty;
  }

  /// Sends the user back to the first start, for "Change Location" and
  /// "Factory Reset".
  ///
  /// The minutes added to the prayer times belong to the old place, so they go
  /// back to zero. Returns true when there were any, to tell the user.
  static Future<bool> restartSetup() async {
    const minuteKeys = [
      DatabaseFieldPrayCalculationConstant.selectedTimeFajirMin,
      DatabaseFieldPrayCalculationConstant.selectedTimeSunriseMin,
      DatabaseFieldPrayCalculationConstant.selectedTimeZhurMin,
      DatabaseFieldPrayCalculationConstant.selectedTimeAsrMin,
      DatabaseFieldPrayCalculationConstant.selectedTimeMaghribMin,
      DatabaseFieldPrayCalculationConstant.selectedTimeIshaMin,
      DatabaseFieldPrayCalculationConstant.selectedTimeMidnightMin,
      DatabaseFieldPrayCalculationConstant.selectedTimeLast3thOfNightMin,
    ];
    final preferences = locator<IslamPreferences>();
    final bool hadMinutes = minuteKeys.any((key) {
      final String value = preferences.getValue(key: key, defaultValue: "0");
      return (int.tryParse(value) ?? 0) != 0;
    });

    await preferences.saveMultiValue(
      data: {
        for (final key in minuteKeys) key: "0",
        DatabaseFieldInBoardingStageConstant.finishInBoarding: false,
        DatabaseFieldInBoardingStageConstant.inBoardingStage: 0,
        // Somebody who already had the app is not a friend's new install.
        DatabaseFieldReferralConstant.closed: true,
      },
    );
    return hadMinutes;
  }

  /// Updates the selected language in storage and rebuilds the app
  static Future<void> setLanguage(String langCode) async {
    await locator<IslamPreferences>().setValue(
      key: DatabaseFieldConstant.userLanguageCode,
      value: langCode,
    );
  }
}
