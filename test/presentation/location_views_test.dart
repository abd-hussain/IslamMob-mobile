import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islam_app/l10n/gen/app_localizations.dart';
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
        SingleChildScrollView(
          child: SectionView(
            title: localizations.location_privecy_title,
            descriptions: [localizations.locationDataDisclosure],
          ),
        ),
      );

      _expectWhole(tester, localizations.locationDataDisclosure);
    });

    testWidgets('the first location step shows its text whole ($language)', (
      tester,
    ) async {
      await _show(tester, language, const LocationIdleView());

      _expectWhole(tester, localizations.mawaqeetalsalahdetails);
    });

    testWidgets('the refused location step shows its text whole ($language)', (
      tester,
    ) async {
      await _show(
        tester,
        language,
        LocationNothavePermissionView(openManualSelection: () {}),
      );

      _expectWhole(tester, localizations.whyyoushouldallowlocationdetails);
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
