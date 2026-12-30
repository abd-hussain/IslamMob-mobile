import 'package:flutter/material.dart';
import 'package:islam_app/domain/extensions/share_origin.dart';
import 'package:islam_app/domain/model/profile_options.dart';
import 'package:islam_app/domain/usecase/invite_friend_usecase.dart';
import 'package:islam_app/l10n/gen/app_localizations.dart';
import 'package:islam_app/presentation/settings_tab/widgets/collection_list_option.dart';

/// The "Invite a friend" row, used by Settings and About us.
///
/// It stands on its own card, so the share sheet opens from the row that was
/// tapped.
class InviteFriendOption extends StatelessWidget {
  const InviteFriendOption({super.key});

  @override
  Widget build(BuildContext context) {
    final localize = IslamMobLocalizations.of(context);

    return Builder(
      builder: (rowContext) => CollectionListOptionView(
        listOfOptions: [
          ProfileOptions(
            icon: Icons.person_add_alt_1,
            name: localize.inviteAFriend,
            onTap: () => InviteFriendUsecase.share(
              subject: localize.shareMessageTitle,
              origin: rowContext.shareOrigin,
            ),
          ),
        ],
      ),
    );
  }
}
