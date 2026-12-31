import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islam_app/domain/usecase/quran_pages_index_usecase.dart';
import 'package:islam_app/l10n/gen/app_localizations.dart';
import 'package:islam_app/my_app/locator.dart';
import 'package:islam_app/presentation/quran_pages_index/bloc/quran_pages_index_bloc.dart';
import 'package:islam_app/presentation/quran_pages_index/widgets/quran_sowar_view.dart';
import 'package:islam_app/presentation/quran_pages_index/widgets/sub_widgets/sworah_tile_view.dart';
import 'package:preferences/preferences.dart';

/// The index only reads the bookmarks: there are none.
class _EmptyPreferences extends Fake implements IslamPreferences {
  @override
  T getValue<T>({required String key, required T defaultValue}) => defaultValue;
}

const _makkahIcon = 'assets/images/sorah_type/macca.png';
const _madinahIcon = 'assets/images/sorah_type/madenah.png';

void main() {
  setUp(() {
    locator.registerSingleton<IslamPreferences>(_EmptyPreferences());
  });

  tearDown(locator.reset);

  Future<void> pumpIndex(WidgetTester tester, String languageCode) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: Locale(languageCode),
        localizationsDelegates: IslamMobLocalizations.localizationsDelegates,
        supportedLocales: IslamMobLocalizations.supportedLocales,
        home: Scaffold(
          body: BlocProvider(
            create: (context) =>
                QuranPagesIndexBloc()
                  ..add(QuranPagesIndexEvent.getSowarList(context)),
            child: QuranSowarView(
              currentSowrahName: '',
              onSowrahSelected: (_) {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> search(WidgetTester tester, String text) async {
    await tester.enterText(find.byType(TextField), text);
    await tester.pumpAndSettle();
  }

  Finder tileOf(String surahName) => find.byWidgetPredicate(
    (widget) => widget is SowrahTileView && widget.sowrahName == surahName,
  );

  void expectTile(
    String surahName, {
    required String number,
    required String icon,
  }) {
    expect(
      find.descendant(of: tileOf(surahName), matching: find.text(number)),
      findsOneWidget,
      reason: '$surahName must show the number $number',
    );
    expect(
      _imageOf(tileOf(surahName)),
      icon,
      reason: '$surahName has the wrong picture',
    );
  }

  testWidgets('Arabic: a search keeps the real surah number', (tester) async {
    await pumpIndex(tester, 'ar');

    await search(tester, 'الكهف');

    expect(find.byType(SowrahTileView), findsOneWidget);
    expectTile('الكهف', number: '18', icon: _makkahIcon);
  });

  testWidgets('English: a search keeps the real surah number', (tester) async {
    await pumpIndex(tester, 'en');

    await search(tester, 'al-kahf');

    expect(find.byType(SowrahTileView), findsOneWidget);
    expectTile('Al-Kahf', number: '18', icon: _makkahIcon);

    // Clearing the search brings the whole list back, numbered from 1.
    await search(tester, '');
    expectTile('Al-Fatiha', number: '1', icon: _makkahIcon);
  });

  testWidgets('Arabic: الحجر has the Makkah picture, الحج the Madinah one', (
    tester,
  ) async {
    await pumpIndex(tester, 'ar');

    await search(tester, 'الحج');

    expectTile('الحجر', number: '15', icon: _makkahIcon);
    expectTile('الحج', number: '22', icon: _madinahIcon);
  });

  testWidgets('English: Al-Hijr is Makkah, Al-Hajj is Madinah', (tester) async {
    await pumpIndex(tester, 'en');

    await search(tester, 'Al-Hijr');
    expectTile('Al-Hijr', number: '15', icon: _makkahIcon);

    await search(tester, 'Al-Hajj');
    expectTile('Al-Hajj', number: '22', icon: _madinahIcon);
  });

  testWidgets('English: the third surah is written Ali \'Imran', (tester) async {
    await pumpIndex(tester, 'en');

    await search(tester, 'imran');

    expectTile("Ali 'Imran", number: '3', icon: _madinahIcon);
  });

  // The real number and the picture are both found by the surah's name.
  for (final languageCode in ['ar', 'en']) {
    testWidgets('$languageCode: the 114 surah names are all different', (
      tester,
    ) async {
      await pumpIndex(tester, languageCode);

      final names = QuranPagesIndexUseCase.getAllSurahNames(
        context: tester.element(find.byType(QuranSowarView)),
      );

      expect(names, hasLength(114));
      expect(names.toSet(), hasLength(114));
    });
  }
}

/// The asset shown by the single picture inside [tile].
String _imageOf(Finder tile) {
  final image =
      find
              .descendant(of: tile, matching: find.byType(Image))
              .evaluate()
              .single
              .widget
          as Image;
  return (image.image as AssetImage).assetName;
}
