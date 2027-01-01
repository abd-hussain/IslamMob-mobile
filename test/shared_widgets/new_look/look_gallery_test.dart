import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islam_app/l10n/gen/app_localizations.dart';
import 'package:islam_app/my_app/islam_mob_app/routes.dart';
import 'package:islam_app/shared_widgets/new_look/look_gallery.dart';
import 'package:islam_app/shared_widgets/new_look/new_look.dart';

import 'look_test_app.dart';

void main() {
  testWidgets('the app in the stores has no way to the page', (tester) async {
    for (final String? flavor in [null, 'prod']) {
      await tester.pumpWidget(
        lookTestPage(LookGalleryEntry(debug: false, flavor: flavor)),
      );
      expect(find.byType(LookButton), findsNothing);
      expect(hasLookGallery(debug: false, flavor: flavor), isFalse);
    }

    // The development app, also when built for release.
    await tester.pumpWidget(
      lookTestPage(const LookGalleryEntry(debug: false, flavor: 'dev')),
    );
    expect(find.byType(LookButton), findsOneWidget);
  });

  testWidgets('a tap on the button opens the page in a debug build', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: IslamMobLocalizations.localizationsDelegates,
        supportedLocales: IslamMobLocalizations.supportedLocales,
        // As the app does it: a name looked up in the app's own routes.
        onGenerateRoute: (settings) => MaterialPageRoute<void>(
          builder: (_) => routes[settings.name]!,
        ),
        initialRoute: 'start',
        onGenerateInitialRoutes: (_) => [
          MaterialPageRoute<void>(
            builder: (_) => const Scaffold(body: LookGalleryEntry()),
          ),
        ],
      ),
    );

    await tester.tap(find.byType(LookButton));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.byType(LookGalleryPage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the page switches to Arabic, dark and large text, and its '
      'windows follow', (tester) async {
    await tester.pumpWidget(lookTestApp(const LookGalleryPage()));
    await tester.pump();
    expect(
      Theme.of(tester.element(find.text('Dark'))).brightness,
      Brightness.light,
    );

    for (final String name in ['Arabic', 'Dark', 'Large text']) {
      await tester.tap(find.text(name));
      await tester.pump(const Duration(seconds: 1));
    }

    final BuildContext row = tester.element(find.text('Large text'));
    expect(Directionality.of(row), TextDirection.rtl);
    expect(Theme.of(row).brightness, Brightness.dark);
    expect(textSizeAt(tester, find.text('Large text')), 13);

    Future<void> scrollTo(Finder finder) => tester.scrollUntilVisible(
      finder,
      200,
      scrollable: find.byType(Scrollable).first,
    );

    await scrollTo(find.text('القرآن الكريم').first);
    final Finder reading = find.descendant(
      of: find.byType(ListView),
      matching: find.text('القرآن الكريم'),
    );
    await scrollTo(reading);
    expect(textSizeAt(tester, reading), 20);

    await scrollTo(find.text('Dialog'));
    await tester.tap(find.text('Dialog'));
    await tester.pump(const Duration(seconds: 1));

    final Finder yes = find.text('بالتأكيد').last;
    expect(Directionality.of(tester.element(yes)), TextDirection.rtl);
    expect(Theme.of(tester.element(yes)).brightness, Brightness.dark);
    expect(textSizeAt(tester, yes), 13);
  });

  testWidgets('the whole page scrolls on a small phone with huge text', (
    tester,
  ) async {
    useSmallPhoneWithHugeText(tester);
    await tester.pumpWidget(
      lookTestApp(const LookGalleryPage(), language: 'ar'),
    );
    await tester.pump();

    // To the last state. The spinner among them means it never settles.
    for (int i = 0; i < 300 && find.text('حدث خطأ ما').evaluate().isEmpty; i++) {
      await tester.drag(find.byType(ListView), const Offset(0, -200));
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull);
    }
    expect(find.text('حدث خطأ ما'), findsOneWidget);
  });
}
