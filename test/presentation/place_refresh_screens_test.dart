import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:islam_app/domain/sealed/high_latitude_method.dart';
import 'package:islam_app/domain/sealed/pray_calculation_method.dart';
import 'package:islam_app/domain/sealed/salah_time_state.dart';
import 'package:islam_app/domain/services/place_refresh_service.dart';
import 'package:islam_app/domain/services/pray_settings_changes.dart';
import 'package:islam_app/domain/usecase/calculation_setting_usecase.dart';
import 'package:islam_app/domain/usecase/get_user_setting_usecase.dart';
import 'package:islam_app/domain/usecase/pray_manager/pray_usecase.dart';
import 'package:islam_app/domain/usecase/setup_local_notification_when_app_open_usecase.dart';
import 'package:islam_app/l10n/gen/app_localizations.dart';
import 'package:islam_app/my_app/islam_mob_app/routes.dart';
import 'package:islam_app/my_app/locator.dart';
import 'package:islam_app/presentation/home_tab/bloc/home_tab_bloc.dart';
import 'package:islam_app/presentation/home_tab/home_screen.dart';
import 'package:islam_app/presentation/home_tab/widgets/next_salah_view/next_salah_view.dart';
import 'package:islam_app/presentation/pray_calculation_setting/bloc/pray_calculation_setting_bloc.dart';
import 'package:islam_app/presentation/pray_calculation_setting/pray_calculation_setting_screen.dart';
import 'package:islam_app/presentation/pray_calculation_setting/widgets/pray_calculation_header_view.dart';
import 'package:islam_app/presentation/pray_timing_tab/widgets/salah_timing_view/salah_timing_view.dart';
import 'package:islam_app/presentation/pray_timing_tab/widgets/salah_timing_view/widgets/salah_box.dart';
import 'package:islam_app/shared_widgets/place_unknown_note.dart';
import 'package:islam_app/shared_widgets/refresh_place_on_open.dart';
import 'package:islam_app/shared_widgets/reload_on_pray_settings_change.dart';
import 'package:preferences/preferences.dart';

import '../helpers/place_fakes.dart';

Widget _app(Widget child, {Locale locale = const Locale('en')}) => MaterialApp(
  locale: locale,
  localizationsDelegates: IslamMobLocalizations.localizationsDelegates,
  supportedLocales: IslamMobLocalizations.supportedLocales,
  home: Scaffold(body: child),
);

/// The top of Home, wired as the Home screen does it, without the ad.
class _HomeHeader extends StatelessWidget {
  const _HomeHeader();

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) => HomeTabBloc()
      ..add(HomeTabEvent.initialize(context))
      ..add(HomeTabEvent.prepareNextSalahTypeAndTime()),
    child: BlocBuilder<HomeTabBloc, HomeTabState>(
      buildWhen: HomeScreen.cardChanged,
      builder: (context, state) => state.nextPrayDateTime == null
          ? const SizedBox()
          : SingleChildScrollView(
              child: NextSalahView(
                salahType: state.nextPrayType,
                targetTime: state.nextPrayDateTime!,
                onTimerFinished: () {},
              ),
            ),
    ),
  );
}

/// Today's Dhuhr as the list shows it. Amman and Makkah differ on every day of
/// the year, being four degrees of longitude apart.
String _dhuhr() => DateFormat(
  'hh:mm',
).format(PrayUsecase().getAllPrayTimeAsDateTimeForToday().dhuhr);

Finder _shownDhuhr(String time) => find.descendant(
  of: find.byWidgetPredicate(
    (widget) =>
        widget is SalahBox && widget.salahType == const SalahTimeStateZhur(),
  ),
  matching: find.text(time),
);

