import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:islam_app/domain/repository/local_notifications.dart';
import 'package:islam_app/domain/usecase/open_mobile_setting_usecase.dart';
import 'package:islam_app/l10n/gen/app_localizations.dart';
import 'package:islam_app/my_app/locator.dart';
import 'package:islam_app/presentation/inboarding/bloc/notification/notifications_bloc.dart';
import 'package:islam_app/shared_widgets/custom_button.dart';
import 'package:islam_app/shared_widgets/custom_text.dart';

/// A widget that displays a view when notification permissions are not granted.
///
/// This widget shows information about why notification permissions should be allowed
/// and provides options to either open app settings or skip the permission request.
/// On every return to the app it looks again, and moves on to the success view
/// once notifications are on.
class NotificationNothavePermissionView extends StatefulWidget {
  /// Callback function to be executed when the skip button is pressed.
  final Function() skipButton;

  /// Creates a [NotificationNothavePermissionView] widget.
  ///
  /// The [skipButton] parameter is required and defines the action to take
  /// when the user chooses to skip granting notification permissions.
  const NotificationNothavePermissionView({
    super.key,
    required this.skipButton,
  });

  @override
  State<NotificationNothavePermissionView> createState() =>
      _NotificationNothavePermissionViewState();
}

class _NotificationNothavePermissionViewState
    extends State<NotificationNothavePermissionView> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: () => unawaited(_look()));
  }

  Future<void> _look() async {
    final allowed = await locator<LocalNotificationRepository>()
        .areNotificationsAllowed();
    if (!mounted || !allowed) return;
    context.read<NotificationsBloc>().add(
      const NotificationsEvent.changeNotificationStatus(
        status: NotificationsProcessStateHavePermission(),
      ),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final localization = IslamMobLocalizations.of(context);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: CustomText(
            title: localization.whyyoushouldallownotification,
            fontSize: 18,
            color: const Color(0xff292929),
            fontWeight: FontWeight.bold,
            textAlign: TextAlign.center,
            maxLines: 4,
          ),
        ),
        CustomText(
          title: localization.whyyoushouldallownotificationdetails,
          fontSize: 14,
          color: const Color(0xff292929),
          textAlign: TextAlign.center,
          maxLines: 4,
        ),
        CustomButton(
          isEnabled: true,
          padding: const EdgeInsets.only(top: 16, left: 16, right: 16),
          title: localization.nolocationPermissionButton,
          onTap: () async => OpenMobileSettingUseCase.openAppSettings(),
        ),
        CustomButton(
          isEnabled: true,
          padding: const EdgeInsets.only(top: 16, left: 16, right: 16),
          title: localization.notNowNotifications,
          titleColor: const Color(0xff292929),
          color: Colors.grey,
          onTap: widget.skipButton,
        ),
      ],
    );
  }
}
