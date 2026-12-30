import 'package:flutter/material.dart';
import 'package:islam_app/l10n/gen/app_localizations.dart';
import 'package:islam_app/presentation/quran_prints/widgets/quran_shelf_view.dart';
import 'package:islam_app/shared_widgets/custom_text.dart';

/// A widget that displays the Quran copy selection screen during onboarding.
///
/// It shows the same rows as the Mushafs screen, with a skip option for users
/// who want to proceed without selecting a copy.
class QuranCopyView extends StatelessWidget {
  /// Callback function called when the user completes copy selection or skips.
  ///
  /// This function is invoked either when the user selects and sets up a
  /// Quran copy, or when they choose to skip this step during onboarding.
  final Function() doneSelection;

  /// Creates a [QuranCopyView] widget.
  ///
  /// The [doneSelection] callback is required and will be called when
  /// the user either completes the Quran copy setup or skips this step.
  const QuranCopyView({super.key, required this.doneSelection});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(8),
      // Skip stands above the list, so it stays without internet and while the
      // list loads. The download can be done later.
      child: Column(
        children: [
          _buildSkip(context),
          Container(height: 1, color: const Color(0xffD9D9D9)),
          Expanded(
            child: QuranShelfView(
              onChosen: doneSelection,
              intro: IslamMobLocalizations.of(context).qurancopytitle,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSkip(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Align(
        alignment: AlignmentDirectional.centerEnd,
        child: OutlinedButton(
          onPressed: doneSelection,
          style: OutlinedButton.styleFrom(
            side: const BorderSide(color: Color(0xff008480)),
          ),
          child: CustomText(
            title: IslamMobLocalizations.of(context).skip,
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: const Color(0xff008480),
          ),
        ),
      ),
    );
  }
}
