import 'package:flutter/services.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:logger_manager/logger_manager.dart';

/// A base class for managing location services and retrieving location information.
///
/// This class provides functionality to:
/// - Check and request location permissions
/// - Retrieve current location coordinates
/// - Convert coordinates to human-readable address information
/// - Handle location-related errors and exceptions
class LocationManagerBase {
  /// Retrieves detailed location information including country, city, and coordinates.
  Future<Map<String, dynamic>> getLocationDetails() async {
    if (!await checkLocationPermission()) {
      return {'error': 'No-Permission'};
    }

    try {
      final position = await Geolocator.getCurrentPosition();
      return await _getPlacemarkDetails(position.latitude, position.longitude);
    } on PlatformException catch (e) {
      _logPlatformException(e);
    } catch (e) {
      LoggerManagerBase.logErrorMessage(error: e, message: 'Unexpected error');
    }
    return {'error': 'Error retrieving location'};
  }

  /// Whether the location may be read now.
  ///
  /// Never asks for permission and never opens the phone's settings.
  Future<bool> hasPermission() async {
    if (!await Geolocator.isLocationServiceEnabled()) return false;
    final permission = await Geolocator.checkPermission();
    return permission == LocationPermission.always ||
        permission == LocationPermission.whileInUse;
  }

  /// Where the phone is now, or null without permission or without a fix.
  ///
  /// Never asks for permission. Medium accuracy is plenty for prayer times and
  /// uses less battery. Works without the internet.
  Future<({double latitude, double longitude})?> getCurrentCoordinates() async {
    try {
      if (!await hasPermission()) return null;
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 20),
        ),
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

  /// Checks and requests location permissions.
  Future<bool> checkLocationPermission() async {
    // Step 1: Check if location services are enabled on the device
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      // You can prompt the user to open location settings
      LoggerManagerBase.logWarning(
        message: "❌ Location services are disabled.",
      );
      await Geolocator.openLocationSettings();
      return false;
    }

    // Step 2: Check current permission status
    LocationPermission permission = await Geolocator.checkPermission();

    // Step 3: If denied, request it
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        LoggerManagerBase.logWarning(message: "❌ Location permission denied.");
        return false;
      }
    }

    // Step 4: If denied forever, show a dialog or guide user to settings
    if (permission == LocationPermission.deniedForever) {
      LoggerManagerBase.logWarning(
        message: "❌ Location permission is permanently denied.",
      );
      await Geolocator.openAppSettings();
      return false;
    }

    // ✅ If you reach here, you have permission & services are enabled
    return true;
  }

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
