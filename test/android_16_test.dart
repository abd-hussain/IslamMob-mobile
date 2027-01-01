import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Google Play takes only apps that target Android 16 (API 36) or higher.
/// These are the settings that go with it. They read files only: how the app
/// behaves on Android 16 is checked by hand, see docs/checks/android_16.md.
void main() {
  final gradle = File('android/app/build.gradle').readAsStringSync();
  final manifest = _withoutComments(
    File('android/app/src/main/AndroidManifest.xml').readAsStringSync(),
  );

  int setting(String name) => int.parse(
    RegExp('^\\s*$name\\s*=?\\s*(\\d+)', multiLine: true)
        .firstMatch(gradle)!
        .group(1)!,
  );

  test('the app targets Android 16 and is built with it or a newer one', () {
    expect(setting('targetSdk'), greaterThanOrEqualTo(36));
    expect(setting('compileSdk'), greaterThanOrEqualTo(setting('targetSdk')));
  });

  test('tablets keep the portrait lock', () {
    expect(
      manifest,
      matches(
        RegExp(
          r'<property\s+android:name="android\.window\.'
          r'PROPERTY_COMPAT_ALLOW_RESTRICTED_RESIZABILITY"\s+'
          r'android:value="true"\s*/>',
        ),
      ),
    );
  });

  test('the back gesture stays the one the app already uses', () {
    expect(
      manifest,
      isNot(contains('android:enableOnBackInvokedCallback="false"')),
    );
    expect(
      manifest,
      contains('android:enableOnBackInvokedCallback="true"'),
    );
  });
}

String _withoutComments(String xml) =>
    xml.replaceAll(RegExp('<!--.*?-->', dotAll: true), '');
