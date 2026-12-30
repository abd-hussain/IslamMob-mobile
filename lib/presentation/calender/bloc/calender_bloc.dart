import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:hijri/hijri_calendar.dart';
import 'package:islam_app/domain/model/calender.dart';
import 'package:islam_app/domain/usecase/hijri_usecase.dart';
import 'package:islam_app/domain/usecase/pray_manager/calendar_clock.dart';
import 'package:islam_app/domain/usecase/pray_manager/pray_usecase.dart';

part 'calender_bloc.freezed.dart';
part 'calender_event.dart';
part 'calender_state.dart';

/// BLoC for managing Islamic calendar functionality and prayer time displays.
///
/// This BLoC handles the business logic for the Islamic calendar screen,
/// which displays prayer times organized by Hijri (Islamic) calendar months.
/// It manages:
/// - **Hijri calendar navigation** between Islamic months and years
/// - **Prayer time data** for each day of the selected month
/// - **Calendar state management** including loading and error states
///
/// The calendar integrates both Hijri and Gregorian date systems, providing
/// Muslims with a comprehensive view of prayer times organized according
/// to the Islamic lunar calendar. This helps users plan their religious
/// observances and maintain awareness of Islamic dates and months.
class CalenderBloc extends Bloc<CalenderEvent, CalenderState> {
  /// Prayer use case instance for calculating prayer times for calendar display.
  final PrayUsecase prayUsecase = PrayUsecase();

  /// The date and the UTC differences of the place.
  final CalendarClock clock;

  /// Creates a [CalenderBloc] with initial state and event handlers.
  CalenderBloc({CalendarClock? clock})
    : clock = clock ?? CalendarClock(),
      super(const CalenderState()) {
    on<_PrepareSalahTiming>(_prepareSalahTiming);
    on<_NextMonth>(_nextMonth);
    on<_PreviousMonth>(_previousMonth);
  }

  FutureOr<void> _prepareSalahTiming(
    _PrepareSalahTiming event,
    Emitter<CalenderState> emit,
  ) {
    final today = HijriUsecase.getHijriDateForThisDate(
      HijriUsecase.calendarDay(clock.now()),
    );
    _showMonth(today.hYear, today.hMonth, emit);
  }

  FutureOr<void> _nextMonth(_NextMonth event, Emitter<CalenderState> emit) {
    if (!state.hasNextMonth) return null;
    if (state.month == 12) {
      _showMonth(state.year + 1, 1, emit);
    } else {
      _showMonth(state.year, state.month + 1, emit);
    }
  }

  FutureOr<void> _previousMonth(
    _PreviousMonth event,
    Emitter<CalenderState> emit,
  ) {
    if (!state.hasPreviousMonth) return null;
    if (state.month == 1) {
      _showMonth(state.year - 1, 12, emit);
    } else {
      _showMonth(state.year, state.month - 1, emit);
    }
  }

  /// Fetches the days of a Hijri month and shows them under its name.
  void _showMonth(int year, int month, Emitter<CalenderState> emit) {
    final List<CalenderModel> calenderData = prayUsecase
        .getAllPrayTimeAsDateTimeForPassedMonth(
          HijriCalendar()
            ..hYear = year
            ..hMonth = month,
          offsetOn: clock.offsetOn,
          today: clock.now(),
        );

    emit(
      state.copyWith(
        year: year,
        month: month,
        list: calenderData,
        status: calenderData.isEmpty
            ? const CalenderProcessStateError()
            : const CalenderProcessStateSuccss(),
      ),
    );
  }
}
