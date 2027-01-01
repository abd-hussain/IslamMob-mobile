import 'package:firebase_manager/firebase_manager.dart';
import 'package:flutter/material.dart';
import 'package:islam_app/l10n/gen/app_localizations.dart';
import 'package:islam_app/presentation/quran_prints/widgets/quran_shelf_view.dart';
import 'package:islam_app/shared_widgets/appbar/custom_appbar.dart';

/// «المصاحف»: choose the Mushaf to read, or download another.
///
/// Returns true when the reader should open the chosen copy. It has no ads.
class QuranPrintsScreen extends StatelessWidget {
  const QuranPrintsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    FirebaseAnalyticsRepository.logEvent(name: "QuranPrintsScreen");

    return Scaffold(
      appBar: CustomAppBar(title: IslamMobLocalizations.of(context).quranprints),
      body: SafeArea(
        child: QuranShelfView(
          onChosen: () => Navigator.pop(context, true),
          onContinue: () => Navigator.pop(context, true),
        ),
      ),
    );
  }
}
