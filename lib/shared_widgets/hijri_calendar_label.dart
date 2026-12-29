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

/// Says that the Islamic day starts at sunset, while the app's date changes at
/// midnight. It goes where today's Hijri date is shown.
///
/// Shows nothing in a language that has no reviewed wording for it.
class HijriNightNote extends StatelessWidget {
  final Color color;

  const HijriNightNote({super.key, this.color = Colors.white});

  @override
  Widget build(BuildContext context) => _HijriNote(
    text: IslamMobLocalizations.of(context).hijriNightNote,
    color: color,
  );
}

/// Says that a month's first day is calculated, in the months whose first day
/// decides fasting, Eid or Hajj: Ramadan, Shawwal and Dhu al-Hijjah.
///
/// Shows nothing in a language that has no reviewed wording for it.
class HijriMonthStartNote extends StatelessWidget {
  static const _months = {9, 10, 12};

  /// The Hijri month on screen, 1 to 12.
  final int month;

  final Color color;

  const HijriMonthStartNote({
    super.key,
    required this.month,
    this.color = Colors.white,
  });

  @override
  Widget build(BuildContext context) => _months.contains(month)
      ? _HijriNote(
          text: IslamMobLocalizations.of(context).hijriMonthStartNote,
          color: color,
        )
      : const SizedBox.shrink();
}

class _HijriNote extends StatelessWidget {
  final String text;
  final Color color;

  const _HijriNote({required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    if (text.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: CustomText(
        title: text,
        fontSize: 10,
        color: color,
        textAlign: TextAlign.center,
        // A note that is cut off can say the opposite of what is meant.
        maxLines: 6,
      ),
    );
  }
}
