import 'package:flutter/foundation.dart';

/// Tells the screens that show prayer times that the calculation settings
/// were saved.
class PraySettingsChanges extends ValueNotifier<int> {
  PraySettingsChanges() : super(0);

  /// Call after the new settings are stored.
  void saved() => value++;
}
