import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islam_app/domain/constants/argument_constant.dart';
import 'package:islam_app/domain/model/hajj_omrah_data.dart';
import 'package:islam_app/domain/usecase/hajj_omrah_usecase.dart';
import 'package:islam_app/l10n/gen/app_localizations.dart';
import 'package:islam_app/my_app/islam_mob_app/routes.dart';
import 'package:islam_app/my_app/locator.dart';
import 'package:islam_app/presentation/hajj_omrah/hajj_omrah_details_screen.dart';
import 'package:islam_app/presentation/hajj_omrah/hajj_omrah_screen.dart';
import 'package:islam_app/presentation/hajj_omrah/hajj_omrah_steps.dart';
import 'package:islam_app/presentation/hajj_omrah/widgets/hajj_omrah_tile_view.dart';
import 'package:preferences/preferences.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences/shared_preferences.dart';

const _nextAr = 'التالي';
const _previousAr = 'السابق';
const _backToAr = 'العودة إلى';

void _smallPhone(WidgetTester tester) {
  tester.view.physicalSize = const Size(640, 1136);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
}

/// Opens the Hajj or Umrah list the way Home does.
Future<void> _openGuide(
  WidgetTester tester,
  String type, {
  String language = 'ar',
}) async {
  SharedPreferences.setMockInitialValues({
    DatabaseFieldConstant.userLanguageCode: language,
  });
  locator.registerSingleton<IslamPreferences>(
    await IslamPreferencesImpl.create(),
  );
  addTearDown(locator.reset);
  await tester.runAsync(HajjOmrahUsecase.getOmrahList);
  await tester.runAsync(HajjOmrahUsecase.getHajjList);

  await tester.pumpWidget(
    MaterialApp(
      locale: Locale(language),
      localizationsDelegates: IslamMobLocalizations.localizationsDelegates,
      supportedLocales: IslamMobLocalizations.supportedLocales,
      onGenerateRoute: (settings) {
        final isDetails =
            settings.name == RoutesConstants.hajjOmrahDetailsScreen;
        return MaterialPageRoute<void>(
          settings: isDetails
              ? settings
              : RouteSettings(
                  arguments: <String, dynamic>{
                    ArgumentConstant.hajjOmrahType: type,
                  },
                ),
          builder: (_) => isDetails
              ? const HajjOmrahDetailsScreen()
              : const HajjOmrahScreen(),
        );
      },
    ),
  );
  // The embedded video has no player in tests.
  expect('${tester.takeException()}', anyOf(contains('WebView'), 'null'));
  // The list arrives once the guide file is read.
  await tester.runAsync(() => Future<void>.delayed(Duration.zero));
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
  expect(find.byType(HajjOmrahTileView, skipOffstage: false), findsWidgets);
}

List<HajjOmrahData> _tiles(WidgetTester tester) => tester
    .widgetList<HajjOmrahTileView>(
      find.byType(HajjOmrahTileView, skipOffstage: false),
    )
    .map((tile) => tile.data)
    .toList();

/// The video above the list never stops animating without a player, so
/// `pumpAndSettle` cannot be used.
Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
  await tester.pump(const Duration(seconds: 1));
}

Future<void> _openTile(WidgetTester tester, int id) async {
  final tile = find.byWidgetPredicate(
    (widget) => widget is HajjOmrahTileView && widget.data.id == id,
    skipOffstage: false,
  );
  await tester.ensureVisible(tile);
  await tester.pump();
  await _tap(tester, tile);
}

