import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
// ignore: depend_on_referenced_packages
import 'package:geolocator_platform_interface/geolocator_platform_interface.dart';
import 'package:islam_app/domain/services/place_refresh_service.dart';
import 'package:islam_app/l10n/gen/app_localizations.dart';
import 'package:islam_app/my_app/locator.dart';
import 'package:islam_app/presentation/home_tab/bloc/home_tab_bloc.dart';
import 'package:islam_app/presentation/home_tab/widgets/location_permission_view.dart';
import 'package:location_manager/location_manager.dart';
import 'package:preferences/preferences.dart';

import '../../helpers/place_fakes.dart';

/// The phone's location, as the real [LocationManagerBase] sees it.
class _Phone extends GeolocatorPlatform {
  bool serviceOn = true;
  LocationPermission permission = LocationPermission.whileInUse;

  /// What the permission question answers.
  LocationPermission answer = LocationPermission.denied;
  Exception? requestError;
  Exception? positionError;

  int asked = 0;
  int appSettingsOpened = 0;
  int locationSettingsOpened = 0;
  LocationSettings? readWith;

  int get settingsOpened => appSettingsOpened + locationSettingsOpened;

  @override
  Future<bool> isLocationServiceEnabled() async => serviceOn;

  @override
  Future<LocationPermission> checkPermission() async => permission;

  @override
  Future<LocationPermission> requestPermission() async {
    asked++;
    if (requestError != null) throw requestError!;
    return permission = answer;
  }

  @override
  Future<Position> getCurrentPosition({
    LocationSettings? locationSettings,
  }) async {
    readWith = locationSettings;
    throw positionError ?? TimeoutException('No fix');
  }

  @override
  Future<bool> openAppSettings() async {
    appSettingsOpened++;
    return true;
  }

  @override
  Future<bool> openLocationSettings() async {
    locationSettingsOpened++;
    return true;
  }
}

/// Home leaves the context alone once it is gone: no reminders are planned.
class _GoneContext extends Fake implements BuildContext {
  @override
  bool get mounted => false;
}

