import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:islam_app/domain/services/place_clock.dart';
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

  /// True while the phone can't say where it is: the screens then note that
  /// the times are for the last saved place.
  final ValueNotifier<bool> positionUnknown = ValueNotifier(false);

  /// True after the minutes the user had added were put back to zero, until
  /// [dismissMinutesCleared].
  final ValueNotifier<bool> minutesCleared = ValueNotifier(false);

  Future<void>? _running;
  bool _again = false;
  bool _mayAsk = true;
  DateTime? _day;

  IslamPreferences get _preferences => locator<IslamPreferences>();

  /// Whether the location may be read, for the notice on Home.
  ///
  /// Only the first call may show the phone's permission question. Later calls
  /// only look, so a screen that is built again never asks again. No call opens
  /// the phone's settings.
  Future<bool> checkPermission() async {
    // Used up by the first call, whatever its answer.
    final mayAsk = _mayAsk;
    _mayAsk = false;
    try {
      final had = await _location.hasPermission();
      if (had || !mayAsk) return had;
      final granted =
          await _location.requestLocationAccess() == LocationAccess.allowed;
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
    // Setup may have cleared them: say so without waiting for the location.
    _readMinutesCleared();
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
        _readMinutesCleared();
      } catch (e) {
        LoggerManagerBase.logErrorMessage(
          error: e,
          message: 'Place refresh failed',
        );
      }
    } while (_again);
  }

  void _readMinutesCleared() => minutesCleared.value = _preferences.getValue(
    key: DatabaseFieldPrayCalculationConstant.addedMinutesCleared,
    defaultValue: false,
  );

  /// The user has read the note.
  Future<void> dismissMinutesCleared() async {
    minutesCleared.value = false;
    await _preferences.setValue<bool>(
      key: DatabaseFieldPrayCalculationConstant.addedMinutesCleared,
      value: false,
    );
  }

  Future<void> _refreshOnce() async {
    final updated = await CountryPraySettingsUseCase.updateFromOlderVersion();

    // True when the saved place is where the phone is now.
    var placeKnown = false;
    var placeChanged = false;

    if (_keepsHandPick()) {
      positionUnknown.value = false;
    } else {
      final here = await _location.getCurrentCoordinates();
      positionUnknown.value = here == null;
      if (here != null) {
        final moved = _hasMoved(here.latitude, here.longitude);
        if (moved || _namePending) {
          placeChanged = await _savePlace(
            here.latitude,
            here.longitude,
            moved: moved,
          );
        }
        placeKnown = true;
      }
    }

    final offsetChanged = await _syncUtcOffset(placeKnown: placeKnown);

    final today = PlaceClock.current.now();
    final day = DateTime(today.year, today.month, today.day);
    // Left in memory overnight: the screens still show yesterday.
    final newDay = _day != null && _day != day;
    _day = day;

    if (updated || placeChanged || offsetChanged || newDay) {
      locator<PraySettingsChanges>().saved();
    }
  }

  double get _savedLatitude => _preferences.getValue<double>(
    key: DatabaseFieldLocationConstant.selectedLat,
    defaultValue: 0,
  );

  double get _savedLongitude => _preferences.getValue<double>(
    key: DatabaseFieldLocationConstant.selectedLong,
    defaultValue: 0,
  );

  bool get _namePending => _preferences.getValue(
    key: DatabaseFieldLocationConstant.placeNamePending,
    defaultValue: false,
  );

  /// A country picked from the list stays until location is allowed in setup
  /// again. "Other" in that list is at 0, 0: there is no place to keep.
  bool _keepsHandPick() =>
      SetupUserSettingUseCase.isLocationPickedByHand() &&
      (_savedLatitude != 0 || _savedLongitude != 0);

  bool _hasMoved(double latitude, double longitude) =>
      _location.distanceInMeters(
        fromLatitude: _savedLatitude,
        fromLongitude: _savedLongitude,
        toLatitude: latitude,
        toLongitude: longitude,
      ) >
      movedMeters;

  /// Saves where the phone is. Without internet the place has no name or
  /// country yet: a new position is still used at once, with the old country's
  /// settings, and the name is looked up again later.
  ///
  /// Returns false when nothing was saved.
  Future<bool> _savePlace(
    double latitude,
    double longitude, {
    required bool moved,
  }) async {
    final details = await _location.getPlaceDetails(latitude, longitude);
    final named = !details.containsKey('error');
    if (!named && !moved) return false;

    String text(String key) => named ? (details[key] as String?) ?? '' : '';
    final from = _preferences.getValue(
      key: DatabaseFieldLocationConstant.selectedCountryCode,
      defaultValue: '',
    );
    // "Unknown" is no country: taking it for a new one would reset settings.
    final found = text('isoCountryCode');
    final countryCode = found.length == 2 ? found : from;

    await SetupUserSettingUseCase.setLocation(
      LocationModel(
        countryCode: countryCode,
        country: text('country'),
        city: text('city'),
        subCity: text('subCity'),
        street: text('street'),
        latitude: latitude,
        longitude: longitude,
        thoroughfare: text('thoroughfare'),
      ),
    );
    await _preferences.setValue<bool>(
      key: DatabaseFieldLocationConstant.placeNamePending,
      value: !named,
    );

    if (countryCode.toUpperCase() != from.toUpperCase()) {
      await CountryPraySettingsUseCase.moveTo(countryCode, from: from);
    }
    return true;
  }

  /// Follows summer time and time zones. Returns whether the saved difference
  /// changed.
  ///
  /// A country picked from the list has the clock of its city, whatever the
  /// phone's is. Otherwise the phone's clock is followed. Without the phone's
  /// position, only the time zone of the saved place is followed: a new zone
  /// keeps the old difference. Version 2.1.0 recorded no zone: the phone's is
  /// taken for it when [PlaceClock.phoneStillMatches]. A difference picked by
  /// hand stays: in a picked city for good, otherwise as long as the phone's
  /// own doesn't change.
  Future<bool> _syncUtcOffset({required bool placeKnown}) async {
    final clock = PlaceClock.current;
    final now = _now();

    final city = clock.pickedCityZone;
    if (city != null) {
      if (clock.offsetPickedByHand) return false;
      return _saveOffset(clock.zoneOffset(city, now));
    }

    final phone = _offsetAt(now);
    final zone = SetupUserSettingUseCase.zoneOffsets(now.year, _offsetAt);
    final savedZone = _preferences.getValue(
      key: DatabaseFieldPrayCalculationConstant.placeZoneOffsets,
      defaultValue: '',
    );
    final sameZone = savedZone == zone;
    final saved = clock.savedOffset ?? phone;
    final firstRecord = savedZone.isEmpty && clock.phoneStillMatches(saved);
    if (!placeKnown && !sameZone && !firstRecord) return false;

    if (!sameZone) {
      await _preferences.setValue<String>(
        key: DatabaseFieldPrayCalculationConstant.placeZoneOffsets,
        value: zone,
      );
    }
    if (clock.lastAutomaticMinutes == phone.inMinutes) return false;
    return _saveOffset(phone);
  }

  /// Saves a difference the app took itself. Returns whether it is not the one
  /// saved until now.
  Future<bool> _saveOffset(Duration offset) async {
    final clock = PlaceClock.current;
    final saved = clock.savedOffset;
    if (saved == offset && clock.lastAutomaticMinutes == offset.inMinutes) {
      return false;
    }
    await _preferences.saveMultiValue(
      data: {
        DatabaseFieldPrayCalculationConstant.selectedDifferenceWithUTCHour:
            offset.inHours.toString(),
        DatabaseFieldPrayCalculationConstant.selectedDifferenceWithUTCMin: offset
            .inMinutes
            .remainder(60)
            .toString(),
        DatabaseFieldPrayCalculationConstant.lastDeviceUtcOffsetMinutes:
            offset.inMinutes,
      },
    );
    return saved != offset;
  }
}
