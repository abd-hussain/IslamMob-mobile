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
    builder: (_) => LookScope(
      child: Builder(
        builder: (context) => AlertDialog(
          title: Text(title),
          scrollable: true,
          // The buttons are part of the content, so large text scrolls them
          // instead of pushing them off the window.
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (message != null) ...[
                Text(message),
                const SizedBox(height: LookSpace.xl),
              ],
              LookButton(
                label: confirmLabel,
                kind: danger ? LookButtonKind.danger : LookButtonKind.primary,
                onPressed: () => Navigator.of(context).pop(true),
              ),
              if (cancelLabel != null) ...[
                const SizedBox(height: LookSpace.s),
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

/// Opens a sheet from the bottom, above the tabs, with a title and a close
/// button. What [builder] returns scrolls when it is tall, so give it no
/// scrolling list of its own.
Future<T?> showLookSheet<T>({
  required BuildContext context,
  required String title,
  required WidgetBuilder builder,
}) {
  return showModalBottomSheet<T>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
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
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsetsDirectional.fromSTEB(
                        LookSpace.l,
                        LookSpace.s,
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
                                style: theme.textTheme.titleMedium,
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
                        padding: const EdgeInsets.all(LookSpace.l),
                        child: Builder(builder: builder),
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
            return AlertDialog(
              scrollable: true,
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
void showLookMessage({
  required BuildContext context,
  required String message,
}) {
  final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
  final ThemeData theme = lookTheme(
    LookScope.isDark(context) ? Brightness.dark : Brightness.light,
  );
  final CapturedThemes captured = InheritedTheme.capture(
    from: context,
    to: messenger.context,
  );

  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: theme.colorScheme.inverseSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(LookSize.corner),
        ),
        content: captured.wrap(
          LookScope(
            child: Builder(
              builder: (context) => Text(
                message,
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: Theme.of(context).colorScheme.onInverseSurface,
                ),
              ),
            ),
          ),
        ),
      ),
    );
}
