import 'package:flutter_test/flutter_test.dart';
import 'package:islam_app/domain/model/hisn_al_muslim.dart';
import 'package:islam_app/domain/usecase/hisn_al_muslim_share_text.dart';
import 'package:islam_app/domain/usecase/hisn_al_muslim_usecase.dart';
import 'package:islam_app/my_app/locator.dart';
import 'package:preferences/preferences.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences/shared_preferences.dart';

/// Sharing sends exactly what is on screen, with its count and source.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  MultiLanguageString words(String name) =>
      MultiLanguageString(ar: 'ar $name', en: 'en $name');

  HisnAlMuslimCounterDetailsModel counted(String name, int count) =>
      HisnAlMuslimCounterDetailsModel(
        descriptionTitle: words('title $name'),
        description: words(name),
        references: [words('source $name')],
        readCount: count,
      );

  test('a counted chapter shares only the supplication on screen', () {
    final item = HisnAlMuslimModel(
      id: 1,
      title: words('chapter'),
      details: HisnAlMuslimModelState.counter([
        counted('first', 1),
        counted('second', 3),
        counted('third', 7),
      ]),
    );

    expect(
      HisnAlMuslimShareText.build(
        item,
        isArabic: false,
        page: 1,
        repetitionLabel: 'Repetition',
      ),
      'en title second\n\nen second\n\nRepetition : (3)\n\nen source second',
    );
  });

  test('a text chapter shares its text and sources', () {
    final item = HisnAlMuslimModel(
      id: 2,
      title: words('chapter'),
      details: HisnAlMuslimModelState.text(
        list: [words('one'), words('two')],
        referance: [words('source')],
      ),
    );

    expect(
      HisnAlMuslimShareText.build(
        item,
        isArabic: true,
        page: 0,
        repetitionLabel: 'التكرار',
      ),
      'ar one\n\nar two\n\nar source',
    );
  });

  test('every page of every chapter in the app has words to share', () async {
    SharedPreferences.setMockInitialValues({});
    locator.registerSingleton<IslamPreferences>(
      await IslamPreferencesImpl.create(),
    );
    addTearDown(locator.reset);
    final chapters = await HisnAlMuslimUseCase.getHisnAlMuslimList();
    expect(chapters, isNotEmpty);

    for (final chapter in chapters) {
      final pages = switch (chapter.details) {
        HisnAlMuslimModelStateText() => 1,
        HisnAlMuslimModelStateCounter(:final list) => list.length,
      };
      for (var page = 0; page < pages; page++) {
        final shared = HisnAlMuslimShareText.build(
          chapter,
          isArabic: true,
          page: page,
          repetitionLabel: 'التكرار',
        );
        expect(shared.trim(), isNotEmpty, reason: 'chapter ${chapter.id}');
      }
    }
  });
}
