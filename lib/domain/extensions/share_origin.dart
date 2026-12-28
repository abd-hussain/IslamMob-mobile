import 'package:flutter/widgets.dart';

extension ShareOrigin on BuildContext {
  /// Where this widget is on screen.
  ///
  /// iOS opens the share sheet from this point: iPad, and iPhone on the newest
  /// iOS, refuse to share without it. Read it before the widget is closed.
  Rect? get shareOrigin {
    final box = findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return null;
    return box.localToGlobal(Offset.zero) & box.size;
  }
}
