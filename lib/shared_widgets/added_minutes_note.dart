import 'dart:async';

import 'package:flutter/material.dart';
import 'package:islam_app/domain/services/place_refresh_service.dart';
import 'package:islam_app/l10n/gen/app_localizations.dart';
import 'package:islam_app/my_app/locator.dart';
import 'package:islam_app/shared_widgets/custom_text.dart';

/// Says that the minutes the user had added to the prayer times are back to
/// zero, until the user closes it. Takes no room otherwise.
class AddedMinutesNote extends StatelessWidget {
  const AddedMinutesNote({super.key});

  @override
  Widget build(BuildContext context) {
    final service = locator<PlaceRefreshService>();
    return ValueListenableBuilder<bool>(
      valueListenable: service.minutesCleared,
      builder: (context, cleared, _) {
        if (!cleared) return const SizedBox.shrink();
        final localize = IslamMobLocalizations.of(context);
        return Container(
          margin: const EdgeInsets.all(8),
          padding: const EdgeInsetsDirectional.only(start: 8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            children: [
              const Icon(Icons.timer_off_outlined, color: Color(0xff444444)),
              const SizedBox(width: 8),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: CustomText(
                    title: localize.addedMinutesReset,
                    fontSize: 14,
                    color: const Color(0xff444444),
                    // Room for the whole sentence with large system text.
                    maxLines: 20,
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close, color: Color(0xff444444)),
                tooltip: localize.close,
                onPressed: () => unawaited(service.dismissMinutesCleared()),
              ),
            ],
          ),
        );
      },
    );
  }
}
