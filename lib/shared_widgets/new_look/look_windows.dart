/// The shared windows of the new look: a question, a sheet from the bottom,
/// a progress window and a short message. Each one brings the new look with
/// it, so a screen that doesn't have it yet can use them too. Opened from a
/// dark screen with a context inside that screen's page, they are dark.
library;

import 'package:flutter/material.dart';
import 'package:islam_app/l10n/gen/app_localizations.dart';
import 'package:islam_app/shared_widgets/new_look/look_buttons.dart';
import 'package:islam_app/shared_widgets/new_look/look_scope.dart';
import 'package:islam_app/shared_widgets/new_look/look_theme.dart';
import 'package:islam_app/shared_widgets/new_look/look_tokens.dart';

// The same behind every window, light or dark.
final Color _scrim = lookTheme(Brightness.light).colorScheme.scrim;

/// A window in the middle, as wide as the screen less 16 on each side.
Widget _window({String? title, required Widget content}) {
  return AlertDialog(
    scrollable: true,
    title: title == null ? null : Text(title),
    titlePadding: const EdgeInsets.fromLTRB(20, 26, 20, 0),
    contentPadding: EdgeInsets.fromLTRB(20, title == null ? 26 : 6, 20, 20),
    content: SizedBox(width: double.maxFinite, child: content),
  );
}

/// Asks a question in the middle of the screen. True only when the person
/// taps [confirmLabel]; a tap outside or Back is a no.
Future<bool> showLookDialog({
  required BuildContext context,
  required String title,
  String? message,
  required String confirmLabel,
  String? cancelLabel,
  bool danger = false,
}) async {
  final bool? confirmed = await showDialog<bool>(
    context: context,
    barrierColor: _scrim,
    builder: (_) => LookScope(
      child: Builder(
        builder: (context) => _window(
          title: title,
          // The buttons are part of the content, so large text scrolls them
          // instead of pushing them off the window.
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (message != null) Text(message),
              // The buttons are 20 below the words.
              SizedBox(height: message == null ? 14 : 20),
              LookButton(
                label: confirmLabel,
                kind: danger ? LookButtonKind.danger : LookButtonKind.primary,
                onPressed: () => Navigator.of(context).pop(true),
              ),
              if (cancelLabel != null) ...[
                const SizedBox(height: 6),
                LookButton(
                  label: cancelLabel,
                  kind: LookButtonKind.quiet,
                  onPressed: () => Navigator.of(context).pop(false),
                ),
              ],
            ],
          ),
        ),
      ),
    ),
  );
  return confirmed ?? false;
}

/// Opens a sheet from the bottom, above the tabs, with a title, a close button
/// and [message] under the title. What [builder] returns scrolls when it is
/// tall, so give it no scrolling list of its own.
Future<T?> showLookSheet<T>({
  required BuildContext context,
  required String title,
  String? message,
  required WidgetBuilder builder,
}) {
  return showModalBottomSheet<T>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    barrierColor: _scrim,
    // The sheet draws itself, so it looks the same from an old screen.
    backgroundColor: Colors.transparent,
    builder: (_) => LookScope(
      child: Builder(
        builder: (context) {
          final ThemeData theme = Theme.of(context);
          return Padding(
            // Stays above the keyboard.
            padding: EdgeInsets.only(
              bottom: MediaQuery.viewInsetsOf(context).bottom,
            ),
            child: Material(
              color: theme.colorScheme.surface,
              clipBehavior: Clip.antiAlias,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(LookSize.corner),
              ),
              child: SafeArea(
                top: false,
                // 38 under the buttons on a phone with a home bar.
                minimum: const EdgeInsets.only(bottom: LookSpace.l),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // The teal mark at the top.
                    Center(
                      child: Container(
                        width: LookSize.mark.width,
                        height: LookSize.mark.height,
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primary,
                          borderRadius: BorderRadius.vertical(
                            bottom: Radius.circular(LookSize.mark.height),
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      // With the mark, and the room the × button takes above
                      // the title, the title starts about 28 from the top.
                      padding: const EdgeInsetsDirectional.fromSTEB(
                        20,
                        17,
                        LookSpace.s,
                        0,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Semantics(
                              header: true,
                              child: Text(
                                title,
                                style: theme.textTheme.titleLarge,
                              ),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close),
                            tooltip: IslamMobLocalizations.of(context).close,
                            onPressed: () => Navigator.of(context).pop(),
                          ),
                        ],
                      ),
                    ),
                    Flexible(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(20, 6, 20, 4),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (message != null)
                              Text(message, style: theme.textTheme.bodyLarge),
                            SizedBox(height: message == null ? 6 : 20),
                            Builder(builder: builder),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    ),
  );
}

/// Covers the screen while something runs, and returns the way to close it.
/// Calling that twice is harmless.
///
/// Give [onCancel] for anything that can take long, such as a download:
/// without internet the person must have a way out.
VoidCallback showLookProgress({
  required BuildContext context,
  String? message,
  VoidCallback? onCancel,
}) {
  final NavigatorState navigator = Navigator.of(context, rootNavigator: true);
  late final DialogRoute<void> route;

  void close() {
    // Removes this window only, even when another one is above it.
    if (route.isActive) navigator.removeRoute(route);
  }

  void cancel() {
    close();
    onCancel?.call();
  }

  route = DialogRoute<void>(
    context: context,
    barrierDismissible: false,
    barrierColor: _scrim,
    themes: InheritedTheme.capture(from: context, to: navigator.context),
    builder: (_) => PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && onCancel != null) cancel();
      },
      child: LookScope(
        child: Builder(
          builder: (context) {
            final localize = IslamMobLocalizations.of(context);
            return _window(
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(
                    semanticsLabel: localize.lookLoading,
                  ),
                  if (message != null) ...[
                    const SizedBox(height: LookSpace.l),
                    Semantics(
                      liveRegion: true,
                      child: Text(message, textAlign: TextAlign.center),
                    ),
                  ],
                  if (onCancel != null) ...[
                    const SizedBox(height: LookSpace.l),
                    LookButton(
                      label: localize.cancel,
                      kind: LookButtonKind.quiet,
                      onPressed: cancel,
                    ),
                  ],
                ],
              ),
            );
          },
        ),
      ),
    ),
  );
  navigator.push(route);
  return close;
}

