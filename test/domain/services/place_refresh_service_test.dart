import 'package:flutter_test/flutter_test.dart';
import 'package:islam_app/domain/services/place_clock.dart';
import 'package:islam_app/domain/services/place_refresh_service.dart';
import 'package:islam_app/domain/services/pray_settings_changes.dart';
import 'package:islam_app/domain/usecase/country_pray_settings_usecase.dart';
import 'package:islam_app/domain/usecase/pray_manager/pray_usecase.dart';
import 'package:islam_app/domain/usecase/setup_user_setting_usecase.dart';
import 'package:islam_app/my_app/locator.dart';
import 'package:islam_app/presentation/inboarding/bloc/location/location_bloc.dart';
import 'package:islam_app/presentation/inboarding/bloc/setup_account/setup_account_bloc.dart';
import 'package:islam_mob_adhan/adhan.dart';
import 'package:location_manager/location_manager.dart';
import 'package:preferences/preferences.dart';

import '../../helpers/place_fakes.dart';

const _method = DatabaseFieldPrayCalculationConstant.selectedCalculationMethod;
const _madhab = DatabaseFieldPrayCalculationConstant.selectedMadhab;
const _latitudeRule = DatabaseFieldPrayCalculationConstant.selectedHighLatitude;
const _hours =
    DatabaseFieldPrayCalculationConstant.selectedDifferenceWithUTCHour;
const _zone = DatabaseFieldPrayCalculationConstant.placeZoneOffsets;
const _lastMinutes =
    DatabaseFieldPrayCalculationConstant.lastDeviceUtcOffsetMinutes;
const _savedByUser = DatabaseFieldPrayCalculationConstant.selectedTimeFajirMin;
const _appliedCountry =
    DatabaseFieldPrayCalculationConstant.praySettingsCountryCode;
const _city = DatabaseFieldLocationConstant.selectedCity;
const _country = DatabaseFieldLocationConstant.selectedCountry;
const _code = DatabaseFieldLocationConstant.selectedCountryCode;
const _latitude = DatabaseFieldLocationConstant.selectedLat;

const _jordan = 'PrayCalculationMethodState.jordanAwqaf()';
const _ummAlQura = 'PrayCalculationMethodState.ummAlQura()';
const _egypt = 'PrayCalculationMethodState.egypt()';
const _kuwait = 'PrayCalculationMethodState.kuwait()';
const _karachi = 'PrayCalculationMethodState.karachi()';
const _worldLeague = 'PrayCalculationMethodState.muslimWorldLeague()';
const _shafi = 'MadhabState.shafi()';
const _noRule = 'PrayHightLatitudeCaluclationState.none()';
const _midnight = 'PrayHightLatitudeCaluclationState.midnight()';
const _angleBased = 'PrayHightLatitudeCaluclationState.angleBasedMethod()';

const _cairoPosition = (latitude: 30.0444, longitude: 31.2357);
const _londonPosition = (latitude: 51.5072, longitude: -0.1276);
const _noInternet = {'error': 'No internet'};

/// Cairo: an hour later from April to October.
Duration _cairoClock(DateTime time) =>
    Duration(hours: time.month >= 4 && time.month <= 10 ? 3 : 2);

