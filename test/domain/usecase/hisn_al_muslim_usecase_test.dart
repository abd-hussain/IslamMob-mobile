import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:islam_app/domain/model/hisn_al_muslim.dart';
import 'package:islam_app/domain/usecase/hisn_al_muslim_usecase.dart';
import 'package:islam_app/my_app/locator.dart';
import 'package:preferences/preferences.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences/shared_preferences.dart';

const _favorites = DatabaseFieldInHisnAlMuslimConstant.favoriteList;

Future<void> _start([Map<String, Object> stored = const {}]) async {
  SharedPreferences.setMockInitialValues(stored);
  locator.registerSingleton<IslamPreferences>(
    await IslamPreferencesImpl.create(),
  );
}

/// What a phone holds after saving chapters in version 2.1.0.
Map<String, Object> _saved(List<int> ids) => {_favorites: jsonEncode(ids)};

Future<List<int>> _favoriteChapters() async {
  final chapters = await HisnAlMuslimUseCase.getHisnAlMuslimList();
  return [
    for (final chapter in chapters)
      if (chapter.isFavorite) chapter.id,
  ];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(locator.reset);

  test('every chapter has its own number, from 1 to 136', () async {
    await _start();
    final chapters = await HisnAlMuslimUseCase.getHisnAlMuslimList();

    expect(chapters.map((chapter) => chapter.id), [
      for (var id = 1; id <= 136; id++) id,
    ]);
    expect(chapters[64].title.en, isNot('For rain'));
    expect(chapters[65].title.en, 'For rain');
  });

  test('a chapter saved as 65 before the update keeps both', () async {
    await _start(_saved([3, 65]));

    expect(await _favoriteChapters(), [3, 65, 66]);
    expect(await _favoriteChapters(), [3, 65, 66]);
  });

  test('a removed rain chapter does not come back', () async {
    await _start(_saved([65]));

    HisnAlMuslimUseCase.addRemoveNewItemToFavoriteList(66);

    expect(await _favoriteChapters(), [65]);
  });

  test('saving 65 after the update saves only thunder', () async {
    await _start();
    expect(await _favoriteChapters(), isEmpty);

    HisnAlMuslimUseCase.addRemoveNewItemToFavoriteList(65);

    expect(await _favoriteChapters(), [65]);
  });

  test('saving before the list was ever read also saves one chapter', () async {
    await _start();

    HisnAlMuslimUseCase.addRemoveNewItemToFavoriteList(65);

    expect(await _favoriteChapters(), [65]);
  });

  test('saving rain saves only rain', () async {
    await _start();

    HisnAlMuslimUseCase.addRemoveNewItemToFavoriteList(66);

    expect(await _favoriteChapters(), [66]);
  });

  group('approved corrections', () {
    late Map<int, HisnAlMuslimModel> chapters;

    setUp(() async {
      await _start();
      chapters = {
        for (final chapter in await HisnAlMuslimUseCase.getHisnAlMuslimList())
          chapter.id: chapter,
      };
    });

    List<HisnAlMuslimCounterDetailsModel> pages(int id) =>
        (chapters[id]!.details as HisnAlMuslimModelStateCounter).list;

    String arabic(int id) =>
        pages(id).map((page) => page.description.ar).join('\n');

    String english(int id) => [
      for (final page in pages(id)) ...[
        page.description.en,
        ...page.references.map((reference) => reference.en),
      ],
    ].join('\n');

    test('Arabic wording and vowel marks', () {
      expect(arabic(13), contains('وَعَلَى اللهِ رَبِّنَا تَوَكَّلْنَا'));
      expect(arabic(17), contains('وأن محمدًا عبده'));
      expect(arabic(17), contains('وبمحمدٍ رسولًا'));
      expect(arabic(17), contains('وابعثه مقاماً'));
      expect(arabic(24), contains('عِبَادِ اللهِ'));
      expect('بَارَكْتَ'.allMatches(arabic(25)), hasLength(2));
      for (final id in [29, 30]) {
        expect(arabic(id), contains('وَمَلَائِكَتَكَ'), reason: 'chapter $id');
      }
      for (final id in [27, 29, 30, 31]) {
        expect(arabic(id), contains('بِمَا شَاءَ '), reason: 'chapter $id');
      }
    });

    test('English sources', () {
      for (final id in [29, 30]) {
        expect(english(id), contains('Muslim 2692'), reason: 'chapter $id');
        expect(english(id), contains('the Prophet ﷺ'), reason: 'chapter $id');
        expect(english(id), isNot(contains('j§')), reason: 'chapter $id');
      }
    });

    test('the last page says what the texts are', () {
      final sources =
          (chapters[136]!.details as HisnAlMuslimModelStateText).referance;

      expect(
        sources.first.ar,
        'النصوص من كتاب حصن المسلم لسعيد بن علي بن وهف القحطاني، '
        'وما أضافه إسلام موب مكتوب عليه «ملاحظة من إسلام موب»',
      );
    });

    test('no broken characters are left', () {
      for (final id in [29, 30]) {
        expect(arabic(id), contains('أُشْـهِدُك'), reason: 'chapter $id');
        // A fatha and a damma can't sit on the same letter.
        expect(arabic(id), isNot(contains('\u064E\u064F')));
        expect(english(id), isNot(contains('«fe')), reason: 'chapter $id');
      }
      for (final id in [31, 132]) {
        final references = pages(id)
            .expand((page) => page.references)
            .map((reference) => reference.ar)
            .join('\n');

        expect(references, isNot(contains('ï¿½')), reason: 'chapter $id');
      }
    });

    test('chapter 133 shows the English meaning under the text', () {
      for (final number in [6, 9, 10, 11, 12]) {
        final page = pages(133)[number - 1];

        expect(page.description.en.split('\n\n'), hasLength(2));
        expect(page.references, hasLength(1), reason: 'entry $number');
        expect(page.references.single.ar, isNotEmpty, reason: 'entry $number');
      }
    });
  });
}
