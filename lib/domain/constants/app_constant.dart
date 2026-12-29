/// A class containing application-wide constants for the Islam Mob app.
///
/// This class provides centralized access to important app constants including:
/// - App identification and branding information
/// - Web view navigation parameter keys
/// - Platform-specific app store links and identifiers
/// - External URL references for app distribution
///
/// All constants are static and immutable, ensuring consistent values
/// throughout the application lifecycle.
class AppConstant {
  /// The official name of the Islam Mob application.
  ///
  /// This constant is used for display purposes in UI elements,
  /// notifications, and anywhere the app name needs to be shown.
  static const String appName = 'Islam Mob';

  /// Parameter key for passing web view URLs through navigation arguments.
  ///
  /// Used when navigating to web view screens to specify which URL
  /// should be loaded in the web view component.
  static const String webViewPageUrl = 'webViewPageUrl';

  /// Parameter key for passing page titles through navigation arguments.
  ///
  /// Used when navigating to web view screens to specify the title
  /// that should be displayed in the app bar or page header.
  static const String pageTitle = 'pageTitle';

  /// Plain link to the app on Google Play, for everything that is not an
  /// invitation, such as sharing from Hisn al-Muslim.
  ///
  /// Never add a campaign label here: use [androidInviteLink].
  static const String androidAppLink =
      'https://play.google.com/store/apps/details?id=com.islammob.app';

  /// Plain link to the app on the Apple App Store, for everything that is not
  /// an invitation.
  ///
  /// Never add a campaign link here: use [iOSInviteLink].
  static const String iOSAppLink = 'https://apps.apple.com/app/id6670502375';

  /// The Google Play link sent when a user invites somebody to the app.
  ///
  /// A campaign label goes here, so store visits from invitations can be
  /// counted. It must be one fixed value, the same for every user. It has no
  /// label yet.
  static const String androidInviteLink = androidAppLink;

  /// The App Store link sent when a user invites somebody to the app.
  ///
  /// Replace the value with the campaign link created in App Store Connect,
  /// exactly as Apple gives it. Until then it is the plain link.
  static const String iOSInviteLink = iOSAppLink;

  /// The unique App Store identifier for the iOS version of Islam Mob.
  ///
  /// This ID is used for:
  /// - App Store API calls and integrations
  /// - Analytics and tracking services
  /// - In-app review and rating prompts
  /// - App Store Connect integrations
  static const iOSAppId = '6670502375';

  /// The unique package identifier for the Android version of Islam Mob.
  ///
  /// This package name is used for:
  /// - Google Play Store API calls and integrations
  /// - Analytics and tracking services
  /// - In-app review and rating prompts
  /// - Google Play Console integrations
  /// - Deep linking and app identification
  static const androidAppId = 'com.islammob.app';
}
