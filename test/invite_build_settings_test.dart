import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// A store build that is not told these has no invite links, and nothing would
/// show it. See docs/invite-links.md.
void main() {
  const names = [
    'ISLAMMOB_SERVER_URL',
    'APPSFLYER_KEY',
    'APPSFLYER_IOS_APP_ID',
  ];

  final makefile = File('Makefile').readAsStringSync();
  final fastfile = File('ios/fastlane/Fastfile').readAsStringSync();
  final pipeline = File('.github/workflows/deploy.yml').readAsStringSync();

  test('both builds pass what they are told on to the app', () {
    for (final name in names) {
      expect(makefile, contains('--dart-define=$name="\$\$$name"'));
      expect(fastfile, contains(name));
    }
    expect(makefile, contains(r'--flavor $(FLAVOR) $(DART_DEFINES)'));
    expect(fastfile, contains('*app[:flutter], *dart_defines'));
  });

  test('the pipeline gives each app its own server, never the other one', () {
    const server =
        r"ISLAMMOB_SERVER_URL: ${{ env.FLAVOR == 'prod' && vars.PROD_SERVER_URL"
        " || env.FLAVOR == 'dev' && vars.DEV_SERVER_URL || '' }}";

    // The Android build and the iPhone build.
    expect(server.allMatches(pipeline), hasLength(2));
    expect(
      r'APPSFLYER_KEY: ${{ secrets.APPSFLYER_KEY }}'.allMatches(pipeline),
      hasLength(2),
    );
  });
}
