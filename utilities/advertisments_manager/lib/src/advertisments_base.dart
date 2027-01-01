import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// Base class for managing Google Mobile Ads functionality.
///
/// This class provides static methods for initializing and configuring
/// Google Mobile Ads in the application.
class AdvertismentsBase {
  static bool _adsAllowed = false;

  /// Whether ads may be asked for: only once the content rating is set.
  static bool get adsAllowed => _adsAllowed;

  /// Allows only ads rated for everyone (G, the strictest rating AdMob has),
  /// then starts Google Mobile Ads when there is internet.
  ///
  /// If the rating can't be set, the app shows no ads at all. A problem with
  /// ads is logged and never stops or delays the app's opening.
  static Future<void> initializeMobileAds({required bool hasInternet}) async {
    _adsAllowed = false;
    try {
      // Set without internet too: a banner shown later, when the internet is
      // back, starts the ads SDK by itself and must already carry the rating.
      await MobileAds.instance.updateRequestConfiguration(
        RequestConfiguration(
          maxAdContentRating: MaxAdContentRating.g,
          testDeviceIds: ['33BE2250B43518CCDA7DE426D04EE231'],
        ),
      );
    } catch (error) {
      debugPrint('No ads, their content rating could not be set: $error');
      return;
    }
    _adsAllowed = true;
    // Not awaited: the SDK can take seconds on a slow network.
    if (hasInternet) {
      unawaited(
        MobileAds.instance.initialize().then<void>(
          (_) {},
          onError: (Object error) => debugPrint('Failed to start ads: $error'),
        ),
      );
    }
  }
}
