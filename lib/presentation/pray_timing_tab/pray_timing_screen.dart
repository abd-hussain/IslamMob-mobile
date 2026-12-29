import 'package:advertisments_manager/advertisments_manager.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:islam_app/presentation/pray_timing_tab/bloc/pray_timing_bloc.dart';
import 'package:islam_app/presentation/pray_timing_tab/widgets/pray_timing_header_view/pray_timing_header_view.dart';
import 'package:islam_app/presentation/pray_timing_tab/widgets/salah_timing_view/salah_timing_view.dart';
import 'package:islam_app/shared_widgets/added_minutes_note.dart';
import 'package:islam_app/shared_widgets/place_unknown_note.dart';

class PrayTimingScreen extends StatelessWidget {
  const PrayTimingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) =>
          PrayTimingBloc()..add(PrayTimingEvent.initialize(context)),
      child: BlocBuilder<PrayTimingBloc, PrayTimingState>(
        buildWhen: (previous, current) =>
            previous.loadingStatus != current.loadingStatus,
        builder: (context, state) {
          if (state.loadingStatus == const PrayTimingProcessState.loading()) {
            return const Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Color(0xff292929)),
              ),
            );
          }
          return NestedScrollView(
            controller: context.read<PrayTimingBloc>().scrollController,
            headerSliverBuilder: (context, innerBoxIsScrolled) {
              return [const PrayTimingHeaderView()];
            },
            body: SingleChildScrollView(
              child: Column(
                children: [
                  _buildAppBarSpacer(),
                  const PlaceUnknownNote(),
                  const AddedMinutesNote(),
                  const SalahTimingView(),
                  const AddMobBanner(verticalPadding: 0),
                  const SizedBox(height: 75),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  /// Builds the spacer under the app bar when it is collapsed.
  Widget _buildAppBarSpacer() {
    return BlocBuilder<PrayTimingBloc, PrayTimingState>(
      buildWhen: (previous, current) =>
          previous.isBarExpanded != current.isBarExpanded,
      builder: (context, state) {
        return SizedBox(height: state.isBarExpanded ? 0 : 75);
      },
    );
  }
}
