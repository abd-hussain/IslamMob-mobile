part of 'calender_bloc.dart';

/// Events for the Islamic Calendar BLoC.
///
/// This sealed class defines all possible events for managing the Islamic
/// calendar interface, which displays prayer times organized by Hijri
/// (Islamic lunar) calendar months. These events handle:
/// - **Prayer time preparation** for calendar display
/// - **Month navigation** between Islamic calendar months
/// - **Initial setup** of calendar interface
///
/// The events support the Islamic calendar functionality that helps Muslims
/// view prayer times in the context of the Islamic lunar calendar system,
/// maintaining awareness of Islamic dates and religious observances.
@freezed
class CalenderEvent with _$CalenderEvent {
  /// Event to prepare and load prayer timing data for the current month.
  ///
  /// This event triggers the calculation and loading of prayer times for
  /// all days in the current Islamic month, organizing them for calendar
  /// display. It ensures users can view comprehensive prayer schedules
  /// within the Islamic calendar context.
  const factory CalenderEvent.prepareSalahTiming() = _PrepareSalahTiming;

  /// Event to show the month after the one on screen, in the next year after
  /// Dhu al-Hijjah.
  const factory CalenderEvent.nextMonth() = _NextMonth;

  /// Event to show the month before the one on screen, in the year before for
  /// Muharram.
  const factory CalenderEvent.previousMonth() = _PreviousMonth;
}
