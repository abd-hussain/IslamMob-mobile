import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islam_app/domain/extensions/choose_location_country_code.dart';
import 'package:islam_app/domain/usecase/countries_location_manually_usecase.dart';
import 'package:islam_app/domain/usecase/setup_user_setting_usecase.dart';
import 'package:islam_app/domain/usecase/timing_usecase.dart';
import 'package:islam_app/l10n/gen/app_localizations.dart';
import 'package:islam_app/my_app/locator.dart';
import 'package:islam_app/presentation/home_tab/bloc/home_tab_bloc.dart';
import 'package:islam_app/presentation/inboarding/bloc/location/location_bloc.dart';
import 'package:islam_app/presentation/inboarding/widgets/location_view.dart';
import 'package:location_manager/location_manager.dart';
import 'package:preferences/preferences.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences/shared_preferences.dart';

/// GPS says the phone is in Amman.
class _GpsInAmman extends LocationManagerBase {
  @override
  Future<bool> checkLocationPermission() async => true;

  @override
  Future<Map<String, dynamic>> getLocationDetails() async => {
    'isoCountryCode': 'JO',
    'country': 'Jordan',
    'city': 'Amman',
    'latitude': 31.96,
    'longitude': 35.93,
  };
}

/// Home leaves the context alone once it is gone, which keeps the adhan
/// planning out of these tests.
class _GoneContext extends Fake implements BuildContext {
  @override
  bool get mounted => false;
}

String _stored(String key) =>
    locator<IslamPreferences>().getValue(key: key, defaultValue: '');

Future<void> _start(Map<String, Object> saved) async {
  SharedPreferences.setMockInitialValues(saved);
  locator
    ..registerSingleton<IslamPreferences>(await IslamPreferencesImpl.create())
    ..registerSingleton<TimingUseCase>(TimingUseCase());
}

/// Allows location in setup, the way the location screen does.
Future<void> _setUpWith(
  LocationModel location,
  LocationProcessState status,
) async {
  final bloc = LocationBloc()
    ..add(LocationEvent.changeLocationStatus(status: status))
    ..add(LocationEvent.setCountryAndCityNames(location: location))
    ..add(const LocationEvent.setupLocation());
  await pumpEventQueue();
  await bloc.close();
}

Future<void> _openHome() async {
  final bloc = HomeTabBloc(locationManager: _GpsInAmman())
    ..add(HomeTabEvent.initialize(_GoneContext()));
  await pumpEventQueue();
  await bloc.close();
}

final _cairo = LocationModel(
  countryCode: 'EG',
  country: 'Egypt',
  city: 'Egypt',
  subCity: 'Egypt',
  street: '',
  thoroughfare: '',
  latitude: 30.04,
  longitude: 31.23,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const permissions = MethodChannel('flutter.baseflow.com/permissions/methods');
  const connectivity = MethodChannel('dev.fluttercommunity.plus/connectivity');

  setUp(() {
    messenger
      ..setMockMethodCallHandler(permissions, (call) async => 1) // granted
      ..setMockMethodCallHandler(connectivity, (call) async => ['none']);
  });

  tearDown(() async {
    messenger
      ..setMockMethodCallHandler(permissions, null)
      ..setMockMethodCallHandler(connectivity, null);
    await locator.reset();
  });

  test('a country picked by hand stays when Home opens', () async {
    await _start({});
    await _setUpWith(_cairo, const LocationProcessState.locationManually());
    expect(SetupUserSettingUseCase.isLocationPickedByHand(), isTrue);

    await _openHome();

    expect(_stored(DatabaseFieldLocationConstant.selectedCountryCode), 'EG');
    expect(_stored(DatabaseFieldLocationConstant.selectedCountry), 'Egypt');
  });

  test('allowing location in setup ends the hand pick', () async {
    await _start({});
    await _setUpWith(_cairo, const LocationProcessState.locationManually());
    await _setUpWith(_cairo, const LocationProcessState.havePermission());
    expect(SetupUserSettingUseCase.isLocationPickedByHand(), isFalse);

    await _openHome();

    expect(_stored(DatabaseFieldLocationConstant.selectedCity), 'Amman');
  });

  test('a hand pick made in version 2.1.0 stays too', () async {
    await _start({
      DatabaseFieldLocationConstant.selectedCountryCode: '',
      DatabaseFieldLocationConstant.selectedCountry: 'Egypt',
    });

    await _openHome();

    expect(_stored(DatabaseFieldLocationConstant.selectedCountry), 'Egypt');
  });

  test('a GPS location from version 2.1.0 is still updated', () async {
    await _start({
      DatabaseFieldLocationConstant.selectedCountryCode: 'EG',
      DatabaseFieldLocationConstant.selectedCountry: 'Egypt',
    });

    await _openHome();

    expect(_stored(DatabaseFieldLocationConstant.selectedCountry), 'Jordan');
  });

  testWidgets('every place in the list has its country code', (tester) async {
    late List<String> codes;
    late String other;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: IslamMobLocalizations.localizationsDelegates,
        supportedLocales: IslamMobLocalizations.supportedLocales,
        home: Builder(
          builder: (context) {
            final places =
                CountriesLocationManuallyUseCase.getCountriesCitiesLocationManually(
                  context,
                );
            codes = [for (final place in places) place.isoCountryCode];
            other = places.last.isoCountryCode;
            return const SizedBox();
          },
        ),
      ),
    );

    expect(other, '');
    final countries = codes.sublist(0, codes.length - 1);
    expect(countries, everyElement(matches(r'^[A-Z]{2}$')));
    expect(countries.toSet().length, countries.length);
    expect(countries, containsAll(['JO', 'SA', 'EG', 'KW', 'AE', 'PS', 'MA']));
  });

  for (final locale in const [Locale('en'), Locale('ar')]) {
    testWidgets('picking a country on a small phone with large text ($locale)', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(640, 1136);
      tester.view.devicePixelRatio = 2;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await _start({});
      var done = false;

      await tester.pumpWidget(
        MaterialApp(
          locale: locale,
          localizationsDelegates: IslamMobLocalizations.localizationsDelegates,
          supportedLocales: IslamMobLocalizations.supportedLocales,
          home: Scaffold(
            body: LocationInBoardingView(doneSelection: () => done = true),
          ),
        ),
      );
      await tester.pump();
      final localize = await IslamMobLocalizations.delegate.load(locale);

      // The screen scrolls down to the button, then to the country.
      await tester.ensureVisible(find.text(localize.allowgetlocation));
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.text(localize.allowgetlocation));
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.text(localize.location_not_now));
      await tester.pump(const Duration(seconds: 1));

      await tester.scrollUntilVisible(
        find.text(localize.egypt),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text(localize.egypt));
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.text(localize.egypt));
      await tester.pump(const Duration(seconds: 1));

      expect(done, isTrue);
      expect(_stored(DatabaseFieldLocationConstant.selectedCountryCode), 'EG');
      expect(SetupUserSettingUseCase.isLocationPickedByHand(), isTrue);
    });
  }
}
