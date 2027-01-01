import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:islam_app/domain/repository/local_notifications.dart';
import 'package:islam_app/domain/sealed/local_notification.dart';
import 'package:islam_app/domain/services/place_clock.dart';
import 'package:islam_app/domain/services/place_refresh_service.dart';
import 'package:islam_app/domain/services/pray_settings_changes.dart';
import 'package:islam_app/domain/usecase/notify_adhan_notification_usecase.dart';
import 'package:islam_app/domain/usecase/setup_local_notification_when_app_open_usecase.dart';
import 'package:islam_app/domain/usecase/timing_usecase.dart';
import 'package:islam_app/my_app/locator.dart';
import 'package:location_manager/location_manager.dart';
import 'package:preferences/preferences.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences/shared_preferences.dart';

const ammanPosition = (latitude: 31.963158, longitude: 35.930359);
const makkahPosition = (latitude: 21.4225, longitude: 39.8262);

/// Onboarding finished in Amman, everything set by the app, phone on UTC+3.
final Map<String, Object> savedAmman = {
  DatabaseFieldInBoardingStageConstant.finishInBoarding: true,
  DatabaseFieldLocationConstant.selectedCountryCode: 'JO',
  DatabaseFieldLocationConstant.selectedCountry: 'Jordan',
  DatabaseFieldLocationConstant.selectedCity: 'Amman',
  DatabaseFieldLocationConstant.selectedLat: ammanPosition.latitude,
  DatabaseFieldLocationConstant.selectedLong: ammanPosition.longitude,
  DatabaseFieldPrayCalculationConstant.selectedDifferenceWithUTCHour: '3',
  DatabaseFieldPrayCalculationConstant.selectedDifferenceWithUTCMin: '0',
  DatabaseFieldPrayCalculationConstant.lastDeviceUtcOffsetMinutes: 180,
  DatabaseFieldPrayCalculationConstant.placeZoneOffsets: '180,180',
  DatabaseFieldPrayCalculationConstant.selectedCalculationMethod:
      'PrayCalculationMethodState.jordanAwqaf()',
  DatabaseFieldPrayCalculationConstant.selectedMadhab: 'MadhabState.shafi()',
  DatabaseFieldPrayCalculationConstant.selectedHighLatitude:
      'PrayHightLatitudeCaluclationState.none()',
  DatabaseFieldPrayCalculationConstant.praySettingsCountryCode: 'JO',
};

Map<String, dynamic> place(String code, String country, String city) => {
  'isoCountryCode': code,
  'country': country,
  'city': city,
};

/// A phone whose position, permission and internet the test decides.
class FakeLocation extends LocationManagerBase {
  ({double latitude, double longitude})? here = ammanPosition;
  Map<String, dynamic> details = place('SA', 'Saudi Arabia', 'Makkah');
  bool permission = true;
  bool grantWhenAsked = false;
  int asked = 0;
  int reads = 0;
  int lookups = 0;

  @override
  Future<bool> hasPermission() async => permission;

  @override
  Future<LocationAccess> requestLocationAccess() async {
    asked++;
    permission = grantWhenAsked;
    return permission ? LocationAccess.allowed : LocationAccess.refused;
  }

  @override
  Future<({double latitude, double longitude})?> getCurrentCoordinates() async {
    reads++;
    return permission ? here : null;
  }

  @override
  Future<Map<String, dynamic>> getPlaceDetails(
    double latitude,
    double longitude,
  ) async {
    lookups++;
    return details;
  }
}

/// Keeps what the phone would have scheduled.
class FakeNotifications implements LocalNotificationRepository {
  final Map<int, DateTime> scheduled = {};
  final Map<int, NotificationTypeState> types = {};
  int cancels = 0;

  /// The Android countdowns, which show at once.
  final List<NotificationTypeState> countdowns = [];

  /// What the phone answers about the app's notification permission.
  bool allowed = true;

  /// While set and not completed, a plan stays busy cancelling.
  Completer<void>? hold;

  @override
  Future<bool> areNotificationsAllowed() async => allowed;

  @override
  Future<void> cancelAllNotifications() async {
    cancels++;
    scheduled.clear();
    types.clear();
    countdowns.clear();
    await hold?.future;
  }

  @override
  Future<void> countdownNotificationForAndroid({
    required BuildContext context,
    required int minites,
    required String nextSalahTime,
    required NotificationTypeState type,
    required int id,
    required String soundFileName,
  }) async {
    countdowns.add(type);
  }

  @override
  Future<void> scheduleNotification({
    required DateTime scheduledTime,
    required NotificationTypeState type,
    required BuildContext context,
    required int id,
    required String soundFileName,
  }) async {
    scheduled[id] = scheduledTime;
    types[id] = type;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// The app's services with [saved] on disk.
Future<void> registerPlaceServices({
  required Map<String, Object> saved,
  required LocationManagerBase location,
  required FakeNotifications notifications,
  DateTime Function()? now,
  Duration Function(DateTime)? offsetAt,
}) async {
  SharedPreferences.setMockInitialValues(saved);
  locator
    ..registerSingleton<IslamPreferences>(await IslamPreferencesImpl.create())
    ..registerSingleton<PraySettingsChanges>(PraySettingsChanges())
    ..registerSingleton<PlaceClock>(
      PlaceClock(
        now: now,
        offsetAt: offsetAt ?? (_) => const Duration(hours: 3),
      ),
    )
    ..registerSingleton<PlaceRefreshService>(
      PlaceRefreshService(
        location: location,
        now: now,
        offsetAt: offsetAt ?? (_) => const Duration(hours: 3),
      ),
    )
    ..registerSingleton<LocalNotificationRepository>(notifications)
    ..registerSingleton<TimingUseCase>(TimingUseCase())
    ..registerFactory<NotifyAdhanNotificationUsecase>(
      NotifyAdhanNotificationUsecase.new,
    )
    ..registerFactory<SetupLocalNotificationWhenAppOpenUseCase>(
      SetupLocalNotificationWhenAppOpenUseCase.new,
    );
}

T savedValue<T>(String key, T defaultValue) =>
    locator<IslamPreferences>().getValue(key: key, defaultValue: defaultValue);
