import 'dart:async';

import 'package:islam_app/domain/services/pray_settings_changes.dart';
import 'package:islam_app/domain/usecase/country_pray_settings_usecase.dart';
import 'package:islam_app/domain/usecase/setup_user_setting_usecase.dart';
import 'package:islam_app/my_app/locator.dart';
import 'package:location_manager/location_manager.dart';
import 'package:logger_manager/logger_manager.dart';
import 'package:preferences/preferences.dart';

/// Keeps the saved place and UTC difference true to the phone.
///
/// When something the prayer times depend on changed, it tells
/// [PraySettingsChanges]: the screens are then built again with the new times,
/// and they plan the reminders again.
class PlaceRefreshService {
  PlaceRefreshService({
    LocationManagerBase? location,
    DateTime Function()? now,
    Duration Function(DateTime)? offsetAt,
  }) : _location = location ?? LocationManagerBase(),
       _now = now ?? DateTime.now,
       _offsetAt = offsetAt ?? ((time) => time.toLocal().timeZoneOffset);

  /// Closer than this to the saved place, the times are the same: nothing is
  /// looked up, saved or planned again.
  static const double movedMeters = 3000;

  final LocationManagerBase _location;
  final DateTime Function() _now;

  /// The phone's UTC difference at a given moment.
  final Duration Function(DateTime) _offsetAt;

  Future<void>? _running;
  bool _again = false;
  bool _mayAsk = true;
  DateTime? _day;

  IslamPreferences get _preferences => locator<IslamPreferences>();

  /// Whether the location may be read, for the notice on Home.
  ///
  /// Only the first call may ask for it (and, when it was refused for good,
  /// open the phone's settings). Later calls only look, so a screen that is
  /// built again never sends the user away.
  Future<bool> checkPermission() async {
    // Used up by the first call, whatever its answer.
    final mayAsk = _mayAsk;
    _mayAsk = false;
    try {
      final had = await _location.hasPermission();
      if (had || !mayAsk) return had;
      final granted = await _location.checkLocationPermission();
      if (granted) unawaited(refresh());
      return granted;
    } catch (e) {
      LoggerManagerBase.logErrorMessage(
        error: e,
        message: 'Location permission check failed',
      );
      return false;
    }
  }

  /// Looks at where the phone is. Never asks the user anything and never throws.
  ///
  /// A call made while one is running makes it look once more afterwards.
  Future<void> refresh() {
    if (_running != null) {
      _again = true;
      return _running!;
    }
    return _running = _refreshUntilDone().whenComplete(() => _running = null);
  }

  Future<void> _refreshUntilDone() async {
    do {
      _again = false;
      try {
        await _refreshOnce();
      } catch (e) {
        LoggerManagerBase.logErrorMessage(
          error: e,
          message: 'Place refresh failed',
        );
      }
    } while (_again);
  }

  Future<void> _refreshOnce() async {
    // True when the saved place is where the phone is now.
    var placeKnown = false;
    var placeChanged = false;

    final here = await _location.getCurrentCoordinates();
    if (here != null) {
      if (!_hasMoved(here.latitude, here.longitude)) {
        placeKnown = true;
      } else {
        placeChanged = await _saveNewPlace(here.latitude, here.longitude);
        placeKnown = placeChanged;
      }
    }

    final offsetChanged = await _syncUtcOffset(placeKnown: placeKnown);

    final today = _now();
    final day = DateTime(today.year, today.month, today.day);
    // Left in memory overnight: the screens still show yesterday.
    final newDay = _day != null && _day != day;
    _day = day;

    if (placeChanged || offsetChanged || newDay) {
      locator<PraySettingsChanges>().saved();
    }
  }

  bool _hasMoved(double latitude, double longitude) {
    // A country picked by hand has no code: the phone's place replaces it.
    final countryCode = _preferences.getValue(
      key: DatabaseFieldLocationConstant.selectedCountryCode,
      defaultValue: '',
    );
    if (countryCode.isEmpty) return true;

    return _location.distanceInMeters(
          fromLatitude: _preferences.getValue<double>(
            key: DatabaseFieldLocationConstant.selectedLat,
            defaultValue: 0,
          ),
          fromLongitude: _preferences.getValue<double>(
            key: DatabaseFieldLocationConstant.selectedLong,
            defaultValue: 0,
          ),
          toLatitude: latitude,
          toLongitude: longitude,
        ) >
        movedMeters;
  }

