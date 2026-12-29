import 'package:flutter/material.dart';
import 'package:islam_app/domain/model/choose_location.dart';
import 'package:islam_app/domain/usecase/countries_location_manually_usecase.dart';
import 'package:islam_app/domain/usecase/open_mobile_setting_usecase.dart';
import 'package:islam_app/l10n/gen/app_localizations.dart';
import 'package:islam_app/presentation/inboarding/widgets/sub_widgets/select_location_tile_view.dart';
import 'package:islam_app/shared_widgets/custom_text.dart';

/// A widget that allows users to manually select their location during onboarding.
///
/// This widget displays a list of predefined countries and cities that users
/// can choose from when automatic location detection is not available or
/// permission is denied. It also provides an option to open device settings
/// to grant location permission.
class LocationSelectManualView extends StatelessWidget {
  /// Shown above the list. It scrolls away with it, so small phones and large
  /// text still have room for the countries.
  final Widget header;

  /// Callback function called when a location is manually selected.
  final void Function(ChooseLocation location) onSelectManualLocation;

  /// Creates a [LocationSelectManualView] widget.
  ///
  /// The [onSelectManualLocation] callback is required and will be called
  /// when the user selects a location from the available options.
  const LocationSelectManualView({
    super.key,
    required this.header,
    required this.onSelectManualLocation,
  });

  @override
  Widget build(BuildContext context) {
    final localization = IslamMobLocalizations.of(context);

    final countriesCitiesLocationManually =
        CountriesLocationManuallyUseCase.getCountriesCitiesLocationManually(
          context,
        );

    return Column(
      children: [
        Expanded(
          child: ListView.builder(
            // The header is the first row.
            itemCount: countriesCitiesLocationManually.length + 1,
            itemBuilder: (listContext, index) {
              if (index == 0) return _buildHeader(localization);
              return SelectLocationTileView(
                chooseLocation: countriesCitiesLocationManually[index - 1],
                onTap: onSelectManualLocation,
              );
            },
          ),
        ),
        TextButton(
          onPressed: () async => OpenMobileSettingUseCase.openAppSettings(),
          child: CustomText(
            title: localization.nolocationPermissionButton,
            fontSize: 16,
            color: Colors.blue,
            textAlign: TextAlign.center,
            maxLines: null,
          ),
        ),
      ],
    );
  }

  Widget _buildHeader(IslamMobLocalizations localization) {
    return Column(
      children: [
        header,
        Padding(
          padding: const EdgeInsets.all(16),
          child: CustomText(
            title: localization.selectLocationManually,
            fontSize: 18,
            color: const Color(0xff292929),
            fontWeight: FontWeight.bold,
            textAlign: TextAlign.center,
            maxLines: null,
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(left: 16, right: 16, bottom: 8),
          child: CustomText(
            title: localization.selectLocationManuallyDetails,
            fontSize: 14,
            color: const Color(0xff292929),
            textAlign: TextAlign.center,
            maxLines: null,
          ),
        ),
      ],
    );
  }
}
