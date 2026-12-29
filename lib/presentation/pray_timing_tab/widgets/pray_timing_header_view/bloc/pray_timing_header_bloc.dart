import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:islam_app/domain/sealed/salah_time_state.dart';
import 'package:islam_app/domain/services/place_clock.dart';
import 'package:islam_app/domain/usecase/pray_manager/pray_usecase.dart';
import 'package:islam_app/domain/usecase/timing_usecase.dart';
import 'package:islam_app/my_app/locator.dart';
import 'package:islam_mob_adhan/adhan.dart';
import 'package:preferences/preferences.dart';

part 'pray_timing_header_event.dart';
part 'pray_timing_header_state.dart';
part 'pray_timing_header_bloc.freezed.dart';

/// BLoC for managing the Home Header functionality and Islamic prayer timing display.
///
/// This BLoC handles the business logic for the header section of the home
/// screen, which displays critical Islamic prayer information and location
/// details. It manages:
/// - **Next prayer calculation** with accurate timing and type determination
/// - **Location information** showing current country, city, and sub-city
/// - **Prayer time formatting** for proper 12-hour display with AM/PM
/// - **Dynamic prayer updates** handling day transitions and prayer scheduling
///
/// The home header is essential for Muslims to quickly see their next prayer
/// time and location information, ensuring they can prepare for their Islamic
/// obligations with accurate, location-based prayer calculations.
///
class PrayTimingHeaderBloc
    extends Bloc<PrayTimingHeaderEvent, PrayTimingHeaderState> {
  /// Timing use case instance for prayer time calculations and formatting.
  final TimingUseCase timingUsecase = locator<TimingUseCase>();

  /// Prayer use case instance for Islamic prayer calculations and next prayer determination.
  PrayUsecase prayUsecase = PrayUsecase();

  /// Creates a [PrayTimingHeaderBloc] with initial state and event handlers.
  ///
  /// Initializes the BLoC with empty header state and sets up event handlers for:
  /// - Next prayer type and time preparation
  /// - Prayer timing updates and calculations
  /// - Location-based prayer time management
  PrayTimingHeaderBloc() : super(const PrayTimingHeaderState()) {
    on<_PrepareNextSalahTypeAndTime>(_prepareNextSalahTypeAndTime);
    on<_UpdateSalahTypeAndTime>(_updateSalahTypeAndTime);
  }

  /// Returns the current selected country from the Hive box.
  String currentCountry() {
    return locator<IslamPreferences>().getValue(
      key: DatabaseFieldLocationConstant.selectedCountry,
      defaultValue: "",
    );
  }

  /// Returns the current selected city from the Hive box.
  String currentCity() {
    return locator<IslamPreferences>().getValue(
      key: DatabaseFieldLocationConstant.selectedCity,
      defaultValue: "",
    );
  }

  /// Returns the current selected sub-city from the Hive box.
  String currentSubCity() {
    return locator<IslamPreferences>().getValue(
      key: DatabaseFieldLocationConstant.selectedSubCity,
      defaultValue: "",
    );
  }

  /// Determines if the next Salah time is AM or PM.
  String knowTimingAMorPM() {
    return timingUsecase.getAmPm(state.nextPrayDateTime?.hour);
  }

  /// Formats the next Salah time in 12-hour format.
  String getNextSalahTime() {
    final hour = timingUsecase.convertTo12HourFormat(
      state.nextPrayDateTime?.hour,
    );
    final minute = (state.nextPrayDateTime?.minute ?? 0).toString().padLeft(
      2,
      '0',
    );
    return "$hour:$minute";
  }

  /// Event handler to update the next Salah type and time in the state.
  FutureOr<void> _updateSalahTypeAndTime(
    _UpdateSalahTypeAndTime event,
    Emitter<PrayTimingHeaderState> emit,
  ) {
    emit(
      state.copyWith(
        nextPrayType: event.nextPrayType,
        nextPrayDateTime: event.nextPrayDateTime,
      ),
    );
  }

  /// Prepare the next Salah type and time by adding the appropriate event.
  FutureOr<void> _prepareNextSalahTypeAndTime(
    _PrepareNextSalahTypeAndTime event,
    Emitter<PrayTimingHeaderState> emit,
  ) {
    if (prayUsecase.getNextPrayType() == const SalahTimeState.none()) {
      final tommorrow = PlaceClock.current.now().add(const Duration(days: 1));
      prayUsecase = PrayUsecase(
        specificDate: DateComponents(
          tommorrow.year,
          tommorrow.month,
          tommorrow.day,
        ),
      );
      add(
        PrayTimingHeaderEvent.updateSalahTypeAndTime(
          nextPrayType: const SalahTimeState.fajir(),
          nextPrayDateTime: prayUsecase
              .getAllPrayTimeAsDateTimeForToday()
              .fajir,
        ),
      );
    } else {
      add(
        PrayTimingHeaderEvent.updateSalahTypeAndTime(
          nextPrayType: prayUsecase.getNextPrayType(),
          nextPrayDateTime: prayUsecase.getNextPrayTime(),
        ),
      );
    }
  }
}
