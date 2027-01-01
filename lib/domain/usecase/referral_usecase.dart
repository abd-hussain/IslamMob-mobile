import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:islam_app/my_app/locator.dart';
import 'package:preferences/preferences.dart';

/// The user's own invitation: the code, and the link when the server has one.
class ReferralInvite {
  const ReferralInvite({required this.code, this.link});

  final String code;
  final String? link;
}

/// The invite link of this install, and counting a new install for the friend
/// who invited it. The contract is the backend's `docs/api.md`, section 4
/// "Invitations".
///
/// Nothing about the person is sent: only a random number made up here, and the
/// friend's code. Neither goes to logs or analytics. Without a server address in
/// the build, nothing is saved for a share and nothing is sent.
class ReferralUseCase {
  ReferralUseCase({
    this.serverUrl = const String.fromEnvironment('ISLAMMOB_SERVER_URL'),
    this.requireHttps = kReleaseMode,
    http.Client? client,
    DateTime Function()? now,
  }) : _client = client,
       _now = now ?? DateTime.now;

  /// The server's base address, set when the app is built.
  final String serverUrl;

  /// A release build talks to the server over `https` only.
  final bool requireHttps;

  final http.Client? _client;
  final DateTime Function() _now;

  static const Duration _timeLimit = Duration(seconds: 5);

  /// A code that could not be sent is tried again for this long.
  static const Duration _keepTrying = Duration(days: 30);

  /// A new install takes a friend's code for this long after its first start:
  /// the link service may answer late, after the first setup has ended.
  static const Duration _codeWindow = Duration(days: 7);

  static final RegExp _codeShape = RegExp(
    r'^[23456789BCDFGHJKMNPQRSTVWXYZ]{8}$',
  );
  static final RegExp _installKeyShape = RegExp(r'^[0-9a-f]{64}$');

  IslamPreferences get _preferences => locator<IslamPreferences>();

  /// To be called at every start, before any screen saves anything: it notes
  /// whether this is a new install, and sends a friend's code still waiting.
  Future<void> onAppStart() async {
    try {
      if (!_preferences.isKeyExist(
        DatabaseFieldReferralConstant.isNewInstall,
      )) {
        // Settings from an earlier version mean an update, not a new install.
        final bool hadSettings = [
          DatabaseFieldInBoardingStageConstant.finishInBoarding,
          DatabaseFieldInBoardingStageConstant.inBoardingStage,
          DatabaseFieldConstant.userLanguageCode,
        ].any(_preferences.isKeyExist);
        await _preferences.saveMultiValue(
          data: {
            DatabaseFieldReferralConstant.isNewInstall: !hadSettings,
            DatabaseFieldReferralConstant.firstStart:
                _now().millisecondsSinceEpoch,
          },
        );
      }
      await _sendFriendCode();
    } catch (_) {
      // Invitations must never stop the app from starting.
    }
  }

  /// Takes what a friend's invite link handed to the app: the code, or a link
  /// with `?c=` and the code.
  ///
  /// It counts only on a new install, in the week after its first start. Call
  /// it only for the link that brought the install, never for a link tapped
  /// when the app was already on the phone.
  Future<void> codeArrived(String codeOrLink) async {
    try {
      final String? code = codeIn(codeOrLink);
      if (code == null || !_mayBeCounted) return;
      await _preferences.saveMultiValue(
        data: {
          DatabaseFieldReferralConstant.friendCode: code,
          DatabaseFieldReferralConstant.friendCodeSince:
              _now().millisecondsSinceEpoch,
        },
      );
      await _sendFriendCode();
    } catch (_) {
      // Nothing waits for this, and the user sees nothing.
    }
  }

  /// True while this install may still be told which friend's link brought it,
  /// and this build has a server to tell.
  bool get awaitsInstallLink {
    try {
      return _base != null && _mayBeCounted;
    } catch (_) {
      return false;
    }
  }

  /// The link that brought the install is known, with a friend's code or
  /// without one: no other code is taken after this.
  Future<void> closeInstall() => _preferences.setValue(
    key: DatabaseFieldReferralConstant.closed,
    value: true,
  );

  /// The user's own invitation. The saved one is given at once, and the server
  /// is asked in the background, for next time. Only with nothing saved yet is
  /// the server waited for, five seconds at the most. Null when there is none.
  Future<ReferralInvite?> myInvite() async {
    if (_base == null) return null;
    final ReferralInvite? saved = _savedInvite();
    if (saved == null) return _freshInvite();
    unawaited(_freshInvite());
    return saved;
  }

  ReferralInvite? _savedInvite() {
    try {
      final String code = _read(DatabaseFieldReferralConstant.ownCode);
      if (code.isEmpty) return null;
      final String? link = _secureLink(
        _read(DatabaseFieldReferralConstant.ownLink),
      );
      return ReferralInvite(code: code, link: link);
    } catch (_) {
      return null;
    }
  }

