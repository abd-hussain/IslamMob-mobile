import 'package:advertisments_manager/advertisments_manager.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const String channel = 'plugins.flutter.io/google_mobile_ads';
  const StandardMethodCodec codec = StandardMethodCodec();
  final List<MethodCall> calls = [];

  /// What the app asked the ads SDK to do, in order.
  List<String> asked() => calls
      .map((call) => call.method)
      .where((method) => method.startsWith('MobileAds#'))
      .toList();

  setUp(() {
    calls.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMessageHandler(channel, (message) async {
          final MethodCall call = codec.decodeMethodCall(message);
          calls.add(call);
          // Starting the SDK fails here, as it could on a phone.
          if (call.method == 'MobileAds#initialize') {
            return codec.encodeErrorEnvelope(code: 'no-ads');
          }
          return codec.encodeSuccessEnvelope(null);
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMessageHandler(channel, null);
  });

  String? sentRating() {
    final MethodCall call = calls.singleWhere(
      (call) => call.method == 'MobileAds#updateRequestConfiguration',
    );
    return (call.arguments as Map)['maxAdContentRating'] as String?;
  }

  test('only ads rated for everyone are allowed, set before the SDK starts, '
      'and a failing SDK does not stop the app', () async {
    await AdvertismentsBase.initializeMobileAds(hasInternet: true);

    expect(sentRating(), 'G');
    expect(asked(), [
      'MobileAds#updateRequestConfiguration',
      'MobileAds#initialize',
    ]);
  });

  test('without internet the rating is still set', () async {
    await AdvertismentsBase.initializeMobileAds(hasInternet: false);

    expect(sentRating(), 'G');
    expect(asked(), ['MobileAds#updateRequestConfiguration']);
  });
}