String _pageTitle(WidgetTester tester) => tester
    .widget<Text>(
      find.descendant(of: find.byType(AppBar), matching: find.byType(Text)),
    )
    .data!;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('the English topic names are spelled out', (tester) async {
    final titles = (await tester.runAsync(
      () async => [
        ...await HajjOmrahUsecase.getOmrahList(),
        ...await HajjOmrahUsecase.getHajjList(),
      ],
    ))!.map((data) => data.title.en).toList();

    expect(titles, contains('Entering the Grand Mosque'));
    // Once under Umrah and once under Hajj.
    expect(titles.where((title) => title == 'Nusuk Application'), hasLength(2));
  });

  testWidgets('Umrah is listed in order and each step leads to the next', (
    tester,
  ) async {
    _smallPhone(tester);
    await _openGuide(tester, 'omrah');

    expect(_tiles(tester).map((data) => data.title.ar), [
      'المواقيت',
      'الإحرام',
      'الطواف',
      'السعي',
      'الحلق أو التقصير',
      'تطبيق نسك',
    ]);

    await _openTile(tester, omrahStepIds.first);
    expect(_pageTitle(tester), 'المواقيت');
    expect(find.text('العمرة، 1 من 5'), findsOneWidget);
    expect(find.text(_previousAr), findsNothing);

    for (final (index, title) in const [
      'الإحرام',
      'الطواف',
      'السعي',
      'الحلق أو التقصير',
    ].indexed) {
      await _tap(tester, find.text(_nextAr));
      expect(_pageTitle(tester), title);
      expect(find.text('العمرة، ${index + 2} من 5'), findsOneWidget);
    }
    expect(find.text(_nextAr), findsNothing);

    await _tap(tester, find.text(_previousAr));
    expect(_pageTitle(tester), 'السعي');
    await _tap(tester, find.text(_nextAr));

    await _tap(tester, find.text(_backToAr));
    expect(find.byType(HajjOmrahDetailsScreen), findsNothing);
    expect(find.byType(HajjOmrahScreen), findsOneWidget);
  });

  testWidgets('Back from a later step returns to the list', (tester) async {
    _smallPhone(tester);
    await _openGuide(tester, 'omrah');
    await _openTile(tester, 1);
    await _tap(tester, find.text(_nextAr));

    await _tap(tester, find.byType(BackButton));

    expect(find.byType(HajjOmrahDetailsScreen), findsNothing);
    expect(find.byType(HajjOmrahScreen), findsOneWidget);
  });

  testWidgets('Hajj leads only through the days every type shares', (
    tester,
  ) async {
    _smallPhone(tester);
    await _openGuide(tester, 'hajj');

    await _openTile(tester, hajjDayIds.first);
    expect(_pageTitle(tester), 'منى');
    expect(find.text(_previousAr), findsNothing);
    expect(find.textContaining(' من 5'), findsNothing);

    for (final title in const [
      'عرفة',
      'مزدلفة',
      'يوم النحر',
      'أيام التشريق',
    ]) {
      await _tap(tester, find.text(_nextAr));
      expect(_pageTitle(tester), title);
    }
    expect(find.text(_nextAr), findsNothing);
    expect(find.text(_backToAr), findsNothing);
    expect(find.text(_previousAr), findsOneWidget);
  });

  testWidgets('a page whose place depends on the Hajj type leads nowhere', (
    tester,
  ) async {
    _smallPhone(tester);
    await _openGuide(tester, 'hajj');

    // Ihram for Hajj.
    await _openTile(tester, 2);

    expect(find.text(_nextAr), findsNothing);
    expect(find.text(_previousAr), findsNothing);
  });

  testWidgets('the steps read left to right in English', (tester) async {
    _smallPhone(tester);
    await _openGuide(tester, 'omrah', language: 'en');
    await _openTile(tester, 1);

    expect(find.text('Umrah, 2 of 5'), findsOneWidget);
    expect(find.text('Tawaf'), findsOneWidget);
    expect(
      tester.getCenter(find.text('Previous')).dx,
      lessThan(tester.getCenter(find.text('Next')).dx),
    );
  });

  for (final language in const ['ar', 'en']) {
    testWidgets('a long topic name is whole on its tile ($language)', (
      tester,
    ) async {
      _smallPhone(tester);
      await _openGuide(tester, 'omrah', language: language);
      final miqats = find.byWidgetPredicate(
        (widget) => widget is HajjOmrahTileView && widget.data.id == 5,
      );
      await tester.ensureVisible(miqats);
      await tester.pump();

      final paragraphs = tester.renderObjectList<RenderParagraph>(
        find.descendant(of: miqats, matching: find.byType(RichText)),
      );

      expect(paragraphs.single.didExceedMaxLines, isFalse);
    });
  }
}
