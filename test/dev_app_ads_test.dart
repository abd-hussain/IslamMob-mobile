import 'package:advertisments_manager/advertisments_manager.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const types = ['banner', 'interstitial', 'rewarded', 'rewardedInterstitial'];
  const google = 'ca-app-pub-3940256099942544/';
  const ours = 'ca-app-pub-0120000896649737/';

  test('the development app shows only Google test ads', () {
    for (final type in types) {
      for (final platform in ['android', 'ios']) {
        expect(AdHelper.adUnitId(type, platform, flavor: 'dev'), startsWith(google));
      }
    }
  });

  test('the app in the stores keeps our own ads', () {
    for (final type in types) {
      for (final platform in ['android', 'ios']) {
        for (final flavor in ['prod', null]) {
          expect(AdHelper.adUnitId(type, platform, flavor: flavor), startsWith(ours));
        }
      }
    }
  });
}
