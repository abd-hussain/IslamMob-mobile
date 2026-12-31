import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:islam_app/domain/model/hisn_al_muslim.dart';
import 'package:islam_app/domain/usecase/hisn_al_muslim_usecase.dart';
import 'package:islam_app/my_app/locator.dart';
import 'package:preferences/preferences.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences/shared_preferences.dart';

/// The Islamic Reviewer's list of checks for the corrections of 30 December,
/// so that a later edit of the file can't bring an old mistake back.

/// The file does not always store two marks on one letter in the same order,
/// and the stretching line changes no word: compare without both.
String _plain(String text) => text
    .replaceAll('\u0640', '')
    .replaceAllMapped(
      RegExp('[\u064B-\u0652]{2,}'),
      (marks) => (marks[0]!.split('')..sort()).join(),
    );

const _note = 'ملاحظة من إسلام موب:';

void main() {
  final String file = File('assets/json/hisn_al_muslim.json').readAsStringSync();

  /// The ayat as the reviewer listed them from Tanzil.
  final quran =
      (jsonDecode(
                File(
                  'test/fixtures/hisn_al_muslim_quran.json',
                ).readAsStringSync(),
              )
              as Map<String, dynamic>)
          .cast<String, String>();

  late Map<int, HisnAlMuslimModel> chapters;
  late List<int> ids;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    locator.registerSingleton<IslamPreferences>(
      await IslamPreferencesImpl.create(),
    );
    final list = await HisnAlMuslimUseCase.getHisnAlMuslimList();
    ids = [for (final chapter in list) chapter.id];
    chapters = {for (final chapter in list) chapter.id: chapter};
  });

  tearDownAll(() => locator.reset());

  List<HisnAlMuslimCounterDetailsModel> pages(int id) =>
      (chapters[id]!.details as HisnAlMuslimModelStateCounter).list;

  /// Entries are numbered from 1, as in the reviewer's list.
  HisnAlMuslimCounterDetailsModel page(int chapter, int entry) =>
      pages(chapter)[entry - 1];

  test('there are 136 chapters, each number once', () {
    expect(ids, hasLength(136));
    expect(ids.toSet(), {for (var id = 1; id <= 136; id++) id});
  });

  test('chapters 3 and 26 have the right number of entries', () {
    expect(pages(3), hasLength(4));
    expect(pages(26), hasLength(11));
    expect(
      'بِعِلْمِكَ الغَيْبَ'.allMatches(
        pages(26).map((page) => page.description.ar).join('\n'),
      ),
      hasLength(1),
    );
  });

  test('no broken text or known wrong form is left', () {
    const wrongForms = [
      'j§',
      '«fe',
      'Marfu1',
      'ï¿½',
      'سلمم',
      'عيه وسلم',
      'وأبو موقوف',
      'BAri',
      'Hadithno',
      'waḥdinī',
      'وَأَنَّ ُ مُحَمّداً',
      'أَصْبَـَحَ',
      'النِّشور',
      'النَشُور',
      'بِرَحْمَتِكِ',
      'لا إلهَ إلاّ اللّه أَنْتَ',
      'أَعوذُبِكَ',
      'فيهاِ',
      'الشَّيطَانِ',
      'الشَّيطَانَ',
    ];
    final text = _plain(file);

    for (final wrong in wrongForms) {
      expect(text, isNot(contains(_plain(wrong))), reason: wrong);
    }
  });

  test('every Quran text is the Tanzil text', () {
    final basmala = quran['basmala']!;
    final three = [quran['ikhlas']!, quran['falaq']!, quran['nas']!];

    for (final (chapter, entry) in [(27, 5), (29, 3), (30, 3)]) {
      final shown = page(chapter, entry);
      expect(shown.descriptionTitle.ar, basmala, reason: '$chapter/$entry');
      for (final surah in three) {
        expect(
          shown.description.ar,
          contains(surah),
          reason: '$chapter/$entry',
        );
      }
    }
    for (final (index, surah) in three.indexed) {
      expect(page(31, index + 1).description.ar, '$basmala\n$surah');
    }
    for (final (chapter, entry) in [(29, 2), (30, 2), (31, 5)]) {
      expect(page(chapter, entry).description.ar, quran['kursi']);
    }
    expect(page(27, 6).description.ar, '${quran['kursi']}\nعقب كل صلاة');
    expect(page(31, 6).description.ar, quran['baqarah285']);
    expect(page(3, 4).description.ar, quran['aliImran190']);
  });

  test('the evening chapter does not speak of the morning', () {
    final evening = _plain(
      pages(30).map((page) => page.description.ar).join('\n'),
    );

    for (final morning in [
      'أَصْبَحْنَا وَأَصْبَحَ',
      'أَصْبَحْتُ',
      'مَا أَصْبَحَ بِي',
    ]) {
      expect(evening, isNot(contains(_plain(morning))), reason: morning);
    }
  });

  test('evening entries 4, 8 and 9 say evening in all three languages', () {
    for (final (entry, arabic, english, pronunciation) in [
      (4, 'أَمْسَيْنَا وَأَمْسَى', 'We have entered the evening', 'Amsaynā'),
      (
        8,
        'اللَّهُمَّ إِنِّي أَمْسَيْتُ',
        'I have entered the evening',
        'innī amsaytu',
      ),
      (9, 'اللَّهُمَّ مَا أَمْسَى بِي', 'come this evening', 'mā amsā bī'),
    ]) {
      final shown = page(30, entry);

      expect(_plain(shown.description.ar), startsWith(_plain(arabic)));
      expect(shown.description.en, contains(english));
      expect(shown.references.first.en, contains(pronunciation));
    }
  });

  test('the Lord of the earth is named once in the sleep dua', () {
    expect(
      'وَرَبَّ الأَرْضِ'.allMatches(page(31, 14).description.ar),
      hasLength(1),
    );
  });

  test('no English title is empty', () {
    for (final chapter in chapters.values) {
      expect(chapter.title.en.trim(), isNotEmpty, reason: '${chapter.id}');
    }
  });

  test('forgiveness entries said once are counted once', () {
    for (final entry in [1, 2, 6]) {
      expect(page(132, entry).readCount, 1, reason: 'entry $entry');
    }
  });

  test('what waits for a scholar is unchanged', () {
    for (final (chapter, entry) in [(27, 6), (29, 2), (30, 2), (31, 5)]) {
      expect(page(chapter, entry).description.en, contains('His Throne'));
    }
    for (final chapter in [29, 30]) {
      for (final reference in page(chapter, 19).references) {
        expect(reference.ar, isNot(startsWith(_note)));
      }
    }
  });

  test('the prayer duas and the opening lines have no counter', () {
    final uncounted = {
      for (var chapter = 18; chapter <= 26; chapter++)
        for (var entry = 1; entry <= pages(chapter).length; entry++)
          (chapter, entry),
      (29, 1),
      (30, 1),
    };

    for (final chapter in chapters.values) {
      if (chapter.details case HisnAlMuslimModelStateCounter(:final list)) {
        for (var entry = 1; entry <= list.length; entry++) {
          expect(
            list[entry - 1].hasCounter,
            !uncounted.contains((chapter.id, entry)),
            reason: '${chapter.id}/$entry',
          );
        }
      }
    }
  });

  test('only the dhikr is counted, not the hadith around it', () {
    for (final (entry, count, dhikr) in [
      (1, 100, 'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ'),
      (
        2,
        10,
        'لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ، '
            'وَلَهُ الْحَمْدُ، وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ',
      ),
    ]) {
      final shown = page(133, entry);

      expect(shown.readCount, count);
      expect(_plain(shown.description.ar), _plain(dhikr));
      expect(shown.descriptionTitle.ar, isNotEmpty, reason: 'the hadith');
    }
  });

  test('our notes are marked as ours in both languages', () {
    for (final chapter in chapters.values) {
      final references = switch (chapter.details) {
        HisnAlMuslimModelStateText(:final referance) => referance,
        HisnAlMuslimModelStateCounter(:final list) => [
          for (final page in list) ...page.references,
        ],
      };
      for (final reference in references) {
        expect(
          reference.ar.startsWith(_note),
          reference.en.startsWith('Note from IslamMob:'),
          reason: '${chapter.id}: ${reference.ar}',
        );
      }
    }
  });

  test('the prayer chapters say the wordings are alternatives', () {
    for (final chapter in [18, 19, 21, 22, 23, 25, 26]) {
      for (final page in pages(chapter)) {
        expect(
          page.references.map((reference) => reference.ar),
          contains('$_note هذه صيغ واردة، ولا يلزم الجمع بينها'),
          reason: 'chapter $chapter',
        );
      }
    }
  });
}
