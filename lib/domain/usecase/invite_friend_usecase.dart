import 'dart:ui';

import 'package:islam_app/domain/constants/app_constant.dart';
import 'package:islam_app/l10n/gen/app_localizations.dart';
import 'package:share_plus/share_plus.dart';

/// The invitation a user sends to a friend from their own phone.
///
/// It only opens the phone's share sheet, where the user picks the app and the
/// person. It reads no contacts and sends nothing to any server.
class InviteFriendUsecase {
  /// Arabic first, then English, whatever the app's language is: the friend may
  /// read the other one. The links come last, once.
  static String message() {
    final arabic = lookupIslamMobLocalizations(const Locale('ar'));
    final english = lookupIslamMobLocalizations(const Locale('en'));

    return '${arabic.shareMessageBody}\n\n'
        '${english.shareMessageBody}\n\n'
        'Android: ${AppConstant.androidInviteLink}\n'
        'iOS: ${AppConstant.iOSInviteLink}';
  }

  /// Opens the share sheet. [subject] is used by apps that have one, such as
  /// email. [origin] is where the tapped button is: see `ShareOrigin`.
  static Future<void> share({required String subject, Rect? origin}) async {
    await Share.share(
      message(),
      subject: subject,
      sharePositionOrigin: origin,
    );
  }
}
