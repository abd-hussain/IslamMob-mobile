import 'package:flutter/widgets.dart';
import 'package:islam_app/domain/services/pray_settings_changes.dart';
import 'package:islam_app/my_app/locator.dart';

/// Builds [child] again from scratch after prayer settings are saved.
///
/// The tabs stay alive, so without this they keep the old times until the app
/// is closed. A new [child] reads the new settings and plans the reminders again.
class ReloadOnPraySettingsChange extends StatelessWidget {
  const ReloadOnPraySettingsChange({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: locator<PraySettingsChanges>(),
      builder: (context, version, _) =>
          KeyedSubtree(key: ValueKey(version), child: child),
    );
  }
}
