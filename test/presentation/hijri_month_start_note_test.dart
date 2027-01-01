import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hijri/hijri_calendar.dart';
import 'package:islam_app/domain/usecase/hijri_usecase.dart';
import 'package:islam_app/domain/usecase/timing_usecase.dart';
import 'package:islam_app/l10n/gen/app_localizations.dart';
import 'package:islam_app/my_app/locator.dart';
import 'package:islam_app/presentation/pray_timing_tab/widgets/pray_timing_hijri_notes.dart';
import 'package:islam_app/presentation/pray_timing_tab/widgets/salah_timing_view/salah_timing_view.dart';
import 'package:islam_app/shared_widgets/hijri_calendar_label.dart';
import 'package:preferences/preferences.dart';

import '../helpers/memory_preferences.dart';

const _nightNote =
    'الأصل أن الليلة تتبع اليوم الذي بعدها وتبدأ من غروب الشمس، أما التاريخ هنا فيتغيّر الساعة 12 ليلًا';
const _monthNote =
    'بداية الشهر هنا محسوبة، والمعتمد ما تعلنه الجهة الرسمية في بلدك';

Widget _app(Widget child, {String language = 'ar'}) => MaterialApp(
  locale: Locale(language),
  localizationsDelegates: IslamMobLocalizations.localizationsDelegates,
  supportedLocales: IslamMobLocalizations.supportedLocales,
  home: Scaffold(body: SingleChildScrollView(child: child)),
);

void main() {
  setUp(() => locator.registerSingleton<IslamPreferences>(MemoryPreferences()));
  tearDown(() => locator.reset());

  testWidgets('a single day has the note from the 29th of the month before '
      'until the month ends', (tester) async {
    var withNote = 0;
    // Every day of a year, which holds all three months.
    for (
      var day = DateTime(2027);
      day.year == 2027;
      day = DateTime(day.year, day.month, day.day + 1)
    ) {
      final hijri = HijriUsecase.getHijriDateForThisDate(day);
      final expected =
          const [9, 10, 12].contains(hijri.hMonth) ||
          (hijri.hDay >= 29 && const [8, 11].contains(hijri.hMonth));

      await tester.pumpWidget(_app(HijriMonthStartNote.forDays([hijri])));

      expect(
        find.text(_monthNote),
        expected ? findsOneWidget : findsNothing,
        reason: '${hijri.hDay}/${hijri.hMonth}',
      );
      if (expected) withNote++;
    }
    expect(withNote, greaterThan(85));
  });

  Future<void> showPrayerDays(WidgetTester tester, DateTime today) async {
    locator.registerSingleton<TimingUseCase>(TimingUseCase(now: () => today));
    // A small phone.
    tester.view.physicalSize = const Size(375, 667);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app(const SalahTimingWithHijriNotes()));
    await tester.pumpAndSettle();
  }

  testWidgets('Prayer times shows the night note above the days, without '
      'scrolling', (tester) async {
    await showPrayerDays(tester, DateTime(2026, 12, 29, 10));

    final note = tester.getRect(find.text(_nightNote));
    final days = tester.getRect(find.byType(SalahTimingView));
    expect(note.bottom, lessThanOrEqualTo(days.top));
    expect(note.bottom, lessThan(667));
    expect(
      tester
          .renderObject<RenderParagraph>(find.text(_nightNote))
          .didExceedMaxLines,
      isFalse,
    );
    expect(find.text(_monthNote), findsNothing);
  });

  // The days have a fixed height, and the calendar's name and the longer month
  // names take more lines in a narrow column.
  for (final language in ['ar', 'en']) {
    testWidgets('the prayer days fit their card in every Hijri month '
        '($language)', (tester) async {
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      var today = DateTime(2027);
      locator.registerSingleton<TimingUseCase>(TimingUseCase(now: () => today));

      for (final size in const [Size(320, 568), Size(390, 844)]) {
        tester.view.physicalSize = size;
        // The 26th of each month of 1448, which has two figures.
        for (var month = 1; month <= 12; month++) {
          today = HijriCalendar().hijriToGregorian(1448, month, 26);
          await tester.pumpWidget(
            _app(
              SalahTimingView(key: ValueKey('$size $month')),
              language: language,
            ),
          );
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull, reason: '$size month $month');
        }
      }
    });
  }

  testWidgets('Prayer times adds the month note when the day on screen is in '
      'a calculated month', (tester) async {
    // 27 Sha'ban 1448: Ramadan is a few days ahead.
    await showPrayerDays(tester, DateTime(2027, 2, 5, 10));
    expect(find.text(_monthNote), findsNothing);

    // In Arabic a swipe to the right brings the next day.
    final swiper = find.byType(SalahTimingView);
    for (var day = 0; day < 3; day++) {
      await tester.drag(swiper, const Offset(300, 0));
      await tester.pumpAndSettle();
    }
    expect(find.text('1 رمضان 1448'), findsOneWidget);
    expect(find.text(_monthNote), findsOneWidget);
  });
}
