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

/// The file does not always store two marks on one letter in the same order,
/// and the stretching line changes no word: compare without both.
String plain(String text) => text
    .replaceAll('\u0640', '')
    .replaceAllMapped(
      RegExp('[\u064B-\u0652]{2,}'),
      (marks) => (marks[0]!.split('')..sort()).join(),
    );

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
      expect(plain(arabic(17)), contains(plain('وَأَنَّ مُحَمَّدًا عبده')));
      expect(plain(arabic(17)), contains(plain('وَبِمُحَمَّدٍ رَسُولًا')));
      expect(plain(arabic(17)), contains(plain('وَابْعَثْهُ مقاماً')));
      expect(arabic(24), contains('عِبَادِ اللهِ'));
      expect('بَارَكْتَ'.allMatches(arabic(25)), hasLength(2));
      for (final id in [29, 30]) {
        expect(arabic(id), contains('وَمَلَائِكَتَكَ'), reason: 'chapter $id');
      }
      for (final id in [27, 29, 30, 31]) {
        expect(arabic(id), contains('بِمَا شَاءَ '), reason: 'chapter $id');
      }
    });

    String page(int chapter, int number) =>
        plain(pages(chapter)[number - 1].description.ar);

    test('words corrected in the morning, evening and sleep chapters', () {
      expect(page(3, 1), endsWith(plain('النُّشُورُ')));
      expect(page(29, 5), endsWith(plain('النُّشُورُ')));
      expect(page(29, 7), contains(plain('وَأَنَّ مُحَمَّدًا عَبْدُكَ')));
      expect(page(30, 8), contains(plain('وَأَنَّ مُحَمَّدًا عَبْدُكَ')));
      for (final entry in [(29, 9), (30, 7)]) {
        expect(
          page(entry.$1, entry.$2),
          contains(plain('لَا إِلَهَ إِلَّا أَنْتَ')),
          reason: 'chapter ${entry.$1}',
        );
        expect(page(entry.$1, entry.$2), isNot(contains(plain('إلاّ اللّه'))));
      }
      for (final chapter in [29, 30]) {
        expect(page(chapter, 15), contains(plain('بِرَحْمَتِكَ')));
        expect(page(chapter, 15), isNot(contains(plain('بِرَحْمَتِكِ'))));
      }
      expect(
        page(31, 14),
        contains(plain('السَّبْعِ وَرَبَّ الأَرْضِ، وَرَبَّ العَرْشِ')),
      );
    });

    test('no vowel mark is doubled or left on an alif', () {
      const fathaTwice = '\u064E\u0640\u064E';
      const kasraOnAlif = '\u0627\u0650';

      for (final id in [29, 30]) {
        expect(arabic(id), isNot(contains(fathaTwice)), reason: 'chapter $id');
        expect(arabic(id), isNot(contains(kasraOnAlif)), reason: 'chapter $id');
      }
    });

    test('bowing shows the pronunciation of its own dua', () {
      final bowing = pages(19)[1];
      final prostrating = pages(21)[1];

      expect(plain(bowing.description.ar), contains(plain('سُبْـحانَكَ')));
      // The two duas are the same words; their rows differ in a comma.
      String words(String text) => text.replaceAll(RegExp('[,.]'), '');
      expect(
        words(bowing.references.first.en),
        words(prostrating.references.first.en),
      );
    });

    test('the last page in English says what the texts are', () {
      final sources =
          (chapters[136]!.details as HisnAlMuslimModelStateText).referance;

      expect(
        sources.first.en,
        'The texts are from the book Hisn al-Muslim by Sa`id bin `Ali bin '
        'Wahf al-Qahtani. Anything IslamMob has added is marked '
        "'Note from IslamMob'.",
      );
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
        expect(
          plain(arabic(id)),
          contains(plain('أُشْهِدُكَ')),
          reason: 'chapter $id',
        );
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

    test('the evening pages keep evening wording', () {
      expect(page(30, 5), contains(plain('بك أمسينا وبك أصبحنا')));
      expect(page(30, 16), startsWith(plain('أَمْسَيْنَا وَأَمْسَى')));
      expect(page(30, 17), startsWith(plain('أَمْسَينا')));
    });

    test('chapters 4 and 8 make no false claim about their sources', () {
      expect(english(4), isNot(contains('Bukhari')));
      expect(english(4), contains('Abu Dawud, At-Tirmidhi and Ibn Majah.'));

      final sources = (chapters[8]!.details as HisnAlMuslimModelStateText)
          .referance
          .map((reference) => reference.ar)
          .join('\n');
      expect(
        plain(sources),
        contains(plain('وَزِيَادَةُ بِسْمِ اللهِ فِي أَوَّلِهِ أَخْرَجَهَا')),
      );
      expect(sources, isNot(contains('متفق عليه')));
    });

    test('the missing letter is back in the dua for the mosque', () {
      expect(arabic(14), contains('بَصَرِ'));
    });

    test('Abu Dawud is named in the source of chapters 29 and 30', () {
      for (final id in [29, 30]) {
        final sources = pages(id)[9].references.map((reference) => reference.ar);

        expect(
          sources.join(),
          contains('أخرجه أبو داود (5081) موقوفًا'),
          reason: '$id',
        );
      }
    });

    test('the dua after the tashahhud is no longer shown twice', () {
      final texts = pages(26).map((page) => page.description.ar).toList();

      expect(texts, hasLength(11));
      expect(texts.toSet(), hasLength(11));
    });

    test('the English greeting reply adds no words to the Arabic', () {
      final entry =
          (chapters[112]!.details as HisnAlMuslimModelStateText).list.single;

      expect(
        entry.en,
        'When the People of the Book greet you, say: '
        'Wa `alaykum (and upon you).',
      );
      expect(entry.en, isNot(contains('As-Sal')));
    });

    test('chapter 133 shows the English meaning under the text', () {
      for (final number in [6, 9, 10, 11, 12]) {
        final page = pages(133)[number - 1];

        expect(page.description.en.split('\n\n'), hasLength(2));
        // The source is still the first line; any other is our note.
        expect(page.references.first.ar, isNotEmpty, reason: 'entry $number');
        for (final note in page.references.skip(1)) {
          expect(note.ar, startsWith('ملاحظة من إسلام موب:'));
        }
      }
    });
  });
}