  /// False when the place has no name yet (no internet): the last one stays.
  Future<bool> _saveNewPlace(double latitude, double longitude) async {
    final details = await _location.getPlaceDetails(latitude, longitude);
    if (details.containsKey('error')) return false;

    final from = _preferences.getValue(
      key: DatabaseFieldLocationConstant.selectedCountryCode,
      defaultValue: '',
    );
    final countryCode = (details['isoCountryCode'] as String?) ?? '';

    await SetupUserSettingUseCase.setLocation(
      LocationModel(
        countryCode: countryCode,
        country: (details['country'] as String?) ?? '',
        city: (details['city'] as String?) ?? '',
        subCity: (details['subCity'] as String?) ?? '',
        street: (details['street'] as String?) ?? '',
        latitude: latitude,
        longitude: longitude,
        thoroughfare: (details['thoroughfare'] as String?) ?? '',
      ),
    );

    if (countryCode.toUpperCase() != from.toUpperCase()) {
      await CountryPraySettingsUseCase.moveTo(countryCode, from: from);
    }
    return true;
  }

  /// Follows the phone's time zone and summer time. Returns whether the saved
  /// difference changed.
  ///
  /// A difference picked by hand stays as long as the phone's own doesn't
  /// change.
  Future<bool> _syncUtcOffset({required bool placeKnown}) async {
    final now = _now();
    final phone = _offsetAt(now);
    final lastMinutes = _preferences.getValue<int?>(
      key: DatabaseFieldPrayCalculationConstant.lastDeviceUtcOffsetMinutes,
      defaultValue: null,
    );
    if (lastMinutes == phone.inMinutes) return false;

    final saved = _savedOffset() ?? phone;

    // Without the new place, a new time zone must not move the old place's
    // times. Summer time in the same zone still applies.
    if (!placeKnown && !_isSameZone(lastMinutes, saved, now)) return false;

    await _preferences.saveMultiValue(
      data: {
        DatabaseFieldPrayCalculationConstant.selectedDifferenceWithUTCHour: phone
            .inHours
            .toString(),
        DatabaseFieldPrayCalculationConstant.selectedDifferenceWithUTCMin: phone
            .inMinutes
            .remainder(60)
            .toString(),
        DatabaseFieldPrayCalculationConstant.lastDeviceUtcOffsetMinutes:
            phone.inMinutes,
        DatabaseFieldPrayCalculationConstant.lastDeviceUtcOffsetAt: now
            .toUtc()
            .toIso8601String(),
      },
    );
    return saved != phone;
  }

  bool _isSameZone(int? lastMinutes, Duration saved, DateTime now) {
    final lastAt = DateTime.tryParse(
      _preferences.getValue(
        key: DatabaseFieldPrayCalculationConstant.lastDeviceUtcOffsetAt,
        defaultValue: '',
      ),
    );
    // Would the phone's zone of today have given the same difference back then?
    if (lastMinutes != null && lastAt != null) {
      return _offsetAt(lastAt).inMinutes == lastMinutes;
    }
    // Set up by an older version: is it this zone's winter or summer time?
    return saved == _offsetAt(now) ||
        saved == _offsetAt(DateTime(now.year)) ||
        saved == _offsetAt(DateTime(now.year, 7));
  }

  Duration? _savedOffset() {
    final hours = _preferences.getValue(
      key: DatabaseFieldPrayCalculationConstant.selectedDifferenceWithUTCHour,
      defaultValue: '',
    );
    if (hours.isEmpty) return null;
    final minutes = _preferences.getValue(
      key: DatabaseFieldPrayCalculationConstant.selectedDifferenceWithUTCMin,
      defaultValue: '',
    );
    return Duration(
      hours: int.tryParse(hours) ?? 0,
      minutes: int.tryParse(minutes) ?? 0,
    );
  }
}
