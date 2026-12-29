import 'package:advertisments_manager/advertisments_manager.dart';
import 'package:azkar/model/azkar.dart';
import 'package:azkar/model/azkar_salah_time.dart';
import 'package:firebase_manager/firebase_manager.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:islam_app/domain/constants/argument_constant.dart';
import 'package:islam_app/domain/usecase/pray_manager/pray_usecase.dart';
import 'package:islam_app/l10n/gen/app_localizations.dart';
import 'package:islam_app/presentation/azkar_after_salah/bloc/azkar_after_salah_bloc.dart';
import 'package:islam_app/presentation/azkar_after_salah/widget/finish_view.dart';
import 'package:islam_app/presentation/azkar_after_salah/widget/zeker_view.dart';
import 'package:islam_app/shared_widgets/custom_text.dart';

/// A screen that displays Azkar (Islamic remembrances) to be recited after Salah (prayer).
///
/// This screen provides an interactive interface for users to:
/// - View prayer-specific Azkar based on the current prayer time
/// - Track completion progress with counters for each Azkar
/// - Navigate through different Azkar items with tap interactions
/// - See a completion view when all Azkar are finished
/// - View advertisements at the bottom of the screen
///
/// The screen receives the current prayer time as an argument and displays
/// the appropriate Azkar collection. Each Azkar has a counter that users
/// can increment by tapping, and the screen shows a finish view when all
/// counters reach their target values.
class AzkarAfterSalahScreen extends StatelessWidget {
  /// Creates an [AzkarAfterSalahScreen].
  ///
  /// This screen expects to receive an [AzkarSalahTimeState] argument
  /// through the route settings to determine which prayer-specific
  /// Azkar collection to display.
  const AzkarAfterSalahScreen({
    super.key,
    this.now = DateTime.now,
    this.banner = const AddMobBanner(verticalPadding: 0),
  });

  /// The clock that decides whether it is Friday; tests pass their own.
  final DateTime Function() now;

  /// The ad under the list. Tests replace it: ads cannot run there.
  final Widget banner;

  @override
  Widget build(BuildContext context) {
    final Map<String, dynamic> arguments =
        ModalRoute.of(context)!.settings.arguments! as Map<String, dynamic>;
    final AzkarSalahTimeState salahTime =
        (arguments[ArgumentConstant.salahTime] as AzkarSalahTimeState?) ??
        const AzkarSalahTimeState.fajir();

    FirebaseAnalyticsRepository.logEvent(name: "AzkarAfterSalahScreen");
    final localizations = IslamMobLocalizations.of(context);

    return Scaffold(
      backgroundColor: const Color(0xfffff2e9),
      appBar: AppBar(
        backgroundColor: const Color(0xff292929),
        iconTheme: const IconThemeData(color: Colors.white),
        title: CustomText(
          title: _title(salahTime, localizations),
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
      ),
      body: BlocProvider(
        create: (context) =>
            AzkarAfterSalahBloc()
              ..add(AzkarAfterSalahEvent.fillInitialValue(state: salahTime)),
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Stack(children: [_buildAzkarList(), _buildFinishView()]),
              ),
              const SizedBox(height: 10),
              banner,
            ],
          ),
        ),
      ),
    );
  }

  /// Displays the finish view when all counters are filled, otherwise shows nothing.
  Widget _buildFinishView() {
    return BlocBuilder<AzkarAfterSalahBloc, AzkarAfterSalahState>(
      builder: (context, state) {
        return context.read<AzkarAfterSalahBloc>().isCounterFilled()
            ? const AzkarFinishView()
            : const SizedBox.shrink();
      },
    );
  }

  /// Dynamically builds a list of Azkar items based on the state.
  Widget _buildAzkarList() {
    return BlocBuilder<AzkarAfterSalahBloc, AzkarAfterSalahState>(
      builder: (context, state) {
        if (state.azkarList.isEmpty) {
          return const SizedBox.shrink();
        }

        final localizations = IslamMobLocalizations.of(context);

        return Padding(
          padding: const EdgeInsets.all(8),
          child: ListView.builder(
            // One more than the azkar: the note sits above the first.
            itemCount: state.azkarList.length + 1,
            shrinkWrap: true,
            itemBuilder: (context, index) {
              if (index == 0) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Text(
                    localizations.azkarSunnahTimeNote,
                    style: Theme.of(context).textTheme.bodyMedium!.copyWith(
                      color: const Color(0xff444444),
                    ),
                    textAlign: TextAlign.center,
                  ),
                );
              }

              final azkar = state.azkarList[index - 1];

              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: ZekerView(
                  azkarModel: azkar,
                  surahName: _surahName(azkar, localizations),
                  note: _note(azkar, localizations),
                  isDisabled: azkar.currentCount >= azkar.maxCount,
                  onTap: () => _incrementAzkar(context, azkar),
                ),
              );
            },
          ),
        );
      },
    );
  }

  /// Handles incrementing the Azkar count and emitting the update event.
  void _incrementAzkar(BuildContext context, AzkarModel azkar) {
    final updatedAzkar = azkar.copyWith(currentCount: azkar.currentCount + 1);
    context.read<AzkarAfterSalahBloc>().add(
      AzkarAfterSalahEvent.incrementCounter(updatedAzkar),
    );
  }

  /// Names the prayer, except for Dhuhr on a Friday: some prayed Jumuah.
  String _title(
    AzkarSalahTimeState salahTime,
    IslamMobLocalizations localizations,
  ) {
    if (salahTime is AzkarSalahTimeStateZhur &&
        PrayUsecase().isFriday(now: now())) {
      return localizations.azkarTitle;
    }
    return "${localizations.azkarAfterSalah} "
        "${_salahName(salahTime, localizations)}";
  }

  /// The name of the surah an item holds, or null when it is not a surah.
  String? _surahName(AzkarModel azkar, IslamMobLocalizations localizations) {
    final name = switch (azkar.id) {
      7 => localizations.quranSorahName112,
      8 => localizations.quranSorahName113,
      9 => localizations.quranSorahName114,
      _ => null,
    };
    return name == null ? null : "${localizations.quranSorah} $name";
  }

  /// The note shown under an item, or null when it has none.
  String? _note(AzkarModel azkar, IslamMobLocalizations localizations) {
    // 14 is «اللَّهُمَّ أَعِنِّي عَلَى ذِكْرِكَ».
    return azkar.id == 14 ? localizations.azkarBeforeOrAfterSalamNote : null;
  }

  String _salahName(
    AzkarSalahTimeState salahTime,
    IslamMobLocalizations localizations,
  ) {
    switch (salahTime) {
      case AzkarSalahTimeStateFajir():
      case AzkarSalahTimeStateSunrise():
        return localizations.fajr;
      case AzkarSalahTimeStateZhur():
        return localizations.zhur;
      case AzkarSalahTimeStateAsr():
        return localizations.asr;
      case AzkarSalahTimeStateMaghrib():
        return localizations.maghrib;
      case AzkarSalahTimeStateIsha():
        return localizations.isha;
      case AzkarSalahTimeStateNone():
        return "";
    }
  }
}
