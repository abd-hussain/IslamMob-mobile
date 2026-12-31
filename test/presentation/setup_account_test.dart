import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islam_app/domain/services/place_clock.dart';
import 'package:islam_app/domain/services/place_refresh_service.dart';
import 'package:islam_app/l10n/gen/app_localizations.dart';
import 'package:islam_app/my_app/islam_mob_app/routes.dart';
import 'package:islam_app/my_app/locator.dart';
import 'package:islam_app/presentation/inboarding/inboarding_screen.dart';
import 'package:preferences/preferences.dart';

import '../helpers/place_fakes.dart';

const _hours =
    DatabaseFieldPrayCalculationConstant.selectedDifferenceWithUTCHour;
const _minutes =
    DatabaseFieldPrayCalculationConstant.selectedDifferenceWithUTCMin;
const _lastMinutes =
    DatabaseFieldPrayCalculationConstant.lastDeviceUtcOffsetMinutes;
const _method = DatabaseFieldPrayCalculationConstant.selectedCalculationMethod;

/// The last step of the first start, on a phone on Amman's clock (UTC+3).
Map<String, Object> _lastStep({
  required bool byHand,
  required double latitude,
  required double longitude,
}) => {
  DatabaseFieldInBoardingStageConstant.inBoardingStage: 4,
  DatabaseFieldLocationConstant.selectedLocationByHand: byHand,
  DatabaseFieldLocationConstant.selectedCountryCode: '',
  DatabaseFieldLocationConstant.selectedCountry: 'Picked',
  DatabaseFieldLocationConstant.selectedLat: latitude,
  DatabaseFieldLocationConstant.selectedLong: longitude,
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const connectivity = MethodChannel('dev.fluttercommunity.plus/connectivity');

  setUp(
    () => messenger.setMockMethodCallHandler(
      connectivity,
      (call) async => ['none'],
    ),
  );

  tearDown(() async {
    messenger.setMockMethodCallHandler(connectivity, null);
    await locator.reset();
  });

  Future<void> start(Map<String, Object> saved) => registerPlaceServices(
    saved: saved,
    location: FakeLocation(),
    notifications: FakeNotifications(),
    now: () => DateTime.utc(2026, 12, 29, 9),
  );

  /// Opens the first start at its last step and waits for the setup.
  Future<IslamMobLocalizations> openLastStep(WidgetTester tester) async {
    // A phone held upright.
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: IslamMobLocalizations.localizationsDelegates,
        supportedLocales: IslamMobLocalizations.supportedLocales,
        routes: {
          RoutesConstants.mainContainer: (_) => const Text('main container'),
        },
        home: const InBoardingScreen(),
      ),
    );
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    return IslamMobLocalizations.delegate.load(const Locale('en'));
  }

  void expectClock(int hours) {
    expect(savedValue(_hours, ''), '$hours');
    expect(savedValue(_minutes, ''), '0');
    expect(savedValue<int>(_lastMinutes, -1), hours * 60);
    expect(PlaceClock.current.offsetPickedByHand, isFalse);
  }

  for (final (name, latitude, longitude, hours) in const [
    ('Gambia', 13.4549, -16.5790, 0),
    ('Indonesia', -6.2088, 106.8456, 7),
  ]) {
    testWidgets('$name keeps its clock when the last step is drawn again', (
      tester,
    ) async {
      await start(
        _lastStep(byHand: true, latitude: latitude, longitude: longitude),
      );
      final localize = await openLastStep(tester);
      expectClock(hours);

      await locator<PlaceRefreshService>().refresh();
      // Anything saved since the setup must survive the last redraw.
      await locator<IslamPreferences>().setValue<String>(
        key: _method,
        value: 'saved since',
      );

      // Closing the first start draws the last step again.
      await tester.tap(find.text(localize.startyourjourney));
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }

      expect(find.text('main container'), findsOneWidget);
      expectClock(hours);
      expect(savedValue(_method, ''), 'saved since');
    });
  }

  testWidgets("a place found by the phone keeps the phone's clock", (
    tester,
  ) async {
    await start(
      _lastStep(byHand: false, latitude: 13.4549, longitude: -16.5790),
    );

    await openLastStep(tester);

    expectClock(3);
  });
}
