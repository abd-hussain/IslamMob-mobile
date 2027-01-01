import 'package:flutter/material.dart';
import 'package:islam_app/domain/usecase/referral_usecase.dart';
import 'package:islam_app/l10n/gen/app_localizations.dart';
import 'package:islam_app/shared_widgets/custom_text.dart';

/// The user's own invite link, once there is one. It takes no space until then,
/// also without internet or while the server has no invitation page.
class MyReferralLink extends StatelessWidget {
  const MyReferralLink({
    super.key,
    required this.invite,
    this.padding = EdgeInsets.zero,
  });

  /// Asked once, when the screen opens.
  final Future<ReferralInvite?> invite;

  /// Around the link, only when it shows.
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<ReferralInvite?>(
      future: invite,
      builder: (context, snapshot) {
        final String? link = snapshot.data?.link;
        if (link == null) return const SizedBox.shrink();

        return Padding(
          padding: padding,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CustomText(
                title: IslamMobLocalizations.of(context).your_invite_link,
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: const Color(0xff292929),
                maxLines: null,
                textAlign: TextAlign.center,
              ),
              // Can be selected and copied. A link reads left to right.
              SelectableText(
                link,
                textDirection: TextDirection.ltr,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 14, color: Color(0xff008480)),
              ),
            ],
          ),
        );
      },
    );
  }
}
