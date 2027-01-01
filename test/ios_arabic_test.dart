import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Arabic must be a language of the iPhone app itself, not only of its screens.
///
/// The App Store and the iPhone read this from the app bundle, which Xcode fills
/// from the project: a region, and a folder for the language.
void main() {
  final project = File(
    'ios/Runner.xcodeproj/project.pbxproj',
  ).readAsStringSync();

  /// The entries of a strings file, without its comments.
  Map<String, String> strings(String language) {
    final text = File(
      'ios/Runner/$language.lproj/InfoPlist.strings',
    ).readAsStringSync().replaceAll(RegExp(r'/\*.*?\*/', dotAll: true), '');

    return {
      for (final match in RegExp(r'"(\w+)"\s*=\s*"([^"]*)";').allMatches(text))
        match.group(1)!: match.group(2)!,
    };
  }

  /// The text of one object or list of the project, from [start] to [end].
  String part(String start, String end) {
    final from = project.indexOf(start);
    expect(from, isNonNegative, reason: start);
    return project.substring(from, project.indexOf(end, from));
  }

  test('the project and Info.plist declare Arabic and English', () {
    final regions = part('knownRegions = (', ');');
    expect(regions, contains('\ten,'));
    expect(regions, contains('\tar,'));

    final info = File('ios/Runner/Info.plist').readAsStringSync();
    final declared = RegExp(
      r'<key>CFBundleLocalizations</key>\s*<array>(.*?)</array>',
      dotAll: true,
    ).firstMatch(info)!.group(1)!;
    expect(declared, contains('<string>en</string>'));
    expect(declared, contains('<string>ar</string>'));
  });

  test('both language files are copied into the app', () {
    final group = part(
      '/* InfoPlist.strings */ = {\n\t\t\tisa = PBXVariantGroup;',
      '};',
    );
    for (final language in ['en', 'ar']) {
      expect(group, contains('/* $language */'));
      expect(project, contains('path = $language.lproj/InfoPlist.strings;'));
    }

    // Listed once as a build file, and once in what the app copies.
    expect(
      part('/* Begin PBXResourcesBuildPhase', '/* End PBXResourcesBuildPhase'),
      contains('/* InfoPlist.strings in Resources */'),
    );
  });

  test('an Arabic phone shows the Arabic name', () {
    expect(strings('ar')['CFBundleDisplayName'], 'إسلام موب');
  });

  test('English keeps the name set for each app', () {
    // A name here would replace "Islam Mob Dev" too.
    expect(strings('en'), isNot(contains('CFBundleDisplayName')));
    expect(strings('en'), isNot(contains('CFBundleName')));
  });

  test('the development app keeps its own name in Arabic', () {
    final script = RegExp(
      'name = "Firebase settings of this app";.*?shellScript = "(.*?)";\n',
      dotAll: true,
    ).firstMatch(project)!.group(1)!;

    final development = script.substring(
      script.indexOf('*-dev)'),
      script.indexOf(';;'),
    );
    expect(development, contains('plutil -replace CFBundleDisplayName'));
    expect(development, contains(r'-string \"إسلام موب Dev\"'));
    expect(development, contains('ar.lproj/InfoPlist.strings'));
  });
}
