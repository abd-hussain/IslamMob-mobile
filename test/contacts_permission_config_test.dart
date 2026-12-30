import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The phone settings that let the app see that contacts are already allowed.
///
/// Without them `Permission.contacts.status` says "no" after the user said yes.
void main() {
  /// The file without its comments.
  String read(String path) => File(
    path,
  ).readAsStringSync().replaceAll(RegExp('<!--.*?-->', dotAll: true), '');

  Iterable<String> permissions(String path, String name) => RegExp(
    '<uses-permission\\s[^>]*"android\\.permission\\.$name"[^>]*>',
  ).allMatches(read(path)).map((match) => match.group(0)!);

  test('the iPhone build includes the contacts permission', () {
    final Iterable<String> lines = File(
      'ios/Podfile',
    ).readAsLinesSync().map((line) => line.trim());

    expect(lines, contains("'PERMISSION_CONTACTS=1',"));
    // Adding one must not drop the one the adhan needs.
    expect(lines, contains("'PERMISSION_NOTIFICATIONS=1',"));
    // iOS closes an app that asks without saying why.
    expect(
      read('ios/Runner/Info.plist'),
      contains('<key>NSContactsUsageDescription</key>'),
    );
  });

  test('Android reads contacts and asks for nothing else in that group', () {
    const String main = 'android/app/src/main/AndroidManifest.xml';
    expect(permissions(main, 'READ_CONTACTS'), hasLength(1));
    expect(
      permissions(main, 'GET_ACCOUNTS').single,
      contains('tools:node="remove"'),
    );

    for (final type in ['debug', 'profile']) {
      final String path = 'android/app/src/$type/AndroidManifest.xml';
      expect(permissions(path, 'GET_ACCOUNTS'), isEmpty, reason: path);
    }
    for (final type in ['main', 'debug', 'profile']) {
      final String path = 'android/app/src/$type/AndroidManifest.xml';
      expect(permissions(path, 'WRITE_CONTACTS'), isEmpty, reason: path);
    }
  });
}
