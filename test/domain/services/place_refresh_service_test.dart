import 'package:flutter_test/flutter_test.dart';
import 'package:islam_app/domain/services/place_refresh_service.dart';
import 'package:islam_app/domain/services/pray_settings_changes.dart';
import 'package:islam_app/domain/usecase/country_pray_settings_usecase.dart';
import 'package:islam_app/domain/usecase/pray_manager/pray_usecase.dart';
import 'package:islam_app/my_app/locator.dart';
import 'package:preferences/preferences.dart';

import '../../helpers/place_fakes.dart';

const _method = DatabaseFieldPrayCalculationConstant.selectedCalculationMethod;
const _madhab = DatabaseFieldPrayCalculationConstant.selectedMadhab;
const _latitudeRule = DatabaseFieldPrayCalculationConstant.selectedHighLatitude;
const _hours =
    DatabaseFieldPrayCalculationConstant.selectedDifferenceWithUTCHour;
const _city = DatabaseFieldLocationConstant.selectedCity;

const _jordan = 'PrayCalculationMethodState.jordanAwqaf()';
const _ummAlQura = 'PrayCalculationMethodState.ummAlQura()';
const _egypt = 'PrayCalculationMethodState.egypt()';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeLocation location;
  late FakeNotifications notifications;
  late DateTime now;
  late Duration Function(DateTime) offsetAt;

  Future<void> start([Map<String, Object> changes = const {}]) =>
      registerPlaceServices(
        saved: {...savedAmman, ...changes},
        location: location,
        notifications: notifications,
        now: () => now,
        offsetAt: (time) => offsetAt(time),
      );

  Future<void> refresh() => locator<PlaceRefreshService>().refresh();
  int timesToldToReload() => locator<PraySettingsChanges>().value;

  setUp(() {
    location = FakeLocation();
    notifications = FakeNotifications();
    now = DateTime(2026, 12, 28, 12);
    offsetAt = (_) => const Duration(hours: 3);
  });

  tearDown(() async => locator.reset());

  test('a new city is saved, with its country settings and times', () async {
    await start();
    // Dhuhr differs between the two on every day of the year.
    final ammanDhuhr = PrayUsecase().getAllPrayTimeAsDateTimeForToday().dhuhr;
    location.here = makkahPosition;

    await refresh();

    expect(savedValue(_city, ''), 'Makkah');
    expect(
      savedValue<double>(DatabaseFieldLocationConstant.selectedLat, 0),
      makkahPosition.latitude,
    );
    expect(savedValue(_method, ''), _ummAlQura);
    expect(
      PrayUsecase().getAllPrayTimeAsDateTimeForToday().dhuhr,
      isNot(ammanDhuhr),
    );
    expect(timesToldToReload(), 1);
  });

  test('the same city changes nothing and looks nothing up', () async {
    await start();
    // About one kilometre away.
    location.here = (latitude: 31.972, longitude: 35.930359);

    await refresh();
    await refresh();

    expect(location.lookups, 0);
    expect(savedValue(_city, ''), 'Amman');
    expect(timesToldToReload(), 0);
  });

  test('without permission the last place stays', () async {
    await start();
    location
      ..permission = false
      ..here = makkahPosition;

    await refresh();

    expect(savedValue(_city, ''), 'Amman');
    expect(location.asked, 0);
    expect(timesToldToReload(), 0);
  });

  test('without internet the last place and time difference stay', () async {
    await start();
    offsetAt = (_) => Duration.zero;
    location
      ..here = (latitude: 51.5072, longitude: -0.1276)
      ..details = {'error': 'No internet'};

    await refresh();

    expect(savedValue(_city, ''), 'Amman');
    expect(savedValue(_method, ''), _jordan);
    expect(savedValue(_hours, ''), '3');
    expect(timesToldToReload(), 0);
  });

  test('another time zone moves the place and the time difference', () async {
    await start();
    offsetAt = (_) => Duration.zero;
    location
      ..here = (latitude: 51.5072, longitude: -0.1276)
      ..details = place('GB', 'United Kingdom', 'London');

    await refresh();

    expect(savedValue(_city, ''), 'London');
    expect(savedValue(_hours, ''), '0');
    expect(savedValue(_madhab, ''), 'MadhabState.hanafi()');
    expect(
      savedValue(_latitudeRule, ''),
      'PrayHightLatitudeCaluclationState.angleBasedMethod()',
    );
    expect(timesToldToReload(), 1);
  });

  test('a new time zone without a location keeps the old times', () async {
    await start();
    // The new zone had another difference when the old one was saved.
    offsetAt = (_) => Duration.zero;
    location.permission = false;

    await refresh();

    expect(savedValue(_hours, ''), '3');
    expect(timesToldToReload(), 0);
  });

  test('summer time is followed without a location', () async {
    await start();
    // The same zone: it was +3 in June and is +2 now.
    offsetAt = (time) => Duration(hours: time.month == 6 ? 3 : 2);
    location.permission = false;

    await refresh();

    expect(savedValue(_hours, ''), '2');
    expect(timesToldToReload(), 1);
  });

  test('summer time is followed after an update of the app', () async {
    final saved = {...savedAmman}
      ..remove(DatabaseFieldPrayCalculationConstant.lastDeviceUtcOffsetMinutes)
      ..remove(DatabaseFieldPrayCalculationConstant.lastDeviceUtcOffsetAt);
    await registerPlaceServices(
      saved: saved,
      location: location..permission = false,
      notifications: notifications,
      now: () => now,
      offsetAt: (time) => Duration(hours: time.month == 7 ? 3 : 2),
    );

    await refresh();

    expect(savedValue(_hours, ''), '2');
  });

  test('a time difference picked by hand stays', () async {
    await start({_hours: '4'});

    await refresh();

    expect(savedValue(_hours, ''), '4');
    expect(timesToldToReload(), 0);
  });

  test('a method picked by hand stays, the rest follows', () async {
    await start();
    await CountryPraySettingsUseCase.rememberHandChoices(
      calculationMethod: _egypt,
      madhab: 'MadhabState.shafi()',
      highLatitude: 'PrayHightLatitudeCaluclationState.none()',
    );
    await locator<IslamPreferences>().setValue(key: _method, value: _egypt);
    location
      ..here = (latitude: 51.5072, longitude: -0.1276)
      ..details = place('GB', 'United Kingdom', 'London');

    await refresh();

    expect(savedValue(_method, ''), _egypt);
    expect(savedValue(_madhab, ''), 'MadhabState.hanafi()');
  });

  test('picking the country value again by hand also stays', () async {
    await start({_method: _egypt});
    await CountryPraySettingsUseCase.rememberHandChoices(
      calculationMethod: _jordan,
      madhab: 'MadhabState.shafi()',
      highLatitude: 'PrayHightLatitudeCaluclationState.none()',
    );
    await locator<IslamPreferences>().setValue(key: _method, value: _jordan);
    location.here = makkahPosition;

    await refresh();

    expect(savedValue(_method, ''), _jordan);
  });

  test('a method picked before this version stays for good', () async {
    await start({_method: _egypt});
    location.here = makkahPosition;
    await refresh();
    expect(savedValue(_method, ''), _egypt);

    location
      ..here = (latitude: 30.0444, longitude: 31.2357)
      ..details = place('EG', 'Egypt', 'Cairo');
    await refresh();
    location
      ..here = ammanPosition
      ..details = place('JO', 'Jordan', 'Amman');
    await refresh();

    expect(savedValue(_method, ''), _egypt);
  });

  test('a country without settings keeps them, the next one applies', () async {
    final saved = {...savedAmman}
      ..remove(DatabaseFieldPrayCalculationConstant.praySettingsCountryCode);
    await registerPlaceServices(
      saved: saved,
      location: location..here = makkahPosition,
      notifications: notifications,
      offsetAt: offsetAt,
    );
    await refresh();

    location
      ..here = (latitude: 29.3759, longitude: 47.9774)
      ..details = place('KW', 'Kuwait', 'Kuwait City');
    await refresh();
    expect(savedValue(_city, ''), 'Kuwait City');
    expect(savedValue(_method, ''), _ummAlQura);

    location
      ..here = ammanPosition
      ..details = place('JO', 'Jordan', 'Amman');
    await refresh();
    expect(savedValue(_method, ''), _jordan);
  });

  test('a country picked by hand is replaced by the phone place', () async {
    await start({
      DatabaseFieldLocationConstant.selectedCountryCode: '',
      DatabaseFieldPrayCalculationConstant.praySettingsCountryCode: '',
    });
    location.details = place('JO', 'Jordan', 'Amman');

    await refresh();

    expect(location.lookups, 1);
    expect(savedValue(DatabaseFieldLocationConstant.selectedCountryCode, ''),
        'JO');
  });

  test('a new day reloads the screens once', () async {
    await start();
    await refresh();
    expect(timesToldToReload(), 0);

    now = DateTime(2026, 12, 29, 6);
    await refresh();
    await refresh();

    expect(timesToldToReload(), 1);
  });

  test('a call during a refresh looks once more', () async {
    await start();

    await Future.wait([refresh(), refresh(), refresh()]);

    expect(location.reads, 2);
  });

  test('the permission is asked for once only', () async {
    await start();
    location.permission = false;
    final service = locator<PlaceRefreshService>();

    expect(await service.checkPermission(), isFalse);
    expect(await service.checkPermission(), isFalse);
    expect(location.asked, 1);
  });

  test('location switched off later never asks again', () async {
    await start();
    final service = locator<PlaceRefreshService>();
    expect(await service.checkPermission(), isTrue);

    location.permission = false;

    expect(await service.checkPermission(), isFalse);
    expect(location.asked, 0);
  });

  test('a newly granted permission updates the place at once', () async {
    await start();
    location
      ..permission = false
      ..grantWhenAsked = true
      ..here = makkahPosition;

    expect(await locator<PlaceRefreshService>().checkPermission(), isTrue);
    await pumpEventQueue();

    expect(savedValue(_city, ''), 'Makkah');
  });
}
