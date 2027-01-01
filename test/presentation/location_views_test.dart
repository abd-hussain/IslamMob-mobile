import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islam_app/l10n/gen/app_localizations.dart';
// The privacy page's layout.
import 'package:islam_app/presentation/about_us/widgets/section_view.dart';
import 'package:islam_app/presentation/home_tab/widgets/location_permission_view.dart';
import 'package:islam_app/presentation/inboarding/widgets/sub_widgets/location_idle_view.dart';
import 'package:islam_app/presentation/inboarding/widgets/sub_widgets/location_nothave_permission_view.dart';

/// Shows [child] on a small phone with large system text.
Future<void> _show(WidgetTester tester, String language, Widget child) async {
  tester.view.physicalSize = const Size(375, 667);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MaterialApp(
      locale: Locale(language),
      localizationsDelegates: IslamMobLocalizations.localizationsDelegates,
      supportedLocales: IslamMobLocalizations.supportedLocales,
      builder: (context, app) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: const TextScaler.linear(1.5)),
        child: app!,
      ),
      home: Scaffold(body: child),
    ),
  );
  await tester.pump();
}

/// A setup step inside the scrolling page that setup puts it in.
Widget _asInSetup(Widget step) => CustomScrollView(
  slivers: [SliverFillRemaining(hasScrollBody: false, child: step)],
);

void _expectWhole(WidgetTester tester, String text) {
  final paragraph = tester.renderObject<RenderParagraph>(find.text(text));
  expect(paragraph.didExceedMaxLines, isFalse, reason: text);
}

void main() {
  for (final language in ['ar', 'en']) {
    final localizations = lookupIslamMobLocalizations(Locale(language));

    testWidgets('the privacy screen does not cut the location text '
        '($language)', (tester) async {
      await _show(
        tester,
        language,
        LegalPage(
          title: localizations.privacypolicy,
          sections: [
            LegalSection(localizations.location_privecy_title, [
              localizations.locationDataDisclosure,
            ]),
          ],
        ),
      );

      _expectWhole(tester, localizations.locationDataDisclosure);
    });

    testWidgets('the first location step shows its text whole ($language)', (
      tester,
    ) async {
      await _show(tester, language, _asInSetup(const LocationIdleView()));

      _expectWhole(tester, localizations.mawaqeetalsalahdetails);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the refused location step shows its text whole ($language)', (
      tester,
    ) async {
      await _show(
        tester,
        language,
        _asInSetup(LocationNothavePermissionView(openManualSelection: () {})),
      );

      _expectWhole(tester, localizations.whyyoushouldallowlocationdetails);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the Home location card shows its text whole ($language)', (
      tester,
    ) async {
      await _show(
        tester,
        language,
        const SingleChildScrollView(child: LocationPermissionView()),
      );

      _expectWhole(tester, localizations.allowLocationDetails);
    });
  }
}
