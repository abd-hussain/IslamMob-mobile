import 'dart:io';

import 'package:advertisments_manager/advertisments_manager.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// Enum representing different banner ad sizes available for AdMob.
enum AdsBannerSize {
  /// Standard banner size (320x50).
  banner,

  /// Full banner size (468x60). Too wide for phones.
  fullBanner,

  /// Large banner size (320x100).
  largeBanner,

  /// Leaderboard banner size (728x90).
  leaderboard,

  /// Medium rectangle banner size (300x250).
  mediumRectangle,
}

/// A widget that displays an AdMob banner advertisement.
///
/// This widget automatically loads and displays a banner ad using Google AdMob.
/// It supports different banner sizes and includes vertical padding customization.
/// The banner is only displayed when the ad is successfully loaded: until then,
/// when it fails, and where there is no AdMob (web and computers), it takes no
/// space at all.
///
/// Never put it on a worship screen, such as the Quran or the prayer times.
class AddMobBanner extends StatefulWidget {
  /// Tests set this to show a stand-in for a loaded ad, because a real one
  /// can't load on a computer. Set it back to null after each test.
  @visibleForTesting
  static WidgetBuilder? debugAdBuilder;

  /// Tests set this to `android` or `ios` to ask for ads as a phone would.
  /// Set it back to null after each test.
  @visibleForTesting
  static String? debugPlatform;

  /// The size of the banner ad to display.
  final AdsBannerSize size;

  /// The vertical padding around the banner ad.
  final double verticalPadding;

  /// Creates an [AddMobBanner] with the specified [size] and [verticalPadding].
  const AddMobBanner({
    super.key,
    this.size = AdsBannerSize.banner,
    this.verticalPadding = 8,
  });

  @override
  State<AddMobBanner> createState() => _AddMobBannerState();
}

class _AddMobBannerState extends State<AddMobBanner> {
  BannerAd? _bannerAd;
  bool _isBannerAdReady = false;

  /// `android` or `ios`, or null where there is no AdMob.
  String? get _platform {
    if (AddMobBanner.debugPlatform != null) return AddMobBanner.debugPlatform;
    if (kIsWeb) return null;
    if (Platform.isAndroid) return 'android';
    if (Platform.isIOS) return 'ios';
    return null;
  }

  @override
  void initState() {
    super.initState();
    final String? platform = _platform;
    if (platform != null && AdvertismentsBase.adsAllowed) {
      _initializeBannerAd(platform);
    }
  }

  void _initializeBannerAd(String platform) {
    _bannerAd = BannerAd(
      adUnitId: AdHelper.adUnitId('banner', platform)!,
      request: const AdRequest(),
      size: _bannerSize(widget.size),
      listener: BannerAdListener(
        onAdLoaded: (_) => _onAdLoaded(),
        onAdFailedToLoad: _onAdFailedToLoad,
      ),
    )..load();
  }

  AdSize _bannerSize(AdsBannerSize size) {
    switch (size) {
      case AdsBannerSize.banner:
        return AdSize.banner;
      case AdsBannerSize.fullBanner:
        return AdSize.fullBanner;
      case AdsBannerSize.largeBanner:
        return AdSize.largeBanner;
      case AdsBannerSize.leaderboard:
        return AdSize.leaderboard;
      case AdsBannerSize.mediumRectangle:
        return AdSize.mediumRectangle;
    }
  }

  void _onAdLoaded() {
    if (!mounted) return;
    setState(() {
      _isBannerAdReady = true;
    });
  }

  void _onAdFailedToLoad(Ad ad, LoadAdError error) {
    debugPrint('Failed to load banner ad: ${error.message}');
    // A later refresh failed: the ad on screen stays. Disposing it here would
    // leave a blank box in its place.
    if (_isBannerAdReady) return;
    ad.dispose();
    _bannerAd = null;
  }

  @override
  void dispose() {
    _bannerAd?.dispose();
    super.dispose();
  }

  Widget? _loadedAd(BuildContext context) {
    final Widget? standIn = AddMobBanner.debugAdBuilder?.call(context);
    if (standIn != null) return standIn;
    final BannerAd? ad = _bannerAd;
    if (ad == null || !_isBannerAdReady) return null;
    return SizedBox(
      width: ad.size.width.toDouble(),
      height: ad.size.height.toDouble(),
      child: AdWidget(ad: ad),
    );
  }

  @override
  Widget build(BuildContext context) {
    final Widget? ad = _loadedAd(context);
    if (ad == null) return const SizedBox();
    return Padding(
      padding: EdgeInsets.symmetric(vertical: widget.verticalPadding),
      child: Align(alignment: Alignment.topCenter, child: ad),
    );
  }
}
