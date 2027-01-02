import 'dart:async';

import 'package:firebase_manager/firebase_manager.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:islam_app/domain/repository/local_notifications.dart';
import 'package:islam_app/l10n/gen/app_localizations.dart';
import 'package:islam_app/my_app/locator.dart';
import 'package:islam_app/presentation/inboarding/bloc/notification/notifications_bloc.dart';
import 'package:islam_app/shared_widgets/custom_button.dart';
import 'package:islam_app/shared_widgets/custom_text.dart';

/// A widget that displays the initial notification permission request view.
///
/// This widget shows information about notification permissions and provides
/// a button to request notification permissions from the user. It handles
/// the permission request process, Firebase messaging setup, and local
/// notification initialization. None of it needs the internet.
class NotificationIdleView extends StatelessWidget {
  /// Creates a [NotificationIdleView] widget.
  const NotificationIdleView({super.key});

  @override
  Widget build(BuildContext context) {
    final localization = IslamMobLocalizations.of(context);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: CustomText(
            title: localization.allowSendingNotificationsdetails,
            fontSize: 18,
            color: const Color(0xff292929),
            fontWeight: FontWeight.bold,
            textAlign: TextAlign.center,
            maxLines: 4,
          ),
        ),
        CustomText(
          title: localization.mawaqeetalsalahdetails2,
          fontSize: 14,
          color: const Color(0xff292929),
          textAlign: TextAlign.center,
        ),
        const Expanded(child: SizedBox()),
        CustomButton(
          isEnabled: true,
          title: localization.allowNotifications,
          onTap: () async {
            // Reminders are planned on the phone, so no internet is needed.
            final notificationsBloc = context.read<NotificationsBloc>();

            // Update status to loading
            notificationsBloc.add(
              const NotificationsEvent.changeNotificationStatus(
                status: NotificationsProcessStateLoading(),
              ),
            );

            // Check and request notification permission
            final hasPermission =
                await FirebaseMessagesRepository.checkAndRequestPermission();
            await _initializeLocalNotifications();

            // The request's answer can differ from the phone's own setting,
            // which decides whether the adhan notification is shown.
            final allowed = await locator<LocalNotificationRepository>()
                .areNotificationsAllowed();

            // Update status based on the phone's setting
            final newStatus = allowed
                ? const NotificationsProcessStateHavePermission()
                : const NotificationsProcessStateNoPermission();

            notificationsBloc.add(
              NotificationsEvent.changeNotificationStatus(status: newStatus),
            );

            // The token comes from the internet, so the step doesn't wait.
            if (hasPermission) {
              unawaited(_saveNotificationToken(notificationsBloc));
            }
          },
        ),
      ],
    );
  }

  /// Saves the push token, when the phone can get one.
  Future<void> _saveNotificationToken(NotificationsBloc bloc) async {
    final String? token = await FirebaseMessagesRepository()
        .getNotificationToken();
    if (bloc.isClosed) return;

    bloc.add(NotificationsEvent.setupToken(token: token ?? ""));
  }

  /// Initializes local notifications
  Future<void> _initializeLocalNotifications() async {
    await locator<LocalNotificationRepository>().initialize();
  }
}
