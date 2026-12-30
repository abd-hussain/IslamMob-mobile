import 'package:flutter/material.dart';
import 'package:islam_app/domain/model/hajj_omrah_data.dart';
import 'package:islam_app/l10n/gen/app_localizations.dart';
import 'package:islam_app/my_app/islam_mob_app/routes.dart';
import 'package:islam_app/shared_widgets/custom_text.dart';

/// The bar under a guide page that leads to the step before and the step after.
///
/// The last Umrah step leads back to the Umrah list.
class HajjOmrahStepBar extends StatelessWidget {
  /// The pages that follow one another.
  final List<HajjOmrahData> steps;

  /// Where the open page stands in [steps].
  final int index;

  /// Whether these are the Umrah steps.
  final bool isOmrah;

  /// Whether the guide is read in a right-to-left language.
  final bool isRtlLanguage;

  const HajjOmrahStepBar({
    super.key,
    required this.steps,
    required this.index,
    required this.isOmrah,
    required this.isRtlLanguage,
  });

  String _name(HajjOmrahData data) =>
      isRtlLanguage ? data.title.ar : data.title.en;

  /// Takes the place of the open page, so Back still returns to the list.
  void _open(BuildContext context, HajjOmrahData data) {
    Navigator.pushReplacementNamed(
      context,
      RoutesConstants.hajjOmrahDetailsScreen,
      arguments: {
        'data': data,
        'isRtlLanguage': isRtlLanguage,
        'steps': steps,
        'isOmrah': isOmrah,
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final localizations = IslamMobLocalizations.of(context);
    final previous = index > 0 ? steps[index - 1] : null;
    final next = index < steps.length - 1 ? steps[index + 1] : null;

    Widget forward = const SizedBox.shrink();
    if (next != null) {
      forward = _StepButton(
        label: localizations.hajjOmrahNextStep,
        name: _name(next),
        isForward: true,
        onTap: () => _open(context, next),
      );
    } else if (isOmrah) {
      forward = _StepButton(
        label: localizations.hajjOmrahBackTo,
        name: localizations.omrahTitle,
        isForward: true,
        onTap: () => Navigator.pop(context),
      );
    }

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: previous == null
                    ? const SizedBox.shrink()
                    : _StepButton(
                        label: localizations.hajjOmrahPreviousStep,
                        name: _name(previous),
                        isForward: false,
                        onTap: () => _open(context, previous),
                      ),
              ),
              const SizedBox(width: 8),
              Expanded(child: forward),
            ],
          ),
        ),
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  final String label;
  final String name;
  final bool isForward;
  final VoidCallback onTap;

  const _StepButton({
    required this.label,
    required this.name,
    required this.isForward,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = isForward ? Colors.white : const Color(0xff292929);
    // Both arrows turn by themselves in right-to-left languages.
    final arrow = Icon(
      isForward ? Icons.arrow_forward_ios : Icons.arrow_back_ios,
      size: 16,
      color: color,
    );

    return MergeSemantics(
      child: Semantics(
        button: true,
        child: Material(
          color: isForward ? const Color(0xff292929) : Colors.white,
          borderRadius: BorderRadius.circular(10),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                children: [
                  if (!isForward) ...[arrow, const SizedBox(width: 8)],
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CustomText(
                          title: label,
                          fontSize: 14,
                          maxLines: null,
                          color: color,
                        ),
                        CustomText(
                          title: name,
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          maxLines: null,
                          color: color,
                        ),
                      ],
                    ),
                  ),
                  if (isForward) ...[const SizedBox(width: 8), arrow],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
