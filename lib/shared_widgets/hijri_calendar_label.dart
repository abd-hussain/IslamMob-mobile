import 'package:flutter/material.dart';
import 'package:hijri/hijri_calendar.dart';
import 'package:islam_app/l10n/gen/app_localizations.dart';
import 'package:islam_app/shared_widgets/custom_text.dart';

/// The name of the calendar the app's Hijri dates come from. It goes wherever a
/// Hijri date is shown.
class HijriCalendarLabel extends StatelessWidget {
  final double fontSize;
  final Color color;
  final TextAlign textAlign;

  /// Says that only the Hijri dates follow the calendar, for a screen that also
  /// shows prayer times of another method.
  final bool datesOnly;

  const HijriCalendarLabel({
    super.key,
    required this.fontSize,
    this.color = Colors.white,
    this.textAlign = TextAlign.start,
    this.datesOnly = false,
  });

  @override
  Widget build(BuildContext context) {
    final localizations = IslamMobLocalizations.of(context);
    return CustomText(
      title: datesOnly
          ? localizations.hijriDatesFollowUmmAlQura
          : localizations.ummAlQuraCalendar,
      fontSize: fontSize,
      color: color,
      textAlign: textAlign,
      // Wraps in a narrow column rather than being cut off.
      maxLines: 6,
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

/// Says that a month's first day is calculated, where the screen shows a month
/// whose first day decides fasting, Eid or Hajj: Ramadan, Shawwal and Dhu
/// al-Hijjah.
///
/// Shows nothing in a language that has no reviewed wording for it.
class HijriMonthStartNote extends StatelessWidget {
  static const _months = {9, 10, 12};

  final bool _show;
  final Color color;

  /// For a screen that shows the whole Hijri month [month], 1 to 12.
  HijriMonthStartNote.forMonth(
    int month, {
    super.key,
    this.color = Colors.white,
  }) : _show = _months.contains(month);

  /// For a screen that shows single days: from the 29th of the month before
  /// one of the three months until that month ends.
  HijriMonthStartNote.forDays(
    List<HijriCalendar> days, {
    super.key,
    this.color = Colors.white,
  }) : _show = days.any(
         (day) =>
             _months.contains(day.hMonth) ||
             (day.hDay >= 29 && _months.contains(day.hMonth % 12 + 1)),
       );

  @override
  Widget build(BuildContext context) => _show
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
