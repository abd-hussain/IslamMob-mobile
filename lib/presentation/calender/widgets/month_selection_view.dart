import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:islam_app/domain/usecase/hijri_usecase.dart';
import 'package:islam_app/l10n/gen/app_localizations.dart';
import 'package:islam_app/presentation/calender/bloc/calender_bloc.dart';
import 'package:islam_app/shared_widgets/custom_text.dart';
import 'package:islam_app/shared_widgets/hijri_calendar_label.dart';

/// Widget for selecting and navigating between Islamic calendar months.
///
/// Shows the Hijri month and year on screen, with an arrow to the month before
/// and one to the month after. In Arabic the row and the arrows are mirrored,
/// so the month before is on the right. An arrow is off at the first and last
/// month the Hijri table holds.
class MonthSelectionView extends StatelessWidget {
  /// Creates a [MonthSelectionView] widget.
  const MonthSelectionView({super.key});

  static const Color _color = Color(0xff444444);

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        color: Colors.grey[400],
      ),
      child: BlocBuilder<CalenderBloc, CalenderState>(
        buildWhen: (previous, current) =>
            previous.year != current.year || previous.month != current.month,
        builder: (context, state) {
          // The arrows' spoken names, in the app's language.
          final material = MaterialLocalizations.of(context);
          final month = state.month == 0
              ? ''
              : HijriUsecase.localizedMonthName(
                  IslamMobLocalizations.of(context),
                  state.month,
                );
          return Row(
            children: [
              IconButton(
                tooltip: material.previousMonthTooltip,
                iconSize: 15,
                color: _color,
                icon: const Icon(Icons.arrow_back_ios),
                onPressed: state.hasPreviousMonth
                    ? () => context.read<CalenderBloc>().add(
                        const CalenderEvent.previousMonth(),
                      )
                    : null,
              ),
              SizedBox(
                width: 150,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CustomText(
                      title: month.isEmpty ? '' : '$month ${state.year}',
                      fontSize: 14,
                      color: _color,
                      fontWeight: FontWeight.bold,
                      textAlign: TextAlign.center,
                      // A long month name and its year go to more lines.
                      maxLines: 3,
                    ),
                    const HijriCalendarLabel(
                      fontSize: 10,
                      color: _color,
                      textAlign: TextAlign.center,
                      datesOnly: true,
                    ),
                    HijriMonthStartNote.forMonth(state.month, color: _color),
                  ],
                ),
              ),
              IconButton(
                tooltip: material.nextMonthTooltip,
                iconSize: 15,
                color: _color,
                icon: const Icon(Icons.arrow_forward_ios),
                onPressed: state.hasNextMonth
                    ? () => context.read<CalenderBloc>().add(
                        const CalenderEvent.nextMonth(),
                      )
                    : null,
              ),
            ],
          );
        },
      ),
    );
  }
}
