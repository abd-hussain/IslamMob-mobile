import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islam_app/l10n/gen/app_localizations.dart';

/// The Arabic name is spelled with its hamza, as on the store pages.
void main() {
  test('the Arabic app name is «إسلام موب»', () {
    expect(
      lookupIslamMobLocalizations(const Locale('ar')).appName,
      'إسلام موب',
    );
  });

  test('no Arabic text writes the name without the hamza', () {
    for (final path in [
      'lib/l10n/arb/app_ar.arb',
      'ios/Runner/ar.lproj/InfoPlist.strings',
    ]) {
      expect(
        File(path).readAsStringSync(),
        isNot(contains('اسلام موب')),
        reason: path,
      );
    }
  });
}
