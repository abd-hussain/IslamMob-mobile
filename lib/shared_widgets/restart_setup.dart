import 'package:flutter/material.dart';
import 'package:islam_app/domain/usecase/setup_user_setting_usecase.dart';
import 'package:islam_app/l10n/gen/app_localizations.dart';
import 'package:islam_app/my_app/islam_mob_app/routes.dart';

/// What "Change Location" and "Factory Reset" do.
class RestartSetup {
  /// Opens the first start again, and tells the user when the minutes they had
  /// added to the prayer times were set back to zero.
  ///
  /// The callers look these three up before anything closes their own screen.
  static Future<void> run({
    required NavigatorState navigator,
    required ScaffoldMessengerState messenger,
    required IslamMobLocalizations localize,
  }) async {
    final bool hadMinutes = await SetupUserSettingUseCase.restartSetup();
    final firstStart = navigator.pushNamedAndRemoveUntil(
      RoutesConstants.inBoardingScreen,
      (Route<dynamic> route) => false,
    );
    if (hadMinutes) {
      // After the first start is drawn, so there is a screen to show it on.
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => messenger.showSnackBar(
          SnackBar(content: Text(localize.addedMinutesReset)),
        ),
      );
    }
    await firstStart;
  }
}
