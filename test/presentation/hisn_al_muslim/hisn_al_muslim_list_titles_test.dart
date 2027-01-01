import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islam_app/domain/model/hisn_al_muslim.dart';
import 'package:islam_app/domain/usecase/hisn_al_muslim_usecase.dart';
import 'package:islam_app/my_app/locator.dart';
import 'package:islam_app/presentation/hisn_al_muslim/main_list/widgets/hisn_main_card_view.dart';
import 'package:preferences/preferences.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences/shared_preferences.dart';

/// The chapters among [chapters] whose title is not drawn whole.
List<int> _cut(
  WidgetTester tester,
  List<HisnAlMuslimModel> chapters,
  bool isArabic,
) {
  bool isCut(HisnAlMuslimModel chapter) {
    final title = isArabic ? chapter.title.ar : chapter.title.en;
    final text = tester.renderObject<RenderParagraph>(
      find.text('${chapter.id} - $title', findRichText: true),
    );
    // Stopped at a line limit, or squeezed into less height than it needs.
    return text.didExceedMaxLines ||
        text.size.height < text.getMaxIntrinsicHeight(text.size.width);
  }

  return [
    for (final chapter in chapters)
      if (isCut(chapter)) chapter.id,
  ];
}

// The test font is wider than the fonts of a phone, so a title that is whole
// here is whole there too.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late List<HisnAlMuslimModel> chapters;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    locator.registerSingleton<IslamPreferences>(
      await IslamPreferencesImpl.create(),
    );
    chapters = await HisnAlMuslimUseCase.getHisnAlMuslimList();
  });
  tearDown(locator.reset);

  /// The cards as the list screen lays them out on a phone 402 points wide.
  Future<void> show(
    WidgetTester tester,
    List<HisnAlMuslimModel> shown, {
    required bool isArabic,
    double textScale = 1,
  }) async {
    tester.view.physicalSize = const Size(402, 874);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
          child: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(8),
              child: Column(
                children: [
                  for (final chapter in shown)
                    HisnMainCardView(item: chapter, isRtlLanguage: isArabic),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('the long English titles of 55 and 75 are whole', (tester) async {
    final long = chapters
        .where((chapter) => chapter.id == 55 || chapter.id == 75)
        .toList();
    expect(long, hasLength(2));

    await show(tester, long, isArabic: false);

    expect(_cut(tester, long, false), isEmpty);
  });

  for (final isArabic in const [true, false]) {
    for (final textScale in const [1.0, 2.0]) {
      testWidgets('no title is cut (arabic: $isArabic, text x$textScale)', (
        tester,
      ) async {
        await show(
          tester,
          chapters,
          isArabic: isArabic,
          textScale: textScale,
        );

        expect(_cut(tester, chapters, isArabic), isEmpty);
      });
    }
  }
}
