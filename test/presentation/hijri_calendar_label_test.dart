import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islam_app/domain/sealed/salah_time_state.dart';
import 'package:islam_app/domain/usecase/hijri_usecase.dart';
import 'package:islam_app/domain/usecase/timing_usecase.dart';
import 'package:islam_app/l10n/gen/app_localizations.dart';
import 'package:islam_app/my_app/locator.dart';
import 'package:islam_app/presentation/calender/bloc/calender_bloc.dart';
import 'package:islam_app/presentation/calender/calender_screen.dart';
import 'package:islam_app/presentation/calender/widgets/month_selection_view.dart';
import 'package:islam_app/presentation/home_tab/bloc/home_tab_bloc.dart';
import 'package:islam_app/presentation/home_tab/widgets/next_salah_view/next_salah_view.dart';
import 'package:islam_app/presentation/pray_timing_tab/widgets/salah_timing_view/widgets/day_box.dart';
import 'package:islam_app/shared_widgets/hijri_calendar_label.dart';
import 'package:preferences/preferences.dart';

import '../helpers/memory_preferences.dart';

const _nightNote =
    'الأصل أن الليلة تتبع اليوم الذي بعدها وتبدأ من غروب الشمس، أما التاريخ هنا فيتغيّر الساعة 12 ليلًا';
const _monthNote =
    'بداية الشهر هنا محسوبة، والمعتمد ما تعلنه الجهة الرسمية في بلدك';

/// The test font is far wider than the app's, so the screen is wide: how the
/// texts fit a phone is checked on the phone.
Future<void> show(
  WidgetTester tester,
  Widget child, {
  required String language,
  bool wholeScreen = false,
}) async {
  tester.view.physicalSize = const Size(800, 1200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MaterialApp(
      locale: Locale(language),
      localizationsDelegates: IslamMobLocalizations.localizationsDelegates,
      supportedLocales: IslamMobLocalizations.supportedLocales,
      home: wholeScreen
          ? child
          : Scaffold(body: SingleChildScrollView(child: child)),
    ),
  );
  await tester.pump();
  await tester.pump();
}

/// [text] is there once, and none of it is cut off.
void expectWhole(WidgetTester tester, String text) {
  expect(find.text(text), findsOneWidget);
  final paragraph = tester.renderObject<RenderParagraph>(find.text(text));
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

  // The reviewer has not given the English notes yet, so English shows none.
  for (final (language, label, today, nightNote, monthNote) in [
    ('ar', 'تقويم أم القرى', '20 رجب 1448', _nightNote, _monthNote),
    ('en', 'Umm al-Qura calendar', '20 Rajab 1448', null, null),
  ]) {
    testWidgets('Home writes the date and names its calendar ($language)', (
      tester,
    ) async {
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

      expectWhole(tester, today);
      expectWhole(tester, label);
      if (nightNote != null) {
        expectWhole(tester, nightNote);
      } else {
        expect(find.byType(HijriNightNote), findsOneWidget);
        expect(tester.getSize(find.byType(HijriNightNote)).height, 0);
      }

      // Stops the countdown.
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('Prayer times writes the date and names it ($language)', (
      tester,
    ) async {
      await show(
        tester,
        DayBox(
          index: 3,
          onArrowNextPressed: () {},
          onArrowPreviousPressed: () {},
        ),
        language: language,
      );
      expectWhole(tester, today);
      expectWhole(tester, label);
    });

    testWidgets('the calendar names every month, and notes the three whose '
        'start matters ($language)', (tester) async {
      final localizations = lookupIslamMobLocalizations(Locale(language));
      final names = HijriUsecase.getMonthNames();

      for (var month = 1; month <= 12; month++) {
        // Reached with an arrow, as on the screen.
        final event = month == 1
            ? CalenderEvent.previousMonth(names[1])
            : CalenderEvent.nextMonth(names[month - 2]);
        await show(
          tester,
          BlocProvider(
            key: ValueKey(month),
            create: (_) => CalenderBloc()..add(event),
            child: const Center(child: MonthSelectionView()),
          ),
          language: language,
        );

        final name = HijriUsecase.localizedMonthName(localizations, month);
        expectWhole(tester, name);
        expectWhole(tester, label);
        expect(
          find.text(_monthNote),
          monthNote != null && const [9, 10, 12].contains(month)
              ? findsOneWidget
              : findsNothing,
          reason: name,
        );
      }
    });
  }

  for (final (language, days) in [
    (
      'ar',
      [
        'الاحد',
        'الاثنين',
        'الثلاثاء',
        'الاربعاء',
        'الخميس',
        'الجمعة',
        'السبت',
      ],
    ),
    (
      'en',
      [
        'Sunday',
        'Monday',
        'Tuesday',
        'Wednesday',
        'Thursday',
        'Friday',
        'Saturday',
      ],
    ),
  ]) {
    testWidgets('the calendar rows write whole day names ($language)', (
      tester,
    ) async {
      await show(
        tester,
        const CalenderScreen(),
        language: language,
        wholeScreen: true,
      );

      for (final day in days) {
        expect(find.text(day), findsWidgets);
        final text = find.text(day).first;
        final paragraph = tester.renderObject<RenderParagraph>(text);
        expect(paragraph.didExceedMaxLines, isFalse, reason: day);
        // It has all the width it asks for, and is shrunk to fit its column.
        expect(
          paragraph.size.width,
          greaterThanOrEqualTo(
            paragraph.getMaxIntrinsicWidth(double.infinity) - 0.5,
          ),
          reason: day,
        );
        expect(
          find.ancestor(of: text, matching: find.byType(FittedBox)),
          findsOneWidget,
        );
      }
    });
  }
}
