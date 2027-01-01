import 'dart:async';
import 'dart:convert';

import 'package:appsflyer_sdk/appsflyer_sdk.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:islam_app/domain/constants/app_constant.dart';
import 'package:islam_app/domain/usecase/referral_usecase.dart';

/// Finds out whether a friend's invite link brought a new install, with
/// AppsFlyer OneLink, so the friend is counted. See `docs/invite-links.md`.
///
/// AppsFlyer is started only on a new install, in its first week, until it has
/// answered once. An update from an earlier version never starts it. It is told
/// not to read the advertising ID and not to share with its partners. Only
/// what it says about the install is read (the "deferred" link), never a link
/// tapped when the app was already on the phone.
class InstallLinkUseCase {
  InstallLinkUseCase({
    ReferralUseCase? referral,
    this.key = const String.fromEnvironment('APPSFLYER_KEY'),
    this.iosAppId = appFlavor == 'dev'
        ? const String.fromEnvironment('APPSFLYER_IOS_APP_ID')
        : AppConstant.iOSAppId,
  }) : _referral = referral ?? ReferralUseCase();

  final ReferralUseCase _referral;

  /// The AppsFlyer account's key, set when the app is built. Without it,
  /// AppsFlyer is never started.
  final String key;

  /// The app's number in the App Store. The development app has its own.
  final String iosAppId;

  /// To be called once at every start. AppsFlyer is started only after
  /// [ReferralUseCase.onAppStart] has noted whether this is a new install.
  Future<void> atAppStart() async {
    await _referral.onAppStart();
    try {
      await _askWhichLink();
    } catch (_) {
      // Invitations must never stop the app from starting.
    }
  }

  Future<void> _askWhichLink() async {
    if (key.isEmpty || !_referral.awaitsInstallLink) return;
    if (defaultTargetPlatform == TargetPlatform.iOS && iosAppId.isEmpty) return;

    final AppsflyerSdk sdk = AppsflyerSdk(
      AppsFlyerOptions(
        afDevKey: key,
        appId: iosAppId,
        disableAdvertisingIdentifier: true,
        disableCollectASA: true,
        // Nothing is sent before the settings below are made.
        manualStart: true,
      ),
    );
    sdk.onInstallConversionData(
      (dynamic answer) => unawaited(_answered(sdk, answer)),
    );
    await sdk.initSdk(registerConversionDataCallback: true);
    sdk.setDisableAdvertisingIdentifiers(true);
    sdk.setDisableNetworkData(true);
    sdk.setSharingFilterForPartners(['all']);
    sdk.startSDK();
  }

  Future<void> _answered(AppsflyerSdk sdk, Object? answer) async {
    try {
      // No good answer: asked again at a later start, in the first week. An
      // answer after the first one changes nothing.
      if (answer is! Map || answer['status'] != 'success') return;
      if (!_referral.awaitsInstallLink) return;
      Object? data = answer['payload'] ?? answer['data'];
      if (data is String) data = jsonDecode(data);
      if (data is! Map) return;

      final String? code = _friendCode(data);
      if (code != null) await _referral.codeArrived(code);
      await _referral.closeInstall();
      sdk.stop(true);
    } catch (_) {
      // Nothing waits for this, and the user sees nothing.
    }
  }

  /// The code in the link that brought the install, or null.
  static String? _friendCode(Map<dynamic, dynamic> data) {
    // "Organic" means that no link brought the install.
    if (data['af_status'] != 'Non-organic') return null;
    // OneLink's own field for a link's value, then `?c=` as the server writes
    // it today, which AppsFlyer reads as the campaign's name.
    for (final String name in const ['deep_link_value', 'c', 'campaign']) {
      final Object? value = data[name];
      if (value is! String) continue;
      final String? code = ReferralUseCase.codeIn(value);
      if (code != null) return code;
    }
    return null;
  }
}
