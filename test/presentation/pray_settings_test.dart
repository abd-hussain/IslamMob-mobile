import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islam_app/domain/services/pray_settings_changes.dart';
import 'package:islam_app/domain/usecase/get_user_setting_usecase.dart';
import 'package:islam_app/domain/usecase/pray_manager/pray_usecase.dart';
import 'package:islam_app/domain/usecase/setup_user_setting_usecase.dart';
import 'package:islam_app/l10n/gen/app_localizations.dart';
import 'package:islam_app/my_app/islam_mob_app/routes.dart';
import 'package:islam_app/my_app/locator.dart';
import 'package:islam_app/presentation/pray_calculation_setting/bloc/pray_calculation_sealed.dart';
import 'package:islam_app/presentation/pray_calculation_setting/bloc/pray_calculation_setting_bloc.dart';
import 'package:islam_app/presentation/pray_calculation_setting/pray_calculation_setting_screen.dart';
import 'package:islam_app/shared_widgets/bottomsheet/setting_bottomsheet.dart';
import 'package:islam_app/shared_widgets/reload_on_pray_settings_change.dart';
import 'package:preferences/preferences.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences/shared_preferences.dart';

/// Amman, onboarding finished, 5 minutes added to Fajr and 2 taken from Isha.
const Map<String, Object> _saved = {
  DatabaseFieldInBoardingStageConstant.finishInBoarding: true,
  DatabaseFieldInBoardingStageConstant.inBoardingStage: 4,
  DatabaseFieldLocationConstant.selectedLat: 31.963158,
  DatabaseFieldLocationConstant.selectedLong: 35.930359,
  DatabaseFieldPrayCalculationConstant.selectedDifferenceWithUTCHour: '3',
  DatabaseFieldPrayCalculationConstant.selectedDifferenceWithUTCMin: '0',
  DatabaseFieldPrayCalculationConstant.selectedTimeFajirMin: '5',
  DatabaseFieldPrayCalculationConstant.selectedTimeIshaMin: '-2',
};

Future<PrayCalculationSettingBloc> _openSettings() async {
  final bloc = PrayCalculationSettingBloc()
    ..add(PrayCalculationSettingEvent.setup());
  // The application time is the last preview value to arrive.
  await bloc.stream.firstWhere((state) => state.applicationTime != null);
  return bloc;
}

Widget _app(Widget home, {Locale locale = const Locale('en')}) => MaterialApp(
  locale: locale,
  localizationsDelegates: IslamMobLocalizations.localizationsDelegates,
  supportedLocales: IslamMobLocalizations.supportedLocales,
  onGenerateRoute: (settings) => MaterialPageRoute<void>(
    // The real screens are Scaffolds, which the messages need.
    builder: (_) => settings.name == RoutesConstants.inBoardingScreen
        ? const Scaffold(body: Text('first start'))
        : Scaffold(body: home),
  ),
);

bool _onboardingDone() => locator<IslamPreferences>().getValue(
  key: DatabaseFieldInBoardingStageConstant.finishInBoarding,
  defaultValue: true,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues(_saved);
    locator
      ..registerSingleton<IslamPreferences>(await IslamPreferencesImpl.create())
      ..registerSingleton<PraySettingsChanges>(PraySettingsChanges())
      ..registerFactory<GetUserSettingUseCase>(GetUserSettingUseCase.new);
  });

  tearDown(() async => locator.reset());

  test('the preview adds the saved minutes once, like the app', () async {
    final bloc = await _openSettings();
    final shown = PrayUsecase().getAllPrayTimeAsDateTimeForToday();

    expect(bloc.state.fajirTime, shown.fajir);
    expect(bloc.state.ishaTime, shown.isha);
    expect(bloc.state.duherTime, shown.dhuhr);
    await bloc.close();
  });

  test('saving stores the minutes first, then tells the screens', () async {
    final bloc = await _openSettings();
    String? storedWhenTold;
    locator<PraySettingsChanges>().addListener(() {
      storedWhenTold = locator<IslamPreferences>().getValue(
        key: DatabaseFieldPrayCalculationConstant.selectedTimeFajirMin,
        defaultValue: '',
      );
    });

    bloc.add(
      PrayCalculationSettingEvent.updateAzanTypeInMin(
        minutes: 9,
        azanType: const AzanTypeForEditMinState.fajir(),
      ),
    );
    await pumpEventQueue();
    bloc.add(PrayCalculationSettingEvent.saveChanges());
    // The screen closes right after it asks to save.
    await Future<void>.delayed(Duration.zero);
    await bloc.close();

    expect(storedWhenTold, '9');
  });

  testWidgets('a tab is built again after the settings are saved', (
    tester,
  ) async {
    var builds = 0;
    await tester.pumpWidget(
      ReloadOnPraySettingsChange(child: _Probe(onCreate: () => builds++)),
    );
    expect(builds, 1);

    locator<PraySettingsChanges>().saved();
    await tester.pump();

    expect(builds, 2);
  });

  for (final locale in const [Locale('en'), Locale('ar')]) {
    testWidgets('Change Location opens the first start ($locale)', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          Builder(
            builder: (context) => TextButton(
              onPressed: () =>
                  SettingBottomSheet().showBottomSheet(context: context),
              child: const Text('open'),
            ),
          ),
          locale: locale,
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      final localize = await IslamMobLocalizations.delegate.load(locale);
      await tester.tap(find.text(localize.changeLocationSettings));
      await tester.pumpAndSettle();

      expect(find.text('first start'), findsOneWidget);
      expect(_onboardingDone(), isFalse);
      expect(_storedMinutes(), ['0', '0']);
      expect(find.text(localize.addedMinutesReset), findsOneWidget);
    });
  }

  testWidgets('Factory Reset opens the first start', (tester) async {
    tester.view.physicalSize = const Size(1170, 3000);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app(const PrayCalculationSettingScreen()));
    await tester.pumpAndSettle();

    final localize = await IslamMobLocalizations.delegate.load(
      const Locale('en'),
    );
    await tester.ensureVisible(find.text(localize.factoryReset));
    await tester.pumpAndSettle();
    await tester.tap(find.text(localize.factoryReset));
    await tester.pumpAndSettle();

    expect(find.text('first start'), findsOneWidget);
    expect(_onboardingDone(), isFalse);
    expect(_storedMinutes(), ['0', '0']);
    expect(find.text(localize.addedMinutesReset), findsOneWidget);
  });

  test('nothing to tell when no minutes were added', () async {
    await locator<IslamPreferences>().saveMultiValue(
      data: {
        DatabaseFieldPrayCalculationConstant.selectedTimeFajirMin: '0',
        DatabaseFieldPrayCalculationConstant.selectedTimeIshaMin: '0',
      },
    );

    expect(await SetupUserSettingUseCase.restartSetup(), isFalse);
  });
}

/// The stored Fajr and Isha minutes.
List<String> _storedMinutes() => [
  for (final key in [
    DatabaseFieldPrayCalculationConstant.selectedTimeFajirMin,
    DatabaseFieldPrayCalculationConstant.selectedTimeIshaMin,
  ])
    locator<IslamPreferences>().getValue(key: key, defaultValue: ''),
];

class _Probe extends StatefulWidget {
  const _Probe({required this.onCreate});

  final VoidCallback onCreate;

  @override
  State<_Probe> createState() => _ProbeState();
}

class _ProbeState extends State<_Probe> {
  @override
  void initState() {
    super.initState();
    widget.onCreate();
  }

  @override
  Widget build(BuildContext context) => const SizedBox();
}