void main() {
  late FakeLocation location;
  late FakeNotifications notifications;

  setUp(() async {
    location = FakeLocation();
    notifications = FakeNotifications();
    await registerPlaceServices(
      saved: savedAmman,
      location: location,
      notifications: notifications,
    );

    final messenger =
        TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
    // Notifications allowed, no internet.
    messenger.setMockMethodCallHandler(
      const MethodChannel('flutter.baseflow.com/permissions/methods'),
      (call) async => 1,
    );
    messenger.setMockMethodCallHandler(
      const MethodChannel('dev.fluttercommunity.plus/connectivity'),
      (call) async => ['none'],
    );
  });

  tearDown(() async => locator.reset());

  test('Home, the Prayer tab and the calendar reload on a new place', () {
    for (final route in [
      RoutesConstants.homeScreen,
      RoutesConstants.prayTimesScreen,
      RoutesConstants.calenderScreen,
      RoutesConstants.prayCalculationSettingScreen,
    ]) {
      expect(routes[route], isA<ReloadOnPraySettingsChange>(), reason: route);
    }
  });

  test('the Home card is built again when the name or time changes', () {
    final shown = HomeTabState(
      nextPrayType: const SalahTimeStateZhur(),
      nextPrayDateTime: DateTime(2026, 12, 29, 11, 36),
    );
    bool rebuilds(HomeTabState next) => HomeScreen.cardChanged(shown, next);

    expect(rebuilds(shown), isFalse);
    expect(
      rebuilds(shown.copyWith(nextPrayType: const SalahTimeStateAsr())),
      isTrue,
    );
    expect(
      rebuilds(
        shown.copyWith(nextPrayDateTime: DateTime(2026, 12, 29, 12, 20)),
      ),
      isTrue,
    );
  });

  for (final (language, note) in [
    (
      'en',
      "Your location couldn't be found. These prayer times are for the last "
          'saved place.',
    ),
    ('ar', 'تعذّر تحديد موقعك. المواقيت المعروضة لآخر مكان محفوظ.'),
  ]) {
    testWidgets('a note shows while the position is unknown ($language)', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      await tester.pumpWidget(
        _app(
          const SingleChildScrollView(child: PlaceUnknownNote()),
          locale: Locale(language),
        ),
      );
      expect(find.text(note), findsNothing);

      location.here = null;
      await locator<PlaceRefreshService>().refresh();
      await tester.pumpAndSettle();

      expect(find.text(note), findsOneWidget);
      final paragraph = tester.renderObject<RenderParagraph>(find.text(note));
      expect(paragraph.didExceedMaxLines, isFalse);
      expect(tester.takeException(), isNull);

      location.here = ammanPosition;
      await locator<PlaceRefreshService>().refresh();
      await tester.pumpAndSettle();
      expect(find.text(note), findsNothing);
    });
  }

  testWidgets('open calculation settings follow, so Save keeps new values', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1800, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    locator.registerFactory<GetUserSettingUseCase>(GetUserSettingUseCase.new);
    PrayCalculationSettingBloc bloc() => tester
        .element(find.byType(PrayCalculationHeaderView))
        .read<PrayCalculationSettingBloc>();

    await tester.pumpWidget(
      _app(
        const ReloadOnPraySettingsChange(child: PrayCalculationSettingScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      bloc().state.calculationMethod,
      const PrayCalculationMethodState.jordanAwqaf(),
    );

    // The app moves to another country while the screen is open.
    await locator<IslamPreferences>().setValue(
      key: DatabaseFieldPrayCalculationConstant.selectedCalculationMethod,
      value: 'PrayCalculationMethodState.ummAlQura()',
    );
    locator<PraySettingsChanges>().saved();
    await tester.pumpAndSettle();
    expect(
      bloc().state.calculationMethod,
      const PrayCalculationMethodState.ummAlQura(),
    );

    bloc().add(PrayCalculationSettingEvent.saveChanges());
    await tester.pumpAndSettle();
    expect(
      savedValue(
        DatabaseFieldPrayCalculationConstant.selectedCalculationMethod,
        '',
      ),
      'PrayCalculationMethodState.ummAlQura()',
    );
  });

  test('with no high latitude rule, «منتصف الليل» is the one shown', () {
    final localizations = lookupIslamMobLocalizations(const Locale('ar'));
    final rules = CalculationSettingUsecase.getHightLatitudeCaluclationList(
      localizations,
      const PrayHightLatitudeCaluclationState.none(),
    );

    expect(rules, hasLength(3));
    expect(rules.where((rule) => rule.isSelected).map((rule) => rule.name), [
      localizations.hightLatitudeCaluclationMidnight,
    ]);
  });

  testWidgets('it looks on opening and on return from the background', (
    tester,
  ) async {
    await tester.pumpWidget(const RefreshPlaceOnOpen(child: SizedBox()));
    await tester.pumpAndSettle();
    expect(location.reads, 1);

    Future<void> go(List<AppLifecycleState> states) async {
      for (final state in states) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await tester.pumpAndSettle();
    }

    // A dialog or the notification shade is not the background.
    await go([AppLifecycleState.inactive, AppLifecycleState.resumed]);
    expect(location.reads, 1);

    await go([
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]);
    expect(location.reads, 2);
  });

  for (final locale in const [Locale('en'), Locale('ar')]) {
    testWidgets('the Prayer tab shows the new city at once ($locale)', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final amman = _dhuhr();

      await tester.pumpWidget(
        _app(
          const ReloadOnPraySettingsChange(
            child: SingleChildScrollView(child: SalahTimingView()),
          ),
          locale: locale,
        ),
      );
      await tester.pumpAndSettle();
      expect(_shownDhuhr(amman), findsOneWidget);

      location.here = makkahPosition;
      await tester.pumpWidget(
        _app(
          const RefreshPlaceOnOpen(
            child: ReloadOnPraySettingsChange(
              child: SingleChildScrollView(child: SalahTimingView()),
            ),
          ),
          locale: locale,
        ),
      );
      await tester.pumpAndSettle();

      final makkah = _dhuhr();
      expect(makkah, isNot(amman));
      expect(_shownDhuhr(makkah), findsOneWidget);
      expect(_shownDhuhr(amman), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Home and the reminders follow the new city', (tester) async {
    // Wide: the test font is much wider than the app's.
    tester.view.physicalSize = const Size(1800, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _app(const ReloadOnPraySettingsChange(child: _HomeHeader())),
    );
    await tester.pumpAndSettle();
    final ammanReminders = Map.of(notifications.scheduled);
    expect(ammanReminders, isNotEmpty);
    expect(notifications.cancels, 1);

    location.here = makkahPosition;
    await locator<PlaceRefreshService>().refresh();
    await tester.pumpAndSettle();

    // Planned once more, for Makkah only.
    expect(notifications.cancels, 2);
    final reloaded = Map.of(notifications.scheduled);
    expect(reloaded, isNot(ammanReminders));
    await locator<SetupLocalNotificationWhenAppOpenUseCase>().call(
      context: tester.element(find.byType(NextSalahView)),
    );
    expect(notifications.scheduled, reloaded);

    final home = tester
        .element(find.byType(NextSalahView))
        .read<HomeTabBloc>()
        .state;
    final makkah = PrayUsecase();
    if (makkah.getNextPrayTime() != null) {
      expect(home.nextPrayDateTime, makkah.getNextPrayTime());
    }

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('an older plan can never write over a newer one', (tester) async {
    late BuildContext context;
    await tester.pumpWidget(
      _app(
        Builder(
          builder: (c) {
            context = c;
            return const SizedBox();
          },
        ),
      ),
    );
    Future<void> plan() => locator<SetupLocalNotificationWhenAppOpenUseCase>()
        .call(context: context);

    final first = plan();
    await locator<IslamPreferences>().saveMultiValue(
      data: {
        DatabaseFieldLocationConstant.selectedLat: makkahPosition.latitude,
        DatabaseFieldLocationConstant.selectedLong: makkahPosition.longitude,
      },
    );
    final skipped = plan();
    final latest = plan();
    await Future.wait([first, skipped, latest]);

    // The first one, then one for both later requests.
    expect(notifications.cancels, 2);
    final after = Map.of(notifications.scheduled);
    await plan();
    expect(after, notifications.scheduled);
  });
}
