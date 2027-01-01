import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hijri/hijri_calendar.dart';
import 'package:intl/intl.dart';
import 'package:islam_app/domain/sealed/high_latitude_method.dart';
import 'package:islam_app/domain/sealed/pray_calculation_method.dart';
import 'package:islam_app/domain/sealed/salah_time_state.dart';
import 'package:islam_app/domain/services/place_refresh_service.dart';
import 'package:islam_app/domain/services/pray_settings_changes.dart';
import 'package:islam_app/domain/usecase/calculation_setting_usecase.dart';
import 'package:islam_app/domain/usecase/get_user_setting_usecase.dart';
import 'package:islam_app/domain/usecase/hijri_usecase.dart';
import 'package:islam_app/domain/usecase/pray_manager/pray_usecase.dart';
import 'package:islam_app/domain/usecase/setup_local_notification_when_app_open_usecase.dart';
import 'package:islam_app/domain/usecase/timing_usecase.dart';
import 'package:islam_app/l10n/gen/app_localizations.dart';
import 'package:islam_app/my_app/islam_mob_app/routes.dart';
import 'package:islam_app/my_app/locator.dart';
import 'package:islam_app/presentation/calender/bloc/calender_bloc.dart';
import 'package:islam_app/presentation/home_tab/bloc/home_tab_bloc.dart';
import 'package:islam_app/presentation/home_tab/home_screen.dart';
import 'package:islam_app/presentation/home_tab/widgets/next_salah_view/next_salah_view.dart';
import 'package:islam_app/presentation/pray_calculation_setting/bloc/pray_calculation_setting_bloc.dart';
import 'package:islam_app/presentation/pray_calculation_setting/pray_calculation_setting_screen.dart';
import 'package:islam_app/presentation/pray_calculation_setting/widgets/pray_calculation_header_view.dart';
import 'package:islam_app/presentation/pray_timing_tab/bloc/pray_timing_bloc.dart';
import 'package:islam_app/presentation/pray_timing_tab/widgets/salah_timing_view/salah_timing_view.dart';
import 'package:islam_app/presentation/pray_timing_tab/widgets/salah_timing_view/widgets/salah_box.dart';
import 'package:islam_app/shared_widgets/added_minutes_note.dart';
import 'package:islam_app/shared_widgets/place_unknown_note.dart';
import 'package:islam_app/shared_widgets/refresh_place_on_open.dart';
import 'package:islam_app/shared_widgets/reload_on_pray_settings_change.dart';
import 'package:islam_mob_adhan/adhan.dart';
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

/// The Prayer tab's list, wired as its screen does it, without the ad.
class _PrayerTab extends StatelessWidget {
  const _PrayerTab();

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) =>
        PrayTimingBloc()..add(PrayTimingEvent.initialize(context)),
    child: BlocBuilder<PrayTimingBloc, PrayTimingState>(
      builder: (context, state) =>
          const SingleChildScrollView(child: SalahTimingView()),
    ),
  );
}

/// Home and the Prayer tab, both alive in the tab stack with a navigator each,
/// as the app keeps them.
Widget _bothTabs() => IndexedStack(
  children: [
    for (final tab in const <Widget>[_HomeHeader(), _PrayerTab()])
      Navigator(
        onGenerateRoute: (_) => MaterialPageRoute<void>(
          builder: (_) => ReloadOnPraySettingsChange(child: tab),
        ),
      ),
  ],
);

/// Today once Isha has passed: no prayer is left.
class _AfterIsha extends Fake implements PrayUsecase {
  @override
  SalahTimeState getNextPrayType() => const SalahTimeState.none();

  @override
  DateTime? getNextPrayTime() => null;
}

/// Home leaves the context alone once it is gone: no reminders are planned.
class _GoneContext extends Fake implements BuildContext {
  @override
  bool get mounted => false;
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

