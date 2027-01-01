import 'package:flutter/material.dart';
import 'package:islam_app/domain/usecase/timing_usecase.dart';
import 'package:islam_app/my_app/locator.dart';
import 'package:islam_app/presentation/pray_timing_tab/widgets/salah_timing_view/salah_timing_view.dart';
import 'package:islam_app/shared_widgets/hijri_calendar_label.dart';

/// The days of prayer times, with the notes on their Hijri date above them, so
/// the notes are read without scrolling.
class SalahTimingWithHijriNotes extends StatefulWidget {
  const SalahTimingWithHijriNotes({super.key});

  @override
  State<SalahTimingWithHijriNotes> createState() =>
      _SalahTimingWithHijriNotesState();
}

class _SalahTimingWithHijriNotesState extends State<SalahTimingWithHijriNotes> {
  static const _color = Color(0xff444444);

  /// The day on screen, counted from today. A listener, so that a swipe
  /// rebuilds the notes and not the days.
  final _dayOffset = ValueNotifier<int>(0);

  @override
  void dispose() {
    _dayOffset.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final timing = locator<TimingUseCase>();
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            children: [
              const HijriNightNote(color: _color),
              ValueListenableBuilder<int>(
                valueListenable: _dayOffset,
                builder: (context, dayOffset, _) => HijriMonthStartNote.forDays([
                  timing.getHijriDateWithDayOffset(dayOffset: 0),
                  timing.getHijriDateWithDayOffset(dayOffset: dayOffset),
                ], color: _color),
              ),
            ],
          ),
        ),
        SalahTimingView(
          onDayChanged: (index) =>
              _dayOffset.value = index - SalahTimingView.todayIndex,
        ),
      ],
    );
  }
}
