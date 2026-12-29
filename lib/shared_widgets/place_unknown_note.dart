import 'package:flutter/material.dart';
import 'package:islam_app/domain/services/place_refresh_service.dart';
import 'package:islam_app/l10n/gen/app_localizations.dart';
import 'package:islam_app/my_app/locator.dart';
import 'package:islam_app/shared_widgets/custom_text.dart';

/// Says that the prayer times are for the last saved place, while the phone
/// can't tell where it is. Takes no room otherwise.
class PlaceUnknownNote extends StatelessWidget {
  const PlaceUnknownNote({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: locator<PlaceRefreshService>().positionUnknown,
      builder: (context, unknown, _) {
        if (!unknown) return const SizedBox.shrink();
        return Container(
          margin: const EdgeInsets.all(8),
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            children: [
              const Icon(Icons.location_off, color: Color(0xff444444)),
              const SizedBox(width: 8),
              Expanded(
                child: CustomText(
                  title: IslamMobLocalizations.of(context).locationUnknownNote,
                  fontSize: 14,
                  color: const Color(0xff444444),
                  // Room for the whole sentence with large system text.
                  maxLines: 12,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
