import 'package:flutter/material.dart';
import 'package:islam_app/l10n/gen/app_localizations.dart';
import 'package:islam_app/shared_widgets/custom_text.dart';

/// The name of the calendar the app's Hijri dates come from. It goes wherever a
/// Hijri date is shown.
class HijriCalendarLabel extends StatelessWidget {
  final double fontSize;
  final Color color;
  final TextAlign textAlign;

  const HijriCalendarLabel({
    super.key,
    required this.fontSize,
    this.color = Colors.white,
    this.textAlign = TextAlign.start,
  });

  @override
  Widget build(BuildContext context) {
    return CustomText(
      title: IslamMobLocalizations.of(context).ummAlQuraCalendar,
      fontSize: fontSize,
      color: color,
      textAlign: textAlign,
      // Wraps in a narrow column rather than being cut off.
      maxLines: 3,
    );
  }
}