/// Shows a short message at the bottom, which leaves by itself. A new one
/// replaces the one on screen. Needs a [Scaffold].
///
/// [icon] is shown before the words. A button shows at the end only with both
/// [actionLabel] and [onAction]; tapping it closes the message.
void showLookMessage({
  required BuildContext context,
  required String message,
  IconData? icon,
  String? actionLabel,
  VoidCallback? onAction,
}) {
  final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
  final ThemeData theme = lookTheme(
    LookScope.isDark(context) ? Brightness.dark : Brightness.light,
  );
  final CapturedThemes captured = InheritedTheme.capture(
    from: context,
    to: messenger.context,
  );
  final bool hasAction = actionLabel != null && onAction != null;
  // Time to reach the button, much more of it with a screen reader.
  final Duration duration = !hasAction
      ? const Duration(seconds: 4)
      : MediaQuery.accessibleNavigationOf(context)
      ? const Duration(minutes: 1)
      : const Duration(seconds: 8);

  Widget content(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color accent = LookShades.of(context).messageAccent;

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: LookSize.message),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: LookSpace.l,
          vertical: 7,
        ),
        child: Row(
          children: [
            if (icon != null) ...[
              Icon(icon, size: LookSize.rowIcon, color: accent),
              const SizedBox(width: LookSpace.m),
            ],
            Expanded(
              child: Text(
                message,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: theme.colorScheme.onInverseSurface,
                  fontWeight: FontWeight.w500,
                  height: 1.55,
                ),
              ),
            ),
            if (hasAction) ...[
              const SizedBox(width: LookSpace.m),
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: MediaQuery.sizeOf(context).width * 0.4,
                ),
                child: TextButton(
                  style: TextButton.styleFrom(
                    foregroundColor: accent,
                    minimumSize: const Size(44, 44),
                    padding: const EdgeInsets.symmetric(
                      horizontal: LookSpace.s,
                    ),
                    textStyle: theme.textTheme.labelLarge?.copyWith(
                      fontSize: LookType.row,
                    ),
                  ),
                  onPressed: () {
                    messenger.hideCurrentSnackBar(
                      reason: SnackBarClosedReason.action,
                    );
                    onAction();
                  },
                  child: Text(actionLabel, textAlign: TextAlign.center),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        duration: duration,
        elevation: 0,
        padding: EdgeInsets.zero,
        margin: const EdgeInsets.fromLTRB(
          LookSpace.l,
          0,
          LookSpace.l,
          LookSpace.s,
        ),
        backgroundColor: theme.colorScheme.inverseSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(LookSize.corner),
        ),
        content: captured.wrap(LookScope(child: Builder(builder: content))),
      ),
    );
}
