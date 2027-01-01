import 'dart:async';

import 'package:flutter/material.dart';
import 'package:islam_app/domain/extensions/share_origin.dart';
import 'package:islam_app/domain/model/profile_options.dart';
import 'package:islam_app/domain/usecase/invite_friend_usecase.dart';
import 'package:islam_app/domain/usecase/referral_usecase.dart';
import 'package:islam_app/l10n/gen/app_localizations.dart';
import 'package:islam_app/presentation/settings_tab/widgets/collection_list_option.dart';

/// The "Invite a friend" row, used by Settings and About us.
///
/// It stands on its own card, so the share sheet opens from the row that was
/// tapped.
class InviteFriendOption extends StatefulWidget {
  const InviteFriendOption({super.key, this.row, this.referral});

  /// Draws the row for a screen with another look. Null is the Settings row.
  final Widget Function(IconData icon, String title, VoidCallback onTap)? row;

  /// Where the user's own invite link comes from. Tests give their own.
  final ReferralUseCase? referral;

  @override
  State<InviteFriendOption> createState() => _InviteFriendOptionState();
}

class _InviteFriendOptionState extends State<InviteFriendOption> {
  ReferralUseCase get _referral => widget.referral ?? ReferralUseCase();

  @override
  void initState() {
    super.initState();
    // Asked when the row shows, so the link is saved before it is tapped.
    unawaited(_referral.myInvite());
  }

  @override
  Widget build(BuildContext context) {
    final localize = IslamMobLocalizations.of(context);
    const IconData icon = Icons.person_add_alt_1;

    return Builder(
      builder: (rowContext) {
        void share() => InviteFriendUsecase.share(
          subject: localize.shareMessageTitle,
          origin: rowContext.shareOrigin,
          invite: _referral.myInvite(),
        );

        return widget.row?.call(icon, localize.inviteAFriend, share) ??
            CollectionListOptionView(
              listOfOptions: [
                ProfileOptions(
                  icon: icon,
                  name: localize.inviteAFriend,
                  onTap: share,
                ),
              ],
            );
      },
    );
  }
}
