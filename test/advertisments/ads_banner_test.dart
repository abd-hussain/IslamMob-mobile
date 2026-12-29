import 'dart:async';

import 'package:advertisments_manager/advertisments_manager.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
// The plugin's own channel, to answer as a phone would.
// ignore: implementation_imports
import 'package:google_mobile_ads/src/ad_instance_manager.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final MethodChannel channel = instanceManager.channel;
  final List<MethodCall> calls = [];
  bool ratingFails = false;
  bool sdkNeverStarts = false;

  List<MethodCall> asked(String method) =>
      calls.where((call) => call.method == method).toList();

  setUp(() {
    calls.clear();
    ratingFails = false;
    sdkNeverStarts = false;
    AddMobBanner.debugPlatform = 'android';
    messenger.setMockMessageHandler(channel.name, (message) async {
      final MethodCall call = channel.codec.decodeMethodCall(message);
      calls.add(call);
      if (ratingFails &&
          call.method == 'MobileAds#updateRequestConfiguration') {
        return channel.codec.encodeErrorEnvelope(code: 'no-rating');
      }
      if (sdkNeverStarts && call.method == 'MobileAds#initialize') {
        return Completer<ByteData?>().future;
      }
      return channel.codec.encodeSuccessEnvelope(null);
    });
  });

  tearDown(() {
    AddMobBanner.debugPlatform = null;
    messenger.setMockMessageHandler(channel.name, null);
  });

  /// The banner between two things, as on a screen.
  Future<void> pumpBanner(WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Column(children: [AddMobBanner(), Text('below')]),
      ),
    );
    await tester.pump();
  }

  /// What the phone says about the banner that was asked for.
  Future<void> answer(
    WidgetTester tester,
    String eventName, [
    Map<String, Object?> more = const {},
  ]) async {
    final int adId =
        (asked('loadBannerAd').single.arguments as Map)['adId'] as int;
    await messenger.handlePlatformMessage(
      channel.name,
      channel.codec.encodeMethodCall(
        MethodCall('onAdEvent', {
          'adId': adId,
          'eventName': eventName,
          ...more,
        }),
      ),
      (_) {},
    );
    await tester.pump();
  }

  Future<void> fail(WidgetTester tester) => answer(tester, 'onAdFailedToLoad', {
    'loadAdError': LoadAdError(3, 'ads', 'No fill', null),
  });

  testWidgets('takes no space while loading and after failing', (tester) async {
    await AdvertismentsBase.initializeMobileAds(hasInternet: true);
    await pumpBanner(tester);

    expect(asked('loadBannerAd'), hasLength(1));
    expect(tester.getSize(find.byType(AddMobBanner)).height, 0);

    await fail(tester);

    expect(tester.getSize(find.byType(AddMobBanner)).height, 0);
    expect(tester.getTopLeft(find.text('below')).dy, 0);
    expect(asked('disposeAd'), hasLength(1));

    await tester.pumpWidget(const SizedBox());
    expect(tester.takeException(), isNull);
    expect(asked('disposeAd'), hasLength(1));
  });

  testWidgets('a failed refresh keeps the ad that is on screen', (
    tester,
  ) async {
    await AdvertismentsBase.initializeMobileAds(hasInternet: true);
    await pumpBanner(tester);
    await answer(tester, 'onAdLoaded');

    // The banner's 50, and 8 above and below it.
    expect(tester.getSize(find.byType(AddMobBanner)).height, 66);

    await fail(tester);

    expect(tester.getSize(find.byType(AddMobBanner)).height, 66);
    expect(asked('disposeAd'), isEmpty);
  });

  testWidgets('no ad is asked for when the content rating cannot be set', (
    tester,
  ) async {
    ratingFails = true;
    await AdvertismentsBase.initializeMobileAds(hasInternet: true);
    await pumpBanner(tester);

    expect(AdvertismentsBase.adsAllowed, isFalse);
    expect(asked('MobileAds#initialize'), isEmpty);
    expect(asked('loadBannerAd'), isEmpty);
    expect(tester.getSize(find.byType(AddMobBanner)).height, 0);
  });

  test('the app does not wait for the ads SDK to start', () async {
    sdkNeverStarts = true;

    await AdvertismentsBase.initializeMobileAds(
      hasInternet: true,
    ).timeout(const Duration(seconds: 5));

    expect(AdvertismentsBase.adsAllowed, isTrue);
  });

  test('the video ad is off: none is asked for', () async {
    await RewarderAds.createRewardedAd();
    await RewarderAds.showRewardedAd();

    expect(RewarderAds.isEnabled, isFalse);
    expect(RewarderAds.mainRewardedAd, isNull);
    expect(calls, isEmpty);
  });
}
