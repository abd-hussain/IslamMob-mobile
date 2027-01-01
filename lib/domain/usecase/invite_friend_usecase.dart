import 'dart:ui';

import 'package:islam_app/domain/constants/app_constant.dart';
import 'package:islam_app/domain/usecase/referral_usecase.dart';
import 'package:islam_app/l10n/gen/app_localizations.dart';
import 'package:share_plus/share_plus.dart';

/// The invitation a user sends to a friend from their own phone.
///
/// It only opens the phone's share sheet, where the user picks the app and the
/// person. It reads no contacts. The one thing it may ask our server for is the
/// user's own invite link: see [ReferralUseCase].
class InviteFriendUsecase {
  /// The links of an invitation: the user's own link when there is one, else
  /// the two store links.
  static String links([ReferralInvite? invite]) =>
      invite?.link ??
      'Android: ${AppConstant.androidInviteLink}\n'
          'iOS: ${AppConstant.iOSInviteLink}';

  /// Arabic first, then English, whatever the app's language is: the friend may
  /// read the other one. The links come last, once.
  static String message([ReferralInvite? invite]) {
    final arabic = lookupIslamMobLocalizations(const Locale('ar'));
    final english = lookupIslamMobLocalizations(const Locale('en'));

    return '${arabic.shareMessageBody}\n\n'
        '${english.shareMessageBody}\n\n'
        '${links(invite)}';
  }

  /// True while a tap is still waiting for the link.
  static bool _preparing = false;

  /// Opens the share sheet. [subject] is used by apps that have one, such as
  /// email. [origin] is where the tapped button is: see `ShareOrigin`.
  ///
  /// [invite] is the link asked for by the screen. Without it, it is asked for
  /// now. A saved link comes at once: see [ReferralUseCase.myInvite].
  static Future<void> share({
    required String subject,
    Rect? origin,
    Future<ReferralInvite?>? invite,
  }) async {
    // A second tap during the wait must not open a second share sheet.
    if (_preparing) return;
    _preparing = true;
    final ReferralInvite? mine;
    try {
      mine = await (invite ?? ReferralUseCase().myInvite());
    } finally {
      _preparing = false;
    }
    await Share.share(
      message(mine),
      subject: subject,
      sharePositionOrigin: origin,
    );
  }
}