  /// Asks the server and saves its answer. Null without a good answer.
  Future<ReferralInvite?> _freshInvite() async {
    try {
      return await _askForInvite().timeout(_timeLimit);
    } catch (_) {
      return null;
    }
  }

  Future<ReferralInvite?> _askForInvite() async {
    final http.Response? response = await _post('/v1/referrals/code', {
      'install_key': await _installKey(),
    });
    if (response?.statusCode != 200 && response?.statusCode != 201) return null;

    final Object? body = jsonDecode(utf8.decode(response!.bodyBytes));
    if (body is! Map) return null;
    final Object? code = body['code'];
    if (code is! String || !_codeShape.hasMatch(code)) return null;

    final String? link = _secureLink(body['link']);
    await _preferences.setValue(
      key: DatabaseFieldReferralConstant.ownCode,
      value: code,
    );
    if (link != null) {
      await _preferences.setValue(
        key: DatabaseFieldReferralConstant.ownLink,
        value: link,
      );
    } else {
      await _preferences.remove(DatabaseFieldReferralConstant.ownLink);
    }
    return ReferralInvite(code: code, link: link);
  }

  /// Other people open this link, so only a secure one is shared.
  static String? _secureLink(Object? link) {
    if (link is! String) return null;
    final Uri? uri = Uri.tryParse(link);
    final bool secure =
        uri != null && uri.scheme == 'https' && uri.host.isNotEmpty;
    return secure ? link : null;
  }

  bool get _mayBeCounted =>
      _preferences.getValue(
        key: DatabaseFieldReferralConstant.isNewInstall,
        defaultValue: false,
      ) &&
      _now().difference(
            DateTime.fromMillisecondsSinceEpoch(
              _preferences.getValue(
                key: DatabaseFieldReferralConstant.firstStart,
                defaultValue: 0,
              ),
            ),
          ) <=
          _codeWindow &&
      !_preferences.getValue(
        key: DatabaseFieldReferralConstant.closed,
        defaultValue: false,
      ) &&
      // The first code wins.
      !_preferences.isKeyExist(DatabaseFieldReferralConstant.friendCode);

  Future<void> _sendFriendCode() async {
    final String code = _read(DatabaseFieldReferralConstant.friendCode);
    if (code.isEmpty) return;

    final int since = _preferences.getValue(
      key: DatabaseFieldReferralConstant.friendCodeSince,
      defaultValue: 0,
    );
    final Duration waited = _now().difference(
      DateTime.fromMillisecondsSinceEpoch(since),
    );
    if (waited > _keepTrying) return _forgetFriendCode();
    if (_base == null) return;

    final http.Response? response = await _post('/v1/referrals/installs', {
      'install_key': await _installKey(),
      'code': code,
    });
    switch (response?.statusCode) {
      case 200 || 201:
        await _preferences.setValue(
          key: DatabaseFieldReferralConstant.closed,
          value: true,
        );
        await _forgetFriendCode();
      // No such code, the user's own, or not a code: never send it again.
      case 404 || 409 || 422:
        await _forgetFriendCode();
      // No answer, too many, or a server error: again at a later start.
    }
  }

  Future<void> _forgetFriendCode() async {
    await _preferences.remove(DatabaseFieldReferralConstant.friendCode);
    await _preferences.remove(DatabaseFieldReferralConstant.friendCodeSince);
  }

  /// The random number of this install, never made from anything about the
  /// phone or its owner. Made the first time it is needed.
  Future<String> _installKey() async {
    // No await between reading and saving, so two callers get one number.
    String key = _read(DatabaseFieldReferralConstant.installKey);
    if (_installKeyShape.hasMatch(key)) return key;

    final Random random = Random.secure();
    key = List.generate(
      32,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
    await _preferences.setValue(
      key: DatabaseFieldReferralConstant.installKey,
      value: key,
    );
    return key;
  }

  String _read(String key) =>
      _preferences.getValue(key: key, defaultValue: '');

  /// The server's address, or null when this build must not talk to one.
  String? get _base {
    final Uri? url = Uri.tryParse(serverUrl);
    if (url == null || url.host.isEmpty) return null;
    final bool allowed =
        url.scheme == 'https' || (url.scheme == 'http' && !requireHttps);
    return allowed ? serverUrl.replaceAll(RegExp(r'/+$'), '') : null;
  }

  /// Null when there is no answer.
  Future<http.Response?> _post(String path, Map<String, String> body) async {
    final http.Client client = _client ?? http.Client();
    try {
      return await client
          .post(
            Uri.parse('$_base$path'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(body),
          )
          .timeout(_timeLimit);
    } catch (_) {
      return null;
    } finally {
      if (_client == null) client.close();
    }
  }

  /// The code in [text], which is a code or a link with `?c=`.
  static String? codeIn(String text) {
    String code = text.trim();
    if (code.contains('://')) {
      code = Uri.tryParse(code)?.queryParameters['c'] ?? '';
    }
    code = code.trim().toUpperCase();
    return _codeShape.hasMatch(code) ? code : null;
  }
}
