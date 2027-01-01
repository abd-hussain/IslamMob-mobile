import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:islam_app/domain/services/place_refresh_service.dart';
import 'package:islam_app/my_app/locator.dart';

/// Looks at where the phone is when the app opens, and on every return from the
/// background.
class RefreshPlaceOnOpen extends StatefulWidget {
  const RefreshPlaceOnOpen({super.key, required this.child});

  final Widget child;

  @override
  State<RefreshPlaceOnOpen> createState() => _RefreshPlaceOnOpenState();
}

class _RefreshPlaceOnOpenState extends State<RefreshPlaceOnOpen> {
  late final AppLifecycleListener _lifecycle;

  /// A dialog or the notification shade only makes the app inactive: that is
  /// not a return from the background.
  bool _wasHidden = false;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onHide: () => _wasHidden = true,
      onResume: () {
        if (!_wasHidden) return;
        _wasHidden = false;
        _refresh();
      },
    );
    _refresh();
  }

  void _refresh() => unawaited(locator<PlaceRefreshService>().refresh());

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