/// What version 2.1.0 left on the phone: no mark of this version's.
Map<String, Object> _olderVersion([Map<String, Object> changes = const {}]) => {
  ...{...savedAmman}
    ..remove(_lastMinutes)
    ..remove(_zone)
    ..remove(_appliedCountry),
  ...changes,
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeLocation location;
  late FakeNotifications notifications;
  late DateTime now;
  late Duration Function(DateTime) offsetAt;

  Future<void> startWith(Map<String, Object> saved) => registerPlaceServices(
    saved: saved,
    location: location,
    notifications: notifications,
    now: () => now,
    offsetAt: (time) => offsetAt(time),
  );
  Future<void> start([Map<String, Object> changes = const {}]) =>
      startWith({...savedAmman, ...changes});

  Future<void> refresh() => locator<PlaceRefreshService>().refresh();
  int timesToldToReload() => locator<PraySettingsChanges>().value;
  bool positionUnknown() =>
      locator<PlaceRefreshService>().positionUnknown.value;

  void goTo(
    ({double latitude, double longitude}) position,
    Map<String, dynamic> details,
  ) => location
    ..here = position
    ..details = details;

  setUp(() {
    location = FakeLocation();
    notifications = FakeNotifications();
    now = DateTime(2026, 12, 28, 12);
    offsetAt = (_) => const Duration(hours: 3);
  });

  tearDown(() async => locator.reset());

  group('a new place', () {
    test('is saved, with its country settings and times', () async {
      await start();
      // Dhuhr differs between the two on every day of the year.
      final ammanDhuhr = PrayUsecase().getAllPrayTimeAsDateTimeForToday().dhuhr;
      location.here = makkahPosition;

      await refresh();

      expect(savedValue(_city, ''), 'Makkah');
      expect(savedValue<double>(_latitude, 0), makkahPosition.latitude);
      expect(savedValue(_method, ''), _ummAlQura);
      final makkah = PrayUsecase().getAllPrayTimeAsDateTimeForToday();
      expect(makkah.dhuhr, isNot(ammanDhuhr));
      // Umm al-Qura's Isha outside Ramadan: 90 minutes after Maghrib.
      expect(
        makkah.isha.difference(makkah.maghrib),
        const Duration(minutes: 90),
      );
      expect(timesToldToReload(), 1);
    });

    test('nearby changes nothing and looks nothing up', () async {
      await start();
      // About one kilometre away.
      location.here = (latitude: 31.972, longitude: 35.930359);

      await refresh();
      await refresh();

      expect(location.lookups, 0);
      expect(savedValue(_city, ''), 'Amman');
      expect(timesToldToReload(), 0);
    });

    test('is used at once without internet, and named later', () async {
      await start();
      offsetAt = _cairoClock;
      goTo(_cairoPosition, _noInternet);

      await refresh();

      expect(savedValue<double>(_latitude, 0), _cairoPosition.latitude);
      expect(savedValue(_hours, ''), '2');
      // No name yet, and the old country's settings until it is known.
      expect(savedValue(_city, ''), '');
      expect(savedValue(_country, ''), '');
      expect(savedValue(_code, ''), 'JO');
      expect(savedValue(_method, ''), _jordan);
      expect(timesToldToReload(), 1);

      // Still no internet: nothing more to do.
      await refresh();
      expect(timesToldToReload(), 1);

      location.details = place('EG', 'Egypt', 'Cairo');
      await refresh();

      expect(savedValue(_city, ''), 'Cairo');
      expect(savedValue(_method, ''), _egypt);
      expect(timesToldToReload(), 2);
    });

    test('in another time zone moves the time difference too', () async {
      await start();
      offsetAt = (_) => Duration.zero;
      goTo(_londonPosition, place('GB', 'United Kingdom', 'London'));

      await refresh();

      expect(savedValue(_city, ''), 'London');
      expect(savedValue(_hours, ''), '0');
      expect(savedValue(_madhab, ''), 'MadhabState.hanafi()');
      expect(savedValue(_latitudeRule, ''), _angleBased);
      expect(timesToldToReload(), 1);
    });

    test('Lagos to Casablanca, one hour apart, is followed', () async {
      // Set up with the phone on Lagos time.
      await start({_hours: '1', _lastMinutes: 60, _zone: '60,60'});
      offsetAt = (_) => Duration.zero;
      goTo(
        (latitude: 33.5731, longitude: -7.5898),
        place('MA', 'Morocco', 'Casablanca'),
      );

      await refresh();

      expect(savedValue(_hours, ''), '0');
    });
  });

  group('without a position', () {
    test('the last place stays, and a note is due', () async {
      await start();
      location
        ..permission = false
        ..here = makkahPosition;

      await refresh();

      expect(savedValue(_city, ''), 'Amman');
      expect(location.asked, 0);
      expect(timesToldToReload(), 0);
      expect(positionUnknown(), isTrue);

      location
        ..permission = true
        ..here = ammanPosition;
      await refresh();
      expect(positionUnknown(), isFalse);
    });

    test('Amman to Cairo in December keeps the old difference', () async {
      await start();
      offsetAt = _cairoClock;
      location.here = null;

      await refresh();

      expect(savedValue(_hours, ''), '3');
      expect(timesToldToReload(), 0);
      expect(positionUnknown(), isTrue);
    });

    test('the same after updating from version 2.1.0', () async {
      await startWith(_olderVersion());
      offsetAt = _cairoClock;
      location.here = null;

      await refresh();

      expect(savedValue(_hours, ''), '3');
      expect(timesToldToReload(), 0);
    });

    test('summer time is followed in the same time zone', () async {
      offsetAt = _cairoClock;
      await start({_zone: '120,180'});
      location.permission = false;

      await refresh();

      expect(savedValue(_hours, ''), '2');
      expect(timesToldToReload(), 1);
    });

    // Version 2.1.0 recorded no time zone.
    for (final (name, saved) in [
      ('without a position', <String, Object>{}),
      ('with a country picked by hand', <String, Object>{_code: ''}),
    ]) {
      test('summer time is followed after updating $name', () async {
        offsetAt = _cairoClock;
        now = DateTime(2027, 7, 1, 12);
        await startWith(_olderVersion(saved));
        location.here = null;

        await refresh();
        expect(savedValue(_zone, ''), '120,180');
        expect(savedValue(_hours, ''), '3');
        expect(timesToldToReload(), 0);

        now = DateTime(2027, 12, 1, 12);
        await refresh();
        expect(savedValue(_hours, ''), '2');
        expect(timesToldToReload(), 1);
      });
    }

    test('a recorded time zone is not swapped for another one', () async {
      // Amman's zone. The phone is in Cairo in July: the same difference today.
      offsetAt = _cairoClock;
      now = DateTime(2027, 7, 1, 12);
      await start();
      location.here = null;

      await refresh();
      now = DateTime(2027, 12, 1, 12);
      await refresh();

      expect(savedValue(_zone, ''), '180,180');
      expect(savedValue(_hours, ''), '3');
    });

    test('an unknown time zone is learnt once the place is found', () async {
      offsetAt = _cairoClock;
      await startWith(_olderVersion());

      // Still in the saved place: no internet is needed to know that.
      location.details = _noInternet;
      await refresh();

      expect(savedValue(_zone, ''), '120,180');
      expect(savedValue(_hours, ''), '2');
    });
  });

  // Set up on 2.1.0 in summer, updated in winter, no position: the phone is
  // followed where the saved country may change its clock as the phone does.
  for (final (country, followed) in [
    ('EG', true),
    ('GB', true),
    ('JO', false),
  ]) {
    test('2.1.0 summer setup saved as $country, no position', () async {
      offsetAt = _cairoClock;
      now = DateTime(2027, 12, 1, 12);
      await startWith(_olderVersion({_code: country}));
      location.here = null;

      await refresh();

      final hours = followed ? '2' : '3';
      expect(savedValue(_hours, ''), hours);
      expect(
        locator<PlaceClock>().offsetOn(DateTime(2027, 12, 2)),
        Duration(hours: int.parse(hours)),
      );
    });
  }

  test('a time difference picked by hand stays', () async {
    await start({_hours: '4'});

    await refresh();

    expect(savedValue(_hours, ''), '4');
    expect(timesToldToReload(), 0);
  });

  group('a country picked by hand', () {
    const picked = <String, Object>{
      DatabaseFieldLocationConstant.selectedLocationByHand: true,
      _code: '',
      _appliedCountry: '',
    };
    const pickedBefore = <String, Object>{_code: '', _appliedCountry: ''};

    for (final (name, saved) in [
      ('in this version', picked),
      ('in version 2.1.0', pickedBefore),
    ]) {
      test('$name stays, and the phone is not asked', () async {
        await start(saved);
        location.here = makkahPosition;

        await refresh();

        expect(location.reads, 0);
        expect(savedValue(_country, ''), 'Jordan');
        expect(savedValue<double>(_latitude, 0), ammanPosition.latitude);
        expect(positionUnknown(), isFalse);
      });
    }

    test('in the first start stays until location is allowed there', () async {
      /// Saves the choice the way the location screen does.
      Future<void> setUpWith(LocationProcessState status) async {
        final bloc = LocationBloc()
          ..add(LocationEvent.changeLocationStatus(status: status))
          ..add(
            LocationEvent.setCountryAndCityNames(
              location: LocationModel(
                countryCode: 'EG',
                country: 'Egypt',
                city: 'Cairo',
                subCity: '',
                street: '',
                thoroughfare: '',
                latitude: _cairoPosition.latitude,
                longitude: _cairoPosition.longitude,
              ),
            ),
          )
          ..add(const LocationEvent.setupLocation());
        await pumpEventQueue();
        await bloc.close();
      }

      await start();
      await setUpWith(const LocationProcessState.locationManually());
      await refresh();

      expect(location.reads, 0);
      expect(savedValue(_city, ''), 'Cairo');

      await setUpWith(const LocationProcessState.havePermission());
      location
        ..here = makkahPosition
        ..details = place('SA', 'Saudi Arabia', 'Makkah');
      await refresh();

      expect(savedValue(_city, ''), 'Makkah');
    });

    test('that is "Other", nowhere, gives way to the phone', () async {
      await start({
        ...picked,
        _latitude: 0.0,
        DatabaseFieldLocationConstant.selectedLong: 0.0,
      });
      location.details = place('JO', 'Jordan', 'Amman');

      await refresh();

      expect(savedValue(_code, ''), 'JO');
    });
  });

  group('the calculation method', () {
    Future<void> moveTo(
      ({double latitude, double longitude}) position,
      String code,
    ) async {
      goTo(position, place(code, code, code));
      await refresh();
    }

    test('picked by hand stays, the rest follows', () async {
      await start();
      await CountryPraySettingsUseCase.rememberHandChoices(
        calculationMethod: _egypt,
        madhab: _shafi,
        highLatitude: _noRule,
      );
      await locator<IslamPreferences>().setValue(key: _method, value: _egypt);

      await moveTo(_londonPosition, 'GB');

      expect(savedValue(_method, ''), _egypt);
      expect(savedValue(_madhab, ''), 'MadhabState.hanafi()');
    });

    test('picked as the country value again by hand also stays', () async {
      await start({_method: _egypt});
      await CountryPraySettingsUseCase.rememberHandChoices(
        calculationMethod: _jordan,
        madhab: _shafi,
        highLatitude: _noRule,
      );
      await locator<IslamPreferences>().setValue(key: _method, value: _jordan);

      await moveTo(makkahPosition, 'SA');

      expect(savedValue(_method, ''), _jordan);
    });

    test('saving «منتصف الليل» for no rule is not a choice', () async {
      await start();
      await CountryPraySettingsUseCase.rememberHandChoices(
        calculationMethod: _jordan,
        madhab: _shafi,
        highLatitude: _midnight,
      );

      await moveTo(_londonPosition, 'GB');

      expect(savedValue(_latitudeRule, ''), _angleBased);
    });

    test('saved by hand in version 2.1.0 stays for good', () async {
      await startWith(_olderVersion({_method: _egypt, _savedByUser: '0'}));

      await moveTo(makkahPosition, 'SA');
      await moveTo(_cairoPosition, 'EG');
      await moveTo(ammanPosition, 'JO');

      expect(savedValue(_method, ''), _egypt);
    });

    test('of somebody who moved on 2.1.0 is kept, then follows', () async {
      // Set up in Egypt, living in Makkah, never saved.
      await startWith(
        _olderVersion({
          _method: _egypt,
          _code: 'SA',
          _latitude: makkahPosition.latitude,
          DatabaseFieldLocationConstant.selectedLong: makkahPosition.longitude,
        }),
      );
      location.here = makkahPosition;

      await refresh();
      expect(savedValue(_method, ''), _egypt);

      await moveTo(ammanPosition, 'JO');
      expect(savedValue(_method, ''), _jordan);
    });

    // QA, 29 December 2026: Amman kept Umm al-Qura after a move from Makkah.
    test('Makkah to Amman gives the times of a setup in Amman', () async {
      Future<void> setUpAt(
        ({double latitude, double longitude}) position,
        String code,
      ) async {
        await SetupUserSettingUseCase.setLocation(
          LocationModel(
            countryCode: code,
            country: code,
            city: code,
            subCity: '',
            street: '',
            latitude: position.latitude,
            longitude: position.longitude,
            thoroughfare: '',
          ),
        );
        await SetupAccountBloc().accountSetUp;
      }

      List<Object?> shown() {
        final times = PrayUsecase().getAllPrayTimeAsDateTimeForToday();
        return [
          savedValue(_method, ''),
          savedValue(_madhab, ''),
          savedValue(_latitudeRule, ''),
          times.fajir,
          times.sunrise,
          times.dhuhr,
          times.asr,
          times.maghrib,
          times.isha,
        ];
      }

      await startWith({});
      await setUpAt(ammanPosition, 'JO');
      final setUpInAmman = shown();
      await locator.reset();

      await startWith({});
      await setUpAt(makkahPosition, 'SA');
      expect(savedValue(_method, ''), _ummAlQura);
      location.here = makkahPosition;
      await refresh();

      await moveTo(ammanPosition, 'JO');

      expect(shown(), setUpInAmman);
    });

    test('a country without settings keeps them, the next applies', () async {
      await startWith({...savedAmman}..remove(_appliedCountry));
      await moveTo(makkahPosition, 'SA');

      await moveTo((latitude: -8.0, longitude: 179.0), 'ZZ');
      expect(savedValue(_city, ''), 'ZZ');
      expect(savedValue(_method, ''), _ummAlQura);

      await moveTo(ammanPosition, 'JO');
      expect(savedValue(_method, ''), _jordan);
    });
  });

  group('the first run after updating', () {
    // Where version 2.1.0 gave Jordan's settings: the code was wrong there.
    for (final (code, method, rule) in [
      ('KW', _kuwait, _noRule),
      ('IT', _worldLeague, _angleBased),
      ('XK', _worldLeague, _noRule),
      ('KM', _worldLeague, _noRule),
      ('AF', _karachi, _noRule),
    ]) {
      test('gives $code its own settings, offline too', () async {
        await startWith(_olderVersion({_code: code}));
        location.here = null;

        await refresh();

        expect(savedValue(_method, ''), method);
        expect(savedValue(_latitudeRule, ''), rule);
        expect(savedValue(_madhab, ''), _shafi);
        expect(timesToldToReload(), 1);

        await refresh();
        expect(timesToldToReload(), 1);
      });
    }

    test('leaves settings the user saved', () async {
      await startWith(_olderVersion({_code: 'KW', _savedByUser: '0'}));
      location.here = null;

      await refresh();

      expect(savedValue(_method, ''), _jordan);
    });

    test('changes nothing where the values are already right', () async {
      await startWith(_olderVersion());

      await refresh();

      expect(savedValue(_method, ''), _jordan);
      expect(savedValue(_appliedCountry, ''), 'JO');
      expect(timesToldToReload(), 0);
    });
  });

  // Umm al-Qura has no Isha angle, and the sun never gets 18.5° under London
  // in June.
  for (final rule in [_angleBased, _noRule]) {
    test('Umm al-Qura by hand has times in a British June ($rule)', () async {
      await start({
        _method: _ummAlQura,
        _latitudeRule: rule,
        _hours: '1',
        _latitude: _londonPosition.latitude,
        DatabaseFieldLocationConstant.selectedLong: _londonPosition.longitude,
      });

      final times = PrayUsecase(
        specificDate: DateComponents(2027, 6, 21),
      ).getAllPrayTimeAsDateTimeForToday();

      expect(times.fajir.isBefore(times.sunrise), isTrue);
      expect(times.sunrise.difference(times.fajir).inHours, lessThan(5));
      expect(times.isha.difference(times.maghrib).inMinutes, 90);
    });
  }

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
