import 'dart:async';

import 'package:flutter/material.dart';
import 'package:islam_app/domain/repository/local_notifications.dart';
import 'package:islam_app/domain/usecase/open_mobile_setting_usecase.dart';
import 'package:islam_app/domain/usecase/setup_local_notification_when_app_open_usecase.dart';
import 'package:islam_app/l10n/gen/app_localizations.dart';
import 'package:islam_app/my_app/locator.dart';
import 'package:islam_app/shared_widgets/custom_button.dart';
import 'package:islam_app/shared_widgets/custom_text.dart';

/// Warns that no adhan will come while the phone blocks notifications, with a
/// button to the phone's settings. Takes no room otherwise.
///
/// It looks again on every return to the app, and plans the reminders again
/// once they have been allowed.
class NotificationsOffView extends StatefulWidget {
  const NotificationsOffView({super.key});

  @override
  State<NotificationsOffView> createState() => _NotificationsOffViewState();
}

class _NotificationsOffViewState extends State<NotificationsOffView> {
  late final AppLifecycleListener _lifecycle;
  bool _off = false;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: () => unawaited(_look()));
    unawaited(_look());
  }

  Future<void> _look() async {
    final allowed = await locator<LocalNotificationRepository>()
        .areNotificationsAllowed();
    if (!mounted) return;
    final wasOff = _off;
    setState(() => _off = !allowed);
    if (wasOff && allowed) {
      // The app's own context: leaving this screen must not cut the plan short.
      await locator<SetupLocalNotificationWhenAppOpenUseCase>().call(
        context: Navigator.of(context, rootNavigator: true).context,
      );
    }
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_off) return const SizedBox.shrink();
    final localize = IslamMobLocalizations.of(context);

    return Container(
      margin: const EdgeInsets.all(8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xfffff3e0),
        border: Border.all(color: const Color(0xffb45309)),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(
                Icons.notifications_off_outlined,
                color: Color(0xffb45309),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: CustomText(
                  title: localize.notificationsOffWarning,
                  fontSize: 14,
                  color: const Color(0xff444444),
                  fontWeight: FontWeight.bold,
                  // Room for the whole sentence with large system text.
                  maxLines: 12,
                ),
              ),
            ],
          ),
          CustomButton(
            title: localize.nolocationPermissionButton,
            isEnabled: true,
            padding: const EdgeInsets.only(top: 8),
            onTap: () => unawaited(OpenMobileSettingUseCase.openAppSettings()),
          ),
        ],
      ),
    );
  }
}
