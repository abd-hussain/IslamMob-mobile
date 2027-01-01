import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Xcode on the build Mac cannot build for an iOS older than 15.
void main() {
  const minimum = 15.0;

  Iterable<double> versionsIn(String path, RegExp pattern) => pattern
      .allMatches(File(path).readAsStringSync())
      .map((match) => double.parse(match.group(1)!));

  final settings = <String, RegExp>{
    'ios/Podfile': RegExp(
      r"(?:platform :ios, |IPHONEOS_DEPLOYMENT_TARGET'\] = )'([\d.]+)'",
    ),
    'ios/Runner.xcodeproj/project.pbxproj': RegExp(
      r'IPHONEOS_DEPLOYMENT_TARGET = ([\d.]+);',
    ),
    'ios/Flutter/AppFrameworkInfo.plist': RegExp(
      r'<key>MinimumOSVersion</key>\s*<string>([\d.]+)</string>',
    ),
  };

  settings.forEach((path, pattern) {
    test('$path asks for iOS 15 or newer', () {
      final versions = versionsIn(path, pattern);

      expect(versions, isNotEmpty);
      expect(versions, everyElement(greaterThanOrEqualTo(minimum)));
    });
  });
}
