import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:islam_app/domain/usecase/referral_usecase.dart';
import 'package:islam_app/domain/usecase/setup_user_setting_usecase.dart';
import 'package:islam_app/my_app/locator.dart';
import 'package:preferences/preferences.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String _server = 'https://server.example';
const String _code = 'K7M2QX9F';
const String _link = 'https://invite.example/?c=$_code';

/// The backend, as `docs/api.md` section 4 describes it.
class _Server {
  final List<http.Request> requests = [];

  /// Null: no answer at all.
  int? status = 201;
  Object? link = _link;

  late final http.Client client = MockClient((request) async {
    requests.add(request);
    final int? answer = status;
    if (answer == null) throw http.ClientException('no internet');
    final Object body = request.url.path == '/v1/referrals/code'
        ? {'code': _code, 'link': link, 'installs': 0}
        : {'counted': answer == 201};
    return http.Response(jsonEncode(body), answer);
  });

  Map<String, dynamic> body(int index) =>
      jsonDecode(requests[index].body) as Map<String, dynamic>;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _Server server;
  var today = DateTime(2027, 1, 10);

  Future<IslamPreferences> phoneWith(Map<String, Object> saved) async {
    await locator.reset();
    SharedPreferences.setMockInitialValues(saved);
    final preferences = await IslamPreferencesImpl.create();
    locator.registerSingleton<IslamPreferences>(preferences);
    return preferences;
  }

  ReferralUseCase referral({String url = _server, bool release = true}) =>
      ReferralUseCase(
        serverUrl: url,
        requireHttps: release,
        client: server.client,
        now: () => today,
      );

  setUp(() {
    server = _Server();
    today = DateTime(2027, 1, 10);
  });

  group('My invite link', () {
    test('sends only a random number, the same every time', () async {
      await phoneWith({});

      final first = await referral().myInvite();
      await referral().myInvite();
      await pumpEventQueue();

      expect(first!.code, _code);
      expect(first.link, _link);
      expect(server.requests.first.url.toString(), '$_server/v1/referrals/code');
      expect(server.body(0).keys, ['install_key']);
      expect(server.body(0)['install_key'], matches(r'^[0-9a-f]{64}$'));
      expect(server.body(1), server.body(0));
    });

    test('two phones get different numbers', () async {
      await phoneWith({});
      await referral().myInvite();
      await phoneWith({});
      await referral().myInvite();

      expect(server.body(1), isNot(server.body(0)));
    });

    test('two askers at once get one number', () async {
      await phoneWith({});

      await Future.wait([referral().myInvite(), referral().myInvite()]);

      expect(server.body(1), server.body(0));
    });

    test('the number and the code stay after "Factory Reset"', () async {
      await phoneWith({});
      await referral().myInvite();

      await SetupUserSettingUseCase.restartSetup();
      await referral().myInvite();
      await pumpEventQueue();

      expect(server.body(1), server.body(0));
    });

    test('without an answer, the saved link is used', () async {
      await phoneWith({});
      await referral().myInvite();

      server.status = null;
      expect((await referral().myInvite())!.link, _link);
      server.status = 500;
      expect((await referral().myInvite())!.link, _link);
      server.status = 429;
      expect((await referral().myInvite())!.link, _link);
    });

    test('without an answer or a saved link, there is none', () async {
      await phoneWith({});
      server.status = null;

      expect(await referral().myInvite(), isNull);
    });

    test('a server that never answers is given five seconds', () async {
      await phoneWith({});
      final slow = ReferralUseCase(
        serverUrl: _server,
        client: MockClient((_) => Completer<http.Response>().future),
      );
      final started = DateTime.now();

      expect(await slow.myInvite(), isNull);
      expect(DateTime.now().difference(started).inSeconds, lessThan(8));
    });

    test('a link the server takes back is forgotten', () async {
      await phoneWith({});
      await referral().myInvite();

      server.link = null;
      await referral().myInvite();
      await pumpEventQueue();

      server.status = null;
      final invite = await referral().myInvite();
      expect(invite!.code, _code);
      expect(invite.link, isNull);
    });

    test('with a slow server, the saved link is given at once', () async {
      await phoneWith({});
      await referral().myInvite();

      final answer = Completer<http.Response>();
      final slow = ReferralUseCase(
        serverUrl: _server,
        client: MockClient((_) => answer.future),
      );
      var answered = false;
      unawaited(answer.future.then((_) => answered = true));

      expect((await slow.myInvite())!.link, _link);
      expect(answered, isFalse);

      // The late answer is saved for the next time.
      const newLink = 'https://new.example/?c=$_code';
      answer.complete(
        http.Response(jsonEncode({'code': _code, 'link': newLink}), 200),
      );
      await pumpEventQueue();
      server.status = null;

      expect((await referral().myInvite())!.link, newLink);
    });

    for (final Object link in [
      'http://invite.example/?c=$_code',
      'javascript:alert(1)',
      'https://',
      7,
    ]) {
      test('a link that is not a secure address is not shared ($link)', () async {
        await phoneWith({});
        server.link = link;

        expect((await referral().myInvite())!.link, isNull);
      });
    }

    test('a build without a server sends and saves nothing', () async {
      final preferences = await phoneWith({});

      expect(await referral(url: '').myInvite(), isNull);
      expect(server.requests, isEmpty);
      expect(
        preferences.isKeyExist(DatabaseFieldReferralConstant.installKey),
        isFalse,
      );
    });

    test('a release build refuses a server without https', () async {
      await phoneWith({});
      const url = 'http://192.168.1.2:8000';

      expect(await referral(url: url).myInvite(), isNull);
      expect(server.requests, isEmpty);
      expect(await referral(url: url, release: false).myInvite(), isNotNull);
    });
  });

