import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:islam_app/domain/usecase/install_link_usecase.dart';
import 'package:islam_app/domain/usecase/referral_usecase.dart';
import 'package:islam_app/my_app/locator.dart';
import 'package:preferences/preferences.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String _code = 'K7M2QX9F';

/// AppsFlyer's link on a new install, through the real plugin: only its two
/// platform channels are stood in for, the one the app calls and the one the
/// phone answers on.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const api = MethodChannel('af-api');
  const listeners = MethodChannel('callbacks');
  final calls = <MethodCall>[];
  final sent = <Map<String, dynamic>>[];
  var today = DateTime(2027, 2, 10);

  List<String> names() => [for (final call in calls) call.method];

  setUp(() {
    calls.clear();
    sent.clear();
    today = DateTime(2027, 2, 10);
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(api, (call) async {
      calls.add(call);
      return null;
    });
    messenger.setMockMethodCallHandler(listeners, (call) async => null);
  });

  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(api, null);
    messenger.setMockMethodCallHandler(listeners, null);
  });

  Future<IslamPreferences> phoneWith(Map<String, Object> saved) async {
    await locator.reset();
    SharedPreferences.setMockInitialValues(saved);
    final preferences = await IslamPreferencesImpl.create();
    locator.registerSingleton<IslamPreferences>(preferences);
    return preferences;
  }

  ReferralUseCase referral({String url = 'https://server.example'}) =>
      ReferralUseCase(
        serverUrl: url,
        client: MockClient((request) async {
          sent.add(jsonDecode(request.body) as Map<String, dynamic>);
          return http.Response('{"counted":true}', 201);
        }),
        now: () => today,
      );

  Future<void> start({
    String key = 'test-key',
    String url = 'https://server.example',
  }) async {
    await InstallLinkUseCase(
      referral: referral(url: url),
      key: key,
      iosAppId: '123',
    ).atAppStart();
    await pumpEventQueue();
  }

  /// What the phone says to the plugin when AppsFlyer answers.
  Future<void> appsFlyerAnswers(
    Map<String, Object?> data, {
    String status = 'success',
  }) async {
    await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .handlePlatformMessage(
          'callbacks',
          const StandardMethodCodec().encodeMethodCall(
            MethodCall(
              'callListener',
              jsonEncode({
                'id': 'onInstallConversionData',
                'status': status,
                'data': jsonEncode(data),
              }),
            ),
          ),
          (_) {},
        );
    await pumpEventQueue();
  }

  Map<String, Object?> fromAFriend([String name = 'deep_link_value']) => {
    'af_status': 'Non-organic',
    'is_first_launch': true,
    name: _code,
  };

  test('a new install starts it, with the advertising ID off and no sharing '
      'with partners', () async {
    await phoneWith({});

    await start();

    final List<String> order = names();
    expect(order, containsAllInOrder(['initSdk', 'startSDK']));
    for (final setting in [
      'setDisableAdvertisingIdentifiers',
      'setDisableNetworkData',
      'setSharingFilterForPartners',
    ]) {
      expect(order.indexOf(setting), greaterThan(-1), reason: setting);
      expect(order.indexOf(setting), lessThan(order.indexOf('startSDK')));
    }
  });

  for (final name in ['deep_link_value', 'c', 'campaign']) {
    test('the friend in the install link is counted ($name)', () async {
      await phoneWith({});
      await start();

      await appsFlyerAnswers(fromAFriend(name));

      expect(sent.single.keys, ['install_key', 'code']);
      expect(sent.single['code'], _code);
      expect(names(), contains('stop'));
    });
  }

  test('the field that holds a code is taken, not the first field', () async {
    await phoneWith({});
    await start();

    await appsFlyerAnswers({
      'af_status': 'Non-organic',
      'deep_link_value': 'invite',
      'campaign': _code,
    });

    expect(sent.single['code'], _code);
  });

  test('after the answer it is never started again', () async {
    await phoneWith({});
    await start();
    await appsFlyerAnswers({'af_status': 'Organic'});
    expect(sent, isEmpty);
    calls.clear();

    await start();
    await appsFlyerAnswers(fromAFriend());

    expect(calls, isEmpty);
    expect(sent, isEmpty);
  });

  test('without a good answer it is asked again at the next start', () async {
    await phoneWith({});
    await start();
    await appsFlyerAnswers({'message': 'no internet'}, status: 'failure');
    calls.clear();

    await start();
    await appsFlyerAnswers(fromAFriend());

    // The plugin itself starts only once while the app runs, so only the first
    // call of the next start is looked for.
    expect(names(), contains('initSdk'));
    expect(sent.single['code'], _code);
  });

  test('an update from 2.1.0 never starts it', () async {
    await phoneWith({
      DatabaseFieldInBoardingStageConstant.finishInBoarding: true,
    });

    await start();

    expect(calls, isEmpty);
  });

  test('nor does an install older than a week', () async {
    await phoneWith({});
    await start(key: '');
    today = today.add(const Duration(days: 8));

    await start();

    expect(calls, isEmpty);
  });

  test('nor a build without its key or without our server', () async {
    await phoneWith({});

    await start(key: '');
    await start(url: '');

    expect(calls, isEmpty);
  });

  test('nor an iPhone build without its App Store number', () async {
    await phoneWith({});
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;

    await InstallLinkUseCase(
      referral: referral(),
      key: 'test-key',
      iosAppId: '',
    ).atAppStart();

    expect(calls, isEmpty);
  });

  test('when AppsFlyer fails, the app still starts', () async {
    await phoneWith({});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(api, (call) async {
          throw PlatformException(code: 'broken');
        });

    await expectLater(start(), completes);
  });
}
