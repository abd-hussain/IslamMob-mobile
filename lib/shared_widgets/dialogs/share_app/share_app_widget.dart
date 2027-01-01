import 'dart:math' as math;

import 'package:firebase_manager/firebase_manager.dart';
import 'package:flutter/material.dart';
import 'package:islam_app/domain/extensions/share_origin.dart';
import 'package:islam_app/domain/usecase/invite_friend_usecase.dart';
import 'package:islam_app/domain/usecase/referral_usecase.dart';
import 'package:islam_app/l10n/gen/app_localizations.dart';
import 'package:islam_app/my_app/islam_mob_app/routes.dart';
import 'package:islam_app/shared_widgets/custom_text.dart';
import 'package:islam_app/shared_widgets/my_invite_link.dart';

/// A dialog widget that provides options for sharing the application.
///
/// This widget displays a dialog with multiple sharing options including:
/// - Share by contact (navigates to contacts screen)
/// - Share on social media (uses the device's share functionality)
/// - Cancel option to dismiss the dialog
///
/// The dialog includes a title, descriptive message, illustration image,
/// and styled action buttons for each sharing method.
class ShareAppDialogWidget extends StatefulWidget {
  /// Creates a [ShareAppDialogWidget].
  ///
  /// The [key] parameter is optional and can be used to control how one widget
  /// replaces another widget in the tree.
  const ShareAppDialogWidget({super.key, this.referral});

  /// Where the user's own invite link comes from. Tests give their own.
  final ReferralUseCase? referral;

  @override
  State<ShareAppDialogWidget> createState() => _ShareAppDialogWidgetState();
}

class _ShareAppDialogWidgetState extends State<ShareAppDialogWidget> {
  /// Asked when the pop-up opens, so sharing hardly waits.
  late final Future<ReferralInvite?> _invite;

  @override
  void initState() {
    super.initState();
    _invite = (widget.referral ?? ReferralUseCase()).myInvite();
  }

  @override
  Widget build(BuildContext context) {
    final localize = IslamMobLocalizations.of(context);

    // Scrolls, so the whole hadith fits on small phones and with large text.
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 14),
            Padding(
              padding: const EdgeInsets.only(left: 20, right: 20, bottom: 16),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  CustomText(
                    maxLines: null,
                    textAlign: TextAlign.center,
                    title: localize.sharepopuptitle,
                    color: const Color(0xff191C1F),
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                  // Smaller on short phones, to keep the buttons in reach.
                  Image.asset(
                    'assets/images/share_popoup.png',
                    height: math.min(
                      250,
                      MediaQuery.sizeOf(context).height * 0.22,
                    ),
                  ),
                  const SizedBox(height: 15),
                  CustomText(
                    maxLines: null,
                    textAlign: TextAlign.center,
                    title: localize.sharepopupmessage,
                    fontSize: 18,
                    color: const Color(0xff191C1F),
                  ),
                  MyReferralLink(
                    invite: _invite,
                    padding: const EdgeInsets.only(top: 16),
                  ),
                  const SizedBox(height: 16),
                  Material(
                    borderRadius: BorderRadius.circular(5),
                    color: const Color(0xff008480),
                    child: InkWell(
                      onTap: () async {
                        Navigator.of(context, rootNavigator: true).pop();
                        await Navigator.of(
                          context,
                        ).pushNamed(RoutesConstants.contactsScreen);
                      },
                      child: Padding(
                        padding: const EdgeInsets.only(top: 14, bottom: 14),
                        child: Container(
                          alignment: Alignment.center,
                          child: CustomText(
                            title: localize.shareByContact,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Builder(
                    builder: (buttonContext) => Material(
                      borderRadius: BorderRadius.circular(5),
                      color: const Color(0xff008480),
                      child: InkWell(
                        onTap: () async {
                          final origin = buttonContext.shareOrigin;
                          Navigator.of(context, rootNavigator: true).pop();
                          await InviteFriendUsecase.share(
                            subject: localize.shareMessageTitle,
                            origin: origin,
                            invite: _invite,
                          );
                        },
                        child: Padding(
                          padding: const EdgeInsets.only(top: 14, bottom: 14),
                          child: Container(
                            alignment: Alignment.center,
                            child: CustomText(
                              title: localize.shareOnSocialMedia,
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  InkWell(
                    onTap: () {
                      FirebaseAnalyticsRepository.logEvent(
                        name: "DismissShareDialog",
                      );
                      Navigator.of(context, rootNavigator: true).pop();
                    },
                    child: Container(
                      alignment: Alignment.center,
                      child: CustomText(
                        title: localize.cancel,
                        color: const Color(0xff444444),
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