  group("A friend's link on a new install", () {
    test('is counted once, with the random number and the code only', () async {
      await phoneWith({});
      await referral().onAppStart();
      expect(server.requests, isEmpty);

      await referral().codeArrived(' $_link ');
      await referral().codeArrived('BCDFGHJK');
      await referral().onAppStart();

      final request = server.requests.single;
      expect(request.url.toString(), '$_server/v1/referrals/installs');
      expect(server.body(0).keys, ['install_key', 'code']);
      expect(server.body(0)['code'], _code);
    });

    test('a code alone works too, in small letters', () async {
      await phoneWith({});
      await referral().onAppStart();

      await referral().codeArrived(_code.toLowerCase());

      expect(server.body(0)['code'], _code);
    });

    test('what is not a code is ignored', () async {
      await phoneWith({});
      await referral().onAppStart();

      for (final text in [
        '',
        'hello',
        '+962790000001',
        'https://invite.example/',
        'https://invite.example/?c=%',
      ]) {
        await referral().codeArrived(text);
      }

      expect(server.requests, isEmpty);
    });

    for (final earlier in <Map<String, Object>>[
      {DatabaseFieldInBoardingStageConstant.finishInBoarding: true},
      {DatabaseFieldInBoardingStageConstant.inBoardingStage: 2},
      {DatabaseFieldConstant.userLanguageCode: 'ar'},
    ]) {
      test('an update from 2.1.0 is not counted (${earlier.keys.single})', () async {
        await phoneWith(earlier);
        await referral().onAppStart();

        await referral().codeArrived(_link);

        expect(server.requests, isEmpty);
      });
    }

    test('a late code counts after the first setup has ended', () async {
      final preferences = await phoneWith({});
      await referral().onAppStart();
      await preferences.setValue(
        key: DatabaseFieldInBoardingStageConstant.finishInBoarding,
        value: true,
      );
      // The app was closed, and the code came at a start some days later.
      today = today.add(const Duration(days: 7));
      await referral().onAppStart();

      await referral().codeArrived(_link);

      expect(server.body(0)['code'], _code);
    });

    test('also after "Factory Reset" or "Change Location"', () async {
      await phoneWith({});
      await referral().onAppStart();
      await SetupUserSettingUseCase.restartSetup();

      await referral().codeArrived(_link);

      expect(server.body(0)['code'], _code);
    });

    test('a week after the first start, no code is taken', () async {
      await phoneWith({});
      await referral().onAppStart();
      today = today.add(const Duration(days: 7, minutes: 1));
      // Neither a later start nor "Factory Reset" opens the week again.
      await referral().onAppStart();
      await SetupUserSettingUseCase.restartSetup();

      await referral().codeArrived(_link);

      expect(server.requests, isEmpty);
    });

    test('nor before the app has noted that it is a new install', () async {
      await phoneWith({});

      await referral().codeArrived(_link);

      expect(server.requests, isEmpty);
    });

    for (final int? status in [null, 429, 500, 503]) {
      test('without an answer ($status) it is sent at a later start', () async {
        await phoneWith({});
        await referral().onAppStart();
        server.status = status;
        await referral().codeArrived(_link);

        server.status = 201;
        today = today.add(const Duration(days: 29));
        await referral().onAppStart();
        await referral().onAppStart();

        expect(server.requests, hasLength(2));
        expect(server.body(1), server.body(0));
      });
    }

    test('after 30 days it is given up', () async {
      await phoneWith({});
      await referral().onAppStart();
      server.status = null;
      await referral().codeArrived(_link);

      server.status = 201;
      today = today.add(const Duration(days: 31));
      await referral().onAppStart();

      expect(server.requests, hasLength(1));
    });

    for (final int status in [200, 201, 404, 409, 422]) {
      test('after the answer $status it is never sent again', () async {
        await phoneWith({});
        await referral().onAppStart();
        server.status = status;
        await referral().codeArrived(_link);
        await referral().onAppStart();

        expect(server.requests, hasLength(1));
      });
    }

    test('nothing here can stop the app from starting', () async {
      await locator.reset();

      await expectLater(referral().onAppStart(), completes);
      await expectLater(referral().codeArrived(_link), completes);
    });
  });
}
