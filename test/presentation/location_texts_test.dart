import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islam_app/l10n/gen/app_localizations.dart';
import 'package:islam_app/presentation/inboarding/widgets/sub_widgets/location_disclosure_dialog.dart';

const _keys = [
  'NSLocationWhenInUseUsageDescription',
  'NSLocationAlwaysAndWhenInUseUsageDescription',
  'NSLocationAlwaysUsageDescription',
];

/// The sentences of an `InfoPlist.strings` file, by key.
Map<String, String> _strings(String language) => {
  for (final match in RegExp(r'^"(\w+)" = "(.*)";$', multiLine: true).allMatches(
    File('ios/Runner/$language.lproj/InfoPlist.strings').readAsStringSync(),
  ))
    match.group(1)!: match.group(2)!,
};

String _plistValue(String key) {
  final plist = File('ios/Runner/Info.plist').readAsStringSync();
  return RegExp('<key>$key</key>\\s*<string>(.*)</string>')
      .firstMatch(plist)!
      .group(1)!;
}

void main() {
  test('the iPhone asks for location in both languages, and truthfully', () {
    final english = _strings('en');
    final arabic = _strings('ar');

    for (final key in _keys) {
      // Info.plist is what a phone in any other language shows.
      expect(english[key], _plistValue(key), reason: key);
      expect(
        english[key],
        'IslamMob uses your location to calculate prayer times, and to find '
        'your city and country.',
        reason: key,
      );
      expect(
        arabic[key],
        'يستخدم إسلام موب موقعك لحساب مواقيت الصلاة ومعرفة مدينتك وبلدك.',
        reason: key,
      );
    }
  });

  test('the iPhone app is built with both sentences files', () {
    final project = File(
      'ios/Runner.xcodeproj/project.pbxproj',
    ).readAsStringSync();

    expect(project, contains('path = en.lproj/InfoPlist.strings'));
    expect(project, contains('path = ar.lproj/InfoPlist.strings'));
    expect(project, contains('InfoPlist.strings in Resources */,'));
  });

  for (final language in ['ar', 'en']) {
    test('no location text calls the prayer times accurate ($language)', () {
      final localizations = lookupIslamMobLocalizations(Locale(language));

      for (final text in [
        localizations.mawaqeetalsalahdetails,
        localizations.whyyoushouldallowlocationdetails,
        localizations.allowLocationDetails,
        localizations.locationDataDisclosure,
        localizations.location_desc_one,
      ]) {
        expect(text.toLowerCase(), isNot(contains('accurate')));
        // «موقعك الدقيق», the precise location, stays.
        expect(text, isNot(contains('الإسلامية الدقيقة')));
        expect(text, isNot(contains('الصلاة الدقيقة')));
      }
    });

    // The Qibla is hidden, the date doesn't follow the country yet, and the
    // coordinates do go to the phone's address service and to Google.
    test('no location text promises what the app does not do ($language)', () {
      final localizations = lookupIslamMobLocalizations(Locale(language));

      for (final text in [
        localizations.mawaqeetalsalahdetails,
        localizations.whyyoushouldallowlocation,
        localizations.whyyoushouldallowlocationdetails,
        localizations.allowLocationDetails,
        localizations.locationDataDisclosure,
        localizations.location_desc_one,
        localizations.privacy_protected,
        localizations.privacy_protected_desc_one,
        localizations.privacy_protected_desc_two,
        localizations.privacy_protected_desc_three,
      ]) {
        for (final claim in [
          'قبلة',
          'التقويم',
          'أطراف ثالثة',
          'جهازك فقط',
          'qibla',
          'calendar',
          'third parties',
          'device only',
        ]) {
          expect(text.toLowerCase(), isNot(contains(claim)), reason: text);
        }
      }
    });

    testWidgets('the location notice shows its sentences whole ($language)', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final localizations = lookupIslamMobLocalizations(Locale(language));

      await tester.pumpWidget(
        MaterialApp(
          locale: Locale(language),
          localizationsDelegates: IslamMobLocalizations.localizationsDelegates,
          supportedLocales: IslamMobLocalizations.supportedLocales,
          home: LocationDisclosureDialog(onAccept: () {}, onDecline: () {}),
        ),
      );
      await tester.pump();

      for (final text in [
        localizations.locationDataDisclosure,
        localizations.location_desc_one,
        localizations.privacy_protected,
        localizations.privacy_protected_desc_one,
        localizations.privacy_protected_desc_two,
        localizations.privacy_protected_desc_three,
      ]) {
        expect(find.text(text), findsOneWidget);
        final paragraph = tester.renderObject<RenderParagraph>(find.text(text));
        expect(paragraph.didExceedMaxLines, isFalse, reason: text);
      }
    });
  }
}
