import 'package:flutter/services.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:logger_manager/logger_manager.dart';

/// What the phone lets the app do with the location.
enum LocationAccess {
  allowed,

  /// Not allowed, but the phone may still show its permission question. Android
  /// answers this until it was asked, even when it will not ask again.
  refused,

  /// The phone won't ask again: only its settings can allow it.
  refusedForGood,

  /// Location is off for the whole phone.
  switchedOff,
}

/// A base class for managing location services and retrieving location information.
///
/// This class provides functionality to:
/// - Check and request location permissions
/// - Open the phone's settings, only when the user taps a button for it
/// - Retrieve current location coordinates
/// - Convert coordinates to human-readable address information
/// - Handle location-related errors and exceptions
class LocationManagerBase {
  /// Medium accuracy is plenty for prayer times and uses less battery. The time
  /// limit keeps a phone that never gets a fix from being waited for.
  static const LocationSettings _positionSettings = LocationSettings(
    accuracy: LocationAccuracy.medium,
    timeLimit: Duration(seconds: 20),
  );

  /// Retrieves detailed location information including country, city, and coordinates.
  ///
  /// May show the phone's permission question. Never opens the phone's
  /// settings: without permission or a fix the map has an `error` key.
  Future<Map<String, dynamic>> getLocationDetails() async {
    try {
      if (await requestLocationAccess() != LocationAccess.allowed) {
        return {'error': 'No-Permission'};
      }
      final position = await Geolocator.getCurrentPosition(
        locationSettings: _positionSettings,
      );
      return await getPlaceDetails(position.latitude, position.longitude);
    } on PlatformException catch (e) {
      _logPlatformException(e);
    } catch (e) {
      LoggerManagerBase.logErrorMessage(error: e, message: 'Unexpected error');
    }
    return {'error': 'Error retrieving location'};
  }

  /// Reports the state. Never asks the user and never opens the settings.
  Future<LocationAccess> locationAccess() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      return LocationAccess.switchedOff;
    }
    return _accessFor(await Geolocator.checkPermission());
  }

  /// [locationAccess], after the phone's own permission question when it can
  /// still be shown. Never opens the settings.
  Future<LocationAccess> requestLocationAccess() async {
    final access = await locationAccess();
    if (access != LocationAccess.refused) return access;
    return _accessFor(await Geolocator.requestPermission());
  }

  /// Opens the phone's settings where [locationAccess] is changed: the location
  /// switch when it is off, otherwise the app's own page.
  ///
  /// Only for a button the user has tapped.
  Future<void> openSettingsForLocation() async {
    if (await locationAccess() == LocationAccess.switchedOff) {
      await Geolocator.openLocationSettings();
    } else {
      await Geolocator.openAppSettings();
    }
  }

  /// Whether the location may be read now.
  ///
  /// Never asks for permission and never opens the phone's settings.
  Future<bool> hasPermission() async =>
      await locationAccess() == LocationAccess.allowed;

  /// Where the phone is now, or null without permission or without a fix.
  ///
  /// Never asks for permission. Works without the internet.
  Future<({double latitude, double longitude})?> getCurrentCoordinates() async {
    try {
      if (!await hasPermission()) return null;
      final position = await Geolocator.getCurrentPosition(
        locationSettings: _positionSettings,
      );
      return (latitude: position.latitude, longitude: position.longitude);
    } catch (e) {
      LoggerManagerBase.logErrorMessage(error: e, message: 'No location');
      return null;
    }
  }

  /// The country and city of a position, or a map with an `error` key.
  ///
  /// Needs the internet.
  Future<Map<String, dynamic>> getPlaceDetails(
    double latitude,
    double longitude,
  ) async {
    try {
      // A lookup that never answers would block every later update.
      return await _getPlacemarkDetails(
        latitude,
        longitude,
      ).timeout(const Duration(seconds: 20));
    } catch (e) {
      LoggerManagerBase.logErrorMessage(error: e, message: 'No place name');
      return {'error': 'Error retrieving place'};
    }
  }

  /// The distance between two positions.
  double distanceInMeters({
    required double fromLatitude,
    required double fromLongitude,
    required double toLatitude,
    required double toLongitude,
  }) => Geolocator.distanceBetween(
    fromLatitude,
    fromLongitude,
    toLatitude,
    toLongitude,
  );

  LocationAccess _accessFor(LocationPermission permission) =>
      switch (permission) {
        LocationPermission.always ||
        LocationPermission.whileInUse => LocationAccess.allowed,
        LocationPermission.deniedForever => LocationAccess.refusedForGood,
        LocationPermission.denied ||
        LocationPermission.unableToDetermine => LocationAccess.refused,
      };

  /// Retrieves placemark details from coordinates.
  Future<Map<String, dynamic>> _getPlacemarkDetails(
    double latitude,
    double longitude,
  ) async {
    final placemarks = await placemarkFromCoordinates(latitude, longitude);

    if (placemarks.isNotEmpty) {
      final placemark = placemarks.first;
      return {
        'country': placemark.country ?? 'Unknown',
        'city': placemark.locality ?? 'Unknown',
        'subCity': placemark.subLocality ?? 'Unknown',
        'street': placemark.street ?? 'Unknown',
        'administrativeArea': placemark.administrativeArea ?? 'Unknown',
        'subAdministrativeArea': placemark.subAdministrativeArea ?? 'Unknown',
        'isoCountryCode': placemark.isoCountryCode ?? 'Unknown',
        'thoroughfare': placemark.thoroughfare ?? 'Unknown',
        'subThoroughfare': placemark.subThoroughfare ?? 'Unknown',
        'name': placemark.name ?? 'Unknown',
        'latitude': latitude,
        'longitude': longitude,
      };
    }

    LoggerManagerBase.logWarning(
      message: 'No placemarks found for the given coordinates.',
    );
    return {'error': 'No placemarks found'};
  }

  /// Logs platform exceptions for debugging purposes.
  void _logPlatformException(PlatformException e) {
    LoggerManagerBase.logErrorMessage(
      error: e,
      message: e.message ?? 'An unknown platform error occurred',
    );
  }
}
