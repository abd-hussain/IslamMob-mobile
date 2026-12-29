import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:islam_app/domain/extensions/choose_location_country_code.dart';
import 'package:islam_app/domain/model/choose_location.dart';
import 'package:islam_app/l10n/gen/app_localizations.dart';
import 'package:islam_app/presentation/inboarding/bloc/location/location_bloc.dart';
import 'package:islam_app/presentation/inboarding/widgets/sub_widgets/location_have_permission_view.dart';
import 'package:islam_app/presentation/inboarding/widgets/sub_widgets/location_idle_view.dart';
import 'package:islam_app/presentation/inboarding/widgets/sub_widgets/location_nothave_permission_view.dart';
import 'package:islam_app/presentation/inboarding/widgets/sub_widgets/location_select_manual_view.dart';
import 'package:islam_app/shared_widgets/custom_text.dart';
import 'package:location_manager/location_manager.dart';
import 'package:lottie/lottie.dart';

/// A widget that displays the location setup screen during onboarding.
///
/// This widget handles location permission requests and allows users to
/// either grant location access for automatic prayer time calculations
/// or manually select their location. It manages different states including
/// idle, loading, permission denied, and location selection.
///
/// The whole screen scrolls, so no text is cut on small phones or with large
/// system text.
class LocationInBoardingView extends StatelessWidget {
  /// Callback function called when the user completes location setup.
  ///
  /// This function is invoked after the user either grants location permission
  /// and confirms their location, or manually selects their location.
  final Function() doneSelection;

  /// Creates a [LocationInBoardingView] widget.
  ///
  /// The [doneSelection] callback is required and will be called when
  /// the user successfully completes the location setup process.
  const LocationInBoardingView({super.key, required this.doneSelection});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => LocationBloc(),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: BlocBuilder<LocationBloc, LocationState>(
          buildWhen: (previous, current) => previous.status != current.status,
          builder: (context, state) {
            // The country list has its own scrolling.
            if (state.status is LocationProcessStateLocationManually) {
              return _buildManualSelection(context);
            }
            return CustomScrollView(
              slivers: [
                SliverToBoxAdapter(child: _buildTop(context)),
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: _buildStateContent(context, state),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  /// The animation and the title above every state
  Widget _buildTop(BuildContext context) {
    return Column(
      children: [
        Lottie.asset('assets/lottie/Animation - 1731435312091.json', width: 200),
        const SizedBox(height: 20),
        CustomText(
          title: IslamMobLocalizations.of(context).mawaqeetalsalah,
          fontSize: 20,
          color: const Color(0xff008480),
          fontWeight: FontWeight.bold,
          textAlign: TextAlign.center,
          maxLines: null,
        ),
      ],
    );
  }

  /// Returns the content based on the state status
  Widget _buildStateContent(BuildContext context, LocationState state) {
    switch (state.status) {
      case LocationProcessStateIdl():
        return const LocationIdleView();
      case LocationProcessStateLoading():
        return const Center(
          child: CircularProgressIndicator(color: Color(0xff008480)),
        );
      case LocationProcessStateNoPermission():
        return LocationNothavePermissionView(
          openManualSelection: () => context.read<LocationBloc>().add(
            const LocationEvent.changeLocationStatus(
              status: LocationProcessStateLocationManually(),
            ),
          ),
        );
      case LocationProcessStateLocationManually():
        return _buildManualSelection(context);
      case LocationProcessStateHavePermission():
        return LocationHavePermissionView(
          locationModel: state.location!,
          onConfirmationPress: () {
            context.read<LocationBloc>().add(
              const LocationEvent.setupLocation(),
            );
            doneSelection();
          },
        );
    }
  }

  Widget _buildManualSelection(BuildContext context) {
    return LocationSelectManualView(
      header: _buildTop(context),
      onSelectManualLocation: (ChooseLocation chosen) {
        context.read<LocationBloc>().add(
          LocationEvent.setCountryAndCityNames(
            location: LocationModel(
              // The code picks the country's calculation method.
              countryCode: chosen.isoCountryCode,
              country: chosen.countryName,
              city: chosen.countryName,
              subCity: chosen.countryName,
              street: "",
              latitude: chosen.latitude,
              longitude: chosen.longitude,
              thoroughfare: "",
            ),
          ),
        );
        context.read<LocationBloc>().add(const LocationEvent.setupLocation());
        doneSelection();
      },
    );
  }
}