  test('after Isha the card names Fajr', () async {
    final bloc = HomeTabBloc()..prayUsecase = _AfterIsha();
    // In the order the Home screen sends them.
    bloc
      ..add(HomeTabEvent.initialize(_GoneContext()))
      ..add(HomeTabEvent.prepareNextSalahTypeAndTime());
    await pumpEventQueue();

    expect(bloc.state.nextPrayType, const SalahTimeStateFajir());
    expect(bloc.state.nextPrayDateTime, isNotNull);
    await bloc.close();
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
      "We couldn't find your current place. These times are for the last saved "
          'place and may not suit where you are now',
    ),
    (
      'ar',
      'لم نتمكن من معرفة مكانك الحالي، فالمواقيت محسوبة لآخر مكان محفوظ، '
          'وقد لا تناسب المكان الذي أنت فيه',
    ),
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

  for (final (language, note) in [
    ('en', 'The minutes you added to the prayer times were set back to zero.'),
    ('ar', 'أُعيدت الدقائق التي أضفتها إلى مواقيت الصلاة إلى الصفر.'),
  ]) {
    testWidgets('a new country says added minutes are cleared ($language)', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      const isha = DatabaseFieldPrayCalculationConstant.selectedTimeIshaMin;
      await locator<IslamPreferences>().setValue(key: isha, value: '4');

      await tester.pumpWidget(
        _app(
          const SingleChildScrollView(child: AddedMinutesNote()),
          locale: Locale(language),
        ),
      );
      expect(find.text(note), findsNothing);

      location.here = makkahPosition;
      await locator<PlaceRefreshService>().refresh();
      await tester.pumpAndSettle();

      expect(savedValue(isha, ''), '0');
      expect(find.text(note), findsOneWidget);
      final paragraph = tester.renderObject<RenderParagraph>(find.text(note));
      expect(paragraph.didExceedMaxLines, isFalse);
      expect(tester.takeException(), isNull);

      await tester.tap(find.byType(IconButton));
      await tester.pumpAndSettle();
      expect(find.text(note), findsNothing);
      expect(
        savedValue(
          DatabaseFieldPrayCalculationConstant.addedMinutesCleared,
          true,
        ),
        isFalse,
      );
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

  test('the statistics never get the method or the Asr school', () {
    const method =
        DatabaseFieldPrayCalculationConstant.selectedCalculationMethod;
    const madhab = DatabaseFieldPrayCalculationConstant.selectedMadhab;
    const minutes = DatabaseFieldPrayCalculationConstant.selectedTimeFajirMin;
    final saved = {
      method: 'PrayCalculationMethodState.jafari()',
      madhab: 'MadhabState.shafi()',
      minutes: '2',
    };

    expect(PrayCalculationSettingBloc.statisticsOf(saved), {minutes: '2'});
    // The phone itself still saves all of them.
    expect(saved, hasLength(3));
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
    final again = locator<SetupLocalNotificationWhenAppOpenUseCase>().call(
      context: tester.element(find.byType(NextSalahView)),
    );
    await tester.pump(const Duration(milliseconds: 1));
    await again;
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

  // The phone is on UTC+3. A city picked from the list can be on another date.
  for (final (name, city, moment, date, hijriDay, locale) in [
    (
      'Jakarta, the phone at 23:00',
      (latitude: -6.2088, longitude: 106.8456),
      DateTime.utc(2027, 3, 10, 20),
      '11/03/2027',
      DateTime(2027, 3, 11),
      const Locale('en'),
    ),
    (
      'Jakarta, the phone at 23:00',
      (latitude: -6.2088, longitude: 106.8456),
      DateTime.utc(2027, 3, 10, 20),
      '11/03/2027',
      DateTime(2027, 3, 11),
      const Locale('ar'),
    ),
    (
      'Gambia, the phone just after midnight',
      (latitude: 13.4549, longitude: -16.5790),
      DateTime.utc(2027, 3, 10, 21, 30),
      '10/03/2027',
      DateTime(2027, 3, 10),
      const Locale('en'),
    ),
  ]) {
    testWidgets('a picked city shows its own date: $name ($locale)', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1800, 2532);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await locator.reset();
      await registerPlaceServices(
        saved: {
          ...savedAmman,
          DatabaseFieldLocationConstant.selectedLocationByHand: true,
          DatabaseFieldLocationConstant.selectedCountryCode: '',
          DatabaseFieldLocationConstant.selectedLat: city.latitude,
          DatabaseFieldLocationConstant.selectedLong: city.longitude,
        }..remove(
          DatabaseFieldPrayCalculationConstant.lastDeviceUtcOffsetMinutes,
        ),
        location: location,
        notifications: notifications,
        now: () => moment,
      );
      final localize = await IslamMobLocalizations.delegate.load(locale);
      final weekday = date.startsWith('11')
          ? localize.thursday
          : localize.wednesday;
      final hijri = TimingUseCase().formatHijriDate(
        HijriCalendar.fromDate(hijriDay),
        localize,
      );

      for (final tab in const <Widget>[
        _HomeHeader(),
        SingleChildScrollView(child: SalahTimingView()),
      ]) {
        await tester.pumpWidget(_app(tab, locale: locale));
        await tester.pumpAndSettle();
        expect(find.text(date), findsOneWidget, reason: '$tab');
        expect(find.text(weekday), findsOneWidget, reason: '$tab');
        expect(find.text(hijri), findsOneWidget, reason: '$tab');
        await tester.pumpWidget(const SizedBox());
      }
    });
  }

  test("the calendar opens on the picked city's month", () async {
    await locator.reset();
    // 20:00 UTC on the last day of Ramadan is already Shawwal in Jakarta.
    final shawwal = HijriCalendar().hijriToGregorian(1448, 10, 1);
    await registerPlaceServices(
      saved: {
        ...savedAmman,
        DatabaseFieldLocationConstant.selectedLocationByHand: true,
        DatabaseFieldLocationConstant.selectedCountryCode: '',
        DatabaseFieldLocationConstant.selectedLat: -6.2088,
        DatabaseFieldLocationConstant.selectedLong: 106.8456,
      }..remove(
        DatabaseFieldPrayCalculationConstant.lastDeviceUtcOffsetMinutes,
      ),
      location: location,
      notifications: notifications,
      now: () => DateTime.utc(shawwal.year, shawwal.month, shawwal.day - 1, 20),
    );

    expect(HijriUsecase.getThisMonthHijriDateName(), 'Shawwal');
    expect(HijriUsecase.getHijriDateFromMonthName('Muharram').hYear, 1448);

    final bloc = CalenderBloc()
      ..add(const CalenderEvent.prepareSalahTiming());
    await pumpEventQueue();

    expect((bloc.state.year, bloc.state.month), (1448, 10));
    expect(bloc.state.list.where((day) => day.isToday), hasLength(1));
    // The first of the month is today.
    expect(bloc.state.list.first.isToday, isTrue);
    await bloc.close();
  });

  // December, when Egypt is on +2, with +3 set by hand: one clock everywhere.
  for (final (name, byHandPick) in [
    ('a city picked from the list', true),
    ('a located phone', false),
  ]) {
    testWidgets('a difference set by hand shows the same minutes: $name', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1800, 2532);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      const cairo = (latitude: 30.0444, longitude: 31.2357);
      // 08:00 in Cairo by the hand-set difference: Dhuhr is next.
      final moment = DateTime.utc(2026, 12, 30, 5);
      await locator.reset();
      await registerPlaceServices(
        saved: {
          ...savedAmman,
          DatabaseFieldLocationConstant.selectedLocationByHand: byHandPick,
          DatabaseFieldLocationConstant.selectedCountryCode: 'EG',
          DatabaseFieldLocationConstant.selectedLat: cairo.latitude,
          DatabaseFieldLocationConstant.selectedLong: cairo.longitude,
          DatabaseFieldPrayCalculationConstant.selectedCalculationMethod:
              'PrayCalculationMethodState.egypt()',
          DatabaseFieldPrayCalculationConstant.selectedDifferenceWithUTCHour:
              '3',
          DatabaseFieldPrayCalculationConstant.lastDeviceUtcOffsetMinutes: 120,
          DatabaseFieldPrayCalculationConstant.placeZoneOffsets: '120,180',
          DatabaseFieldPrayCalculationConstant.praySettingsCountryCode: 'EG',
        },
        location: location,
        notifications: notifications,
        now: () => moment,
        offsetAt: (_) => const Duration(hours: 2),
      );
      final dhuhr = PrayerTimes(
        Coordinates(cairo.latitude, cairo.longitude),
        DateComponents(2026, 12, 30),
        CalculationMethod.egyptian.getParameters(),
        utcOffset: const Duration(hours: 3),
      ).dhuhr;
      final shown = DateFormat('hh:mm').format(dhuhr);
      // At +3 Dhuhr is just before one.
      expect(dhuhr.hour, 12);

      // Home.
      await tester.pumpWidget(_app(const _HomeHeader()));
      await tester.pumpAndSettle();
      final home = tester
          .element(find.byType(NextSalahView))
          .read<HomeTabBloc>()
          .state;
      expect(home.nextPrayType, const SalahTimeStateZhur());
      expect(home.nextPrayDateTime, dhuhr);
      await tester.pumpWidget(const SizedBox());

      // The Prayer tab.
      await tester.pumpWidget(
        _app(const SingleChildScrollView(child: SalahTimingView())),
      );
      await tester.pumpAndSettle();
      expect(_shownDhuhr(shown), findsOneWidget);
      await tester.pumpWidget(const SizedBox());

      // The calendar.
      final bloc = CalenderBloc()
        ..add(const CalenderEvent.prepareSalahTiming());
      await tester.pump();
      expect(bloc.state.list.singleWhere((day) => day.isToday).zhurTime, shown);
      // Not awaited: the test's clock is not running.
      unawaited(bloc.close());
    });
  }

  testWidgets('one plan when Home and the Prayer tab both ask', (tester) async {
    // Wide: the test font is much wider than the app's.
    tester.view.physicalSize = const Size(1800, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app(_bothTabs()));
    await tester.pumpAndSettle();
    expect(notifications.cancels, 1);
    final amman = Map.of(notifications.scheduled);
    expect(amman, isNotEmpty);

    location.here = makkahPosition;
    await locator<PlaceRefreshService>().refresh();
    await tester.pumpAndSettle();

    expect(notifications.cancels, 2);
    expect(notifications.scheduled, isNot(amman));
    expect(tester.takeException(), isNull);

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

    notifications.hold = Completer<void>();
    final first = plan();
    await tester.pump(const Duration(milliseconds: 1));
    await locator<IslamPreferences>().saveMultiValue(
      data: {
        DatabaseFieldLocationConstant.selectedLat: makkahPosition.latitude,
        DatabaseFieldLocationConstant.selectedLong: makkahPosition.longitude,
      },
    );
    final skipped = plan();
    final latest = plan();
    await tester.pump(const Duration(milliseconds: 1));
    // Both wait for the first one, which is still busy.
    expect(notifications.cancels, 1);

    notifications.hold!.complete();
    await tester.pump(const Duration(milliseconds: 1));
    await Future.wait([first, skipped, latest]);

    // The first one, then one for both later requests.
    expect(notifications.cancels, 2);
    final after = Map.of(notifications.scheduled);
    final again = plan();
    await tester.pump(const Duration(milliseconds: 1));
    await again;
    expect(after, notifications.scheduled);
  });
}
