import 'package:firebase_manager/firebase_manager.dart';
import 'package:flutter/material.dart';
import 'package:islam_app/l10n/gen/app_localizations.dart';
import 'package:islam_app/presentation/about_us/widgets/section_view.dart';

/// The terms and conditions for using the app.
class TermsConditionScreen extends StatelessWidget {
  const TermsConditionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    FirebaseAnalyticsRepository.logEvent(name: "TermsConditionScreen");
    final localize = IslamMobLocalizations.of(context);

    return LegalPage(
      title: localize.termsandconditions,
      sections: [
        LegalSection(localize.termstitle1, [localize.termsdesc1]),
        LegalSection(localize.termstitle2, [localize.termsdesc2]),
        LegalSection(localize.termstitle3, [
          localize.termsdesc31,
          localize.termsdesc32,
          localize.termsdesc33,
        ]),
        LegalSection(localize.termstitle4, [localize.termsdesc4]),
        LegalSection(localize.termstitle5, [localize.termsdesc5]),
        LegalSection(localize.termstitle6, [
          localize.termsdesc61,
          localize.termsdesc62,
          localize.termsdesc63,
          localize.termsdesc64,
        ]),
        LegalSection(localize.termstitle7, [localize.termsdesc7]),
        LegalSection(localize.termstitle8, [localize.termsdesc8]),
      ],
    );
  }
}
