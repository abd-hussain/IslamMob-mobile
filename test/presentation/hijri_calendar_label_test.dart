import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islam_app/domain/sealed/salah_time_state.dart';
import 'package:islam_app/domain/usecase/timing_usecase.dart';
import 'package:islam_app/l10n/gen/app_localizations.dart';
import 'package:islam_app/my_app/locator.dart';
import 'package:islam_app/presentation/calender/bloc/calender_bloc.dart';
import 'package:islam_app/presentation/calender/widgets/month_selection_view.dart';
import 'package:islam_app/presentation/home_tab/bloc/home_tab_bloc.dart';
import 'package:islam_app/presentation/home_tab/widgets/next_salah_view/next_salah_view.dart';
import 'package:islam_app/presentation/pray_timing_tab/widgets/salah_timing_view/widgets/day_box.dart';
import 'package:preferences/preferences.dart';

import '../helpers/memory_preferences.dart';

/// 29 December 2026 as the screens have always written it, with the short
/// English month name.
const _hijriToday = '20/Raj/1448';

/// The test font is far wider than the app's, so the screen is wide: how the
/// label fits a phone is checked on the phone.
Future<void> show(
  WidgetTester tester,
  Widget child, {
  required String language,
}) async {
  tester.view.physicalSize = const Size(800, 1200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MaterialApp(
      locale: Locale(language),
      localizationsDelegates: IslamMobLocalizations.localizationsDelegates,
      supportedLocales: IslamMobLocalizations.supportedLocales,
      home: Scaffold(body: SingleChildScrollView(child: child)),
    ),
  );
  await tester.pump();
  await tester.pump();
}

/// The label is there once, and none of it is cut off.
void expectWholeLabel(WidgetTester tester, String label) {
  expect(find.text(label), findsOneWidget);
  final paragraph = tester.renderObject<RenderParagraph>(find.text(label));
  expect(paragraph.didExceedMaxLines, isFalse);
}

void main() {
  setUp(() {
    locator.registerSingleton<IslamPreferences>(MemoryPreferences());
    locator.registerSingleton<TimingUseCase>(
      TimingUseCase(now: () => DateTime(2026, 12, 29, 10)),
    );
  });

  tearDown(() => locator.reset());

  for (final (language, label) in [
    ('ar', 'تقويم أم القرى'),
    ('en', 'Umm al-Qura calendar'),
  ]) {
    testWidgets('Home names the calendar ($language)', (tester) async {
      await show(
        tester,
        BlocProvider(
          create: (_) =>
              HomeTabBloc()..add(HomeTabEvent.prepareNextSalahTypeAndTime()),
          // As Home does: the card only once the bloc has a time.
          child: BlocBuilder<HomeTabBloc, HomeTabState>(
            builder: (context, state) => state.nextPrayDateTime == null
                ? const SizedBox()
                : NextSalahView(
                    salahType: const SalahTimeStateZhur(),
                    targetTime: DateTime(2026, 12, 29, 12),
                    onTimerFinished: () {},
                  ),
          ),
        ),
        language: language,
      );

      expect(find.text(_hijriToday), findsOneWidget);
      expectWholeLabel(tester, label);

      // Stops the countdown.
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('Prayer times names the calendar ($language)', (tester) async {
      await show(
        tester,
        DayBox(
          index: 3,
          onArrowNextPressed: () {},
          onArrowPreviousPressed: () {},
        ),
        language: language,
      );
      expect(find.text(_hijriToday), findsOneWidget);
      expectWholeLabel(tester, label);
    });

    testWidgets('the calendar screen names it ($language)', (tester) async {
      await show(
        tester,
        BlocProvider(
          create: (_) =>
              CalenderBloc()
                ..add(const CalenderEvent.fillMonthNameFirstTime()),
          child: const Center(child: MonthSelectionView()),
        ),
        language: language,
      );

      expectWholeLabel(tester, label);
    });
  }
}
