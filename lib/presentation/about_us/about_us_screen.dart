import 'package:firebase_manager/firebase_manager.dart';
import 'package:flutter/material.dart';
import 'package:islam_app/domain/usecase/application_version_usecase.dart';
import 'package:islam_app/l10n/gen/app_localizations.dart';
import 'package:islam_app/my_app/islam_mob_app/routes.dart';
import 'package:islam_app/my_app/locator.dart';
import 'package:islam_app/presentation/about_us/widgets/about_mark.dart';
import 'package:islam_app/presentation/about_us/widgets/about_page.dart';
import 'package:islam_app/presentation/settings_tab/widgets/invite_friend_option.dart';

/// «من نحن»: what the app is, inviting a friend, the privacy policy, the
/// terms and the version. It has no ads.
class AboutUsScreen extends StatelessWidget {
  const AboutUsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    FirebaseAnalyticsRepository.logEvent(name: "AboutUsScreen");
    final localize = IslamMobLocalizations.of(context);

    return AboutPage(
      title: localize.aboutus,
      tealBar: true,
      body: CustomScrollView(
        slivers: [
          const SliverToBoxAdapter(child: _Header()),
          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: SliverList.list(
              children: [
                const _Description(),
                const SizedBox(height: 12),
                InviteFriendOption(
                  row: (icon, title, onTap) => AboutCard(
                    child: AboutRow(icon: icon, title: title, onTap: onTap),
                  ),
                ),
                const SizedBox(height: 12),
                const _LegalRows(),
              ],
            ),
          ),
          // At the bottom of the screen, or after a page longer than it.
          const SliverFillRemaining(
            hasScrollBody: false,
            child: Align(
              alignment: Alignment.bottomCenter,
              child: _Version(),
            ),
          ),
        ],
      ),
    );
  }
}

/// The coloured top: the logo and the name.
class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    final localize = IslamMobLocalizations.of(context);
    final AboutColors look = AboutColors.of(context);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: look.teal,
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(24)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        child: Column(
          children: [
            AboutMark(color: look.onTeal),
            const SizedBox(height: 12),
            Text(
              localize.appName,
              textAlign: TextAlign.center,
              style: AboutColors.text(
                28,
                look.onTeal,
                weight: FontWeight.w700,
                height: 1.5,
              ),
            ),
            Text(
              localize.appshortdesc,
              textAlign: TextAlign.center,
              style: AboutColors.text(16, look.tealSoft, height: 1.5),
            ),
          ],
        ),
      ),
    );
  }
}

/// What the app is and what it does.
class _Description extends StatelessWidget {
  const _Description();

  @override
  Widget build(BuildContext context) {
    final localize = IslamMobLocalizations.of(context);
    final TextStyle style = AboutColors.text(16, AboutColors.of(context).ink);

    return AboutCard(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(localize.appmaindesc, style: style),
            const SizedBox(height: 12),
            for (final String line in [
              localize.about1,
              localize.about2,
              localize.about3,
              localize.about5,
              localize.about6,
            ])
              Text(line, style: style),
            const SizedBox(height: 12),
            Text(localize.appmaindesc2, style: style),
          ],
        ),
      ),
    );
  }
}

class _LegalRows extends StatelessWidget {
  const _LegalRows();

  @override
  Widget build(BuildContext context) {
    final localize = IslamMobLocalizations.of(context);
    final navigator = Navigator.of(context, rootNavigator: true);

    return AboutCard(
      child: Column(
        children: [
          AboutRow(
            icon: Icons.privacy_tip_outlined,
            title: localize.privacypolicy,
            onTap: () =>
                navigator.pushNamed(RoutesConstants.privacyPolicyScreen),
          ),
          // Starts under the words, after the icon.
          Divider(
            height: 1,
            thickness: 1,
            indent: 54,
            endIndent: 16,
            color: AboutColors.of(context).line,
          ),
          AboutRow(
            icon: Icons.description_outlined,
            title: localize.termsandconditions,
            onTap: () =>
                navigator.pushNamed(RoutesConstants.termsConditionScreen),
          ),
        ],
      ),
    );
  }
}

/// The version, read from the app, and the copyright line.
class _Version extends StatelessWidget {
  const _Version();

  @override
  Widget build(BuildContext context) {
    final localize = IslamMobLocalizations.of(context);
    final Color color = AboutColors.of(context).muted;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FutureBuilder<String>(
            future: locator<ApplicationVersionUsecase>()
                .getApplicationVersion(),
            builder: (context, snapshot) => Text(
              // Empty while it is read, and if it can't be.
              snapshot.hasData ? "${localize.version} ${snapshot.data}" : "",
              textAlign: TextAlign.center,
              style: AboutColors.text(14, color),
            ),
          ),
          Text(
            localize.rightsreserved,
            textAlign: TextAlign.center,
            style: AboutColors.text(13, color),
          ),
        ],
      ),
    );
  }
}
