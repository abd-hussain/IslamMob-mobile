import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Ads never go on a worship screen: the Quran, prayer times, azkar, tasbeeh,
/// Hisn al-Muslim, Hajj, istikhara, qibla and the calendar. This reads the code,
/// so a new ad anywhere fails here until someone decides it may be there.
void main() {
  Set<String> filesWith(Pattern pattern) => Directory('lib')
      .listSync(recursive: true)
      .whereType<File>()
      .where((file) => file.path.endsWith('.dart'))
      .where((file) => file.readAsStringSync().contains(pattern))
      .map((file) => file.path.replaceAll(r'\', '/'))
      .toSet();

  test('banners are only on Home, Settings and Invite friends', () {
    expect(filesWith(RegExp(r'\bAddMobBanner\(')), {
      'lib/presentation/home_tab/home_screen.dart',
      'lib/presentation/settings_tab/settings_screen.dart',
      'lib/presentation/contacts/contacts_screen.dart',
    });
  });

  test('no screen uses another kind of Google ad directly', () {
    expect(filesWith('package:google_mobile_ads/'), isEmpty);
  });

  test('nothing opens the pop-up of the switched-off video ad', () {
    expect(filesWith(RegExp(r'\bSupportUsDialog\(\)')), isEmpty);
  });
}