/// Every way the location can be closed to the app. `asks` is whether the
/// phone's permission question is still shown.
const _closed = [
  (
    name: 'refused',
    serviceOn: true,
    permission: LocationPermission.denied,
    answer: LocationPermission.denied,
    access: LocationAccess.refused,
    asks: true,
  ),
  (
    // Android only says so once it has been asked.
    name: 'refused for good, found by asking',
    serviceOn: true,
    permission: LocationPermission.denied,
    answer: LocationPermission.deniedForever,
    access: LocationAccess.refusedForGood,
    asks: true,
  ),
  (
    name: 'refused for good',
    serviceOn: true,
    permission: LocationPermission.deniedForever,
    answer: LocationPermission.deniedForever,
    access: LocationAccess.refusedForGood,
    asks: false,
  ),
  (
    name: 'switched off',
    serviceOn: false,
    permission: LocationPermission.whileInUse,
    answer: LocationPermission.whileInUse,
    access: LocationAccess.switchedOff,
    asks: false,
  ),
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _Phone phone;
  final location = LocationManagerBase();

  setUp(() {
    GeolocatorPlatform.instance = phone = _Phone();
  });

  test('allowed is reported without asking', () async {
    expect(await location.locationAccess(), LocationAccess.allowed);
    expect(await location.requestLocationAccess(), LocationAccess.allowed);
    expect(await location.hasPermission(), isTrue);
    expect(phone.asked, 0);
    expect(phone.settingsOpened, 0);
  });

  test('allowing in the permission question is reported', () async {
    phone
      ..permission = LocationPermission.denied
      ..answer = LocationPermission.whileInUse;

    expect(await location.requestLocationAccess(), LocationAccess.allowed);
    expect(phone.asked, 1);
  });

  for (final state in _closed) {
    group(state.name, () {
      setUp(() {
        phone
          ..serviceOn = state.serviceOn
          ..permission = state.permission
          ..answer = state.answer;
      });

      test('a check only reports it', () async {
        // Without the question, Android's "for good" looks like "refused".
        final seen = state.asks ? LocationAccess.refused : state.access;

        expect(await location.locationAccess(), seen);
        expect(await location.hasPermission(), isFalse);
        expect(await location.getCurrentCoordinates(), isNull);
        expect(phone.asked, 0);
        expect(phone.settingsOpened, 0);
      });

      test('asking never opens the settings', () async {
        expect(await location.requestLocationAccess(), state.access);
        expect(phone.asked, state.asks ? 1 : 0);
        expect(phone.settingsOpened, 0);
      });

      test('first setup gets an answer, not the settings', () async {
        expect(await location.getLocationDetails(), {'error': 'No-Permission'});
        expect(phone.settingsOpened, 0);
      });

      test('Home shows its notice and keeps the saved place', () async {
        final messenger =
            TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
        // Notifications allowed, no internet.
        messenger.setMockMethodCallHandler(
          const MethodChannel('flutter.baseflow.com/permissions/methods'),
          (call) async => 1,
        );
        messenger.setMockMethodCallHandler(
          const MethodChannel('dev.fluttercommunity.plus/connectivity'),
          (call) async => ['none'],
        );
        await registerPlaceServices(
          saved: savedAmman,
          location: location,
          notifications: FakeNotifications(),
        );
        addTearDown(locator.reset);

        final bloc = HomeTabBloc()
          ..add(HomeTabEvent.initialize(_GoneContext()));
        await pumpEventQueue();
        await locator<PlaceRefreshService>().refresh();

        expect(bloc.state.showAllowLocationView, isTrue);
        expect(locator<PlaceRefreshService>().positionUnknown.value, isTrue);
        expect(
          savedValue(DatabaseFieldLocationConstant.selectedCity, ''),
          'Amman',
        );
        expect(phone.settingsOpened, 0);
        await bloc.close();
      });
    });
  }

  test('a phone that never gets a fix is not waited for', () async {
    expect(await location.getLocationDetails(), {
      'error': 'Error retrieving location',
    });
    expect(phone.readWith?.timeLimit, const Duration(seconds: 20));
    expect(phone.settingsOpened, 0);
  });

  test('a failed permission question is an error, not a crash', () async {
    phone
      ..permission = LocationPermission.denied
      ..requestError = PlatformException(code: 'ERROR_ALREADY_REQUESTING');

    expect(await location.getLocationDetails(), {
      'error': 'Error retrieving location',
    });
  });

  for (final locale in const [Locale('en'), Locale('ar')]) {
    for (final (name, serviceOn, appPage, locationPage) in [
      ('refused', true, 1, 0),
      ('switched off', false, 0, 1),
    ]) {
      testWidgets('Settings opens only after a tap: $name ($locale)', (
        tester,
      ) async {
        // Wide: the test font is much wider than the app's.
        tester.view.physicalSize = const Size(1800, 2532);
        tester.view.devicePixelRatio = 3;
        addTearDown(tester.view.reset);
        phone
          ..serviceOn = serviceOn
          ..permission = LocationPermission.deniedForever;

        await tester.pumpWidget(
          MaterialApp(
            locale: locale,
            localizationsDelegates: IslamMobLocalizations.localizationsDelegates,
            supportedLocales: IslamMobLocalizations.supportedLocales,
            home: const Scaffold(
              body: SingleChildScrollView(child: LocationPermissionView()),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(phone.settingsOpened, 0);

        final localize = await IslamMobLocalizations.delegate.load(locale);
        await tester.tap(find.text(localize.nolocationPermissionButton));
        await tester.pumpAndSettle();

        expect(phone.appSettingsOpened, appPage);
        expect(phone.locationSettingsOpened, locationPage);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
