import 'package:flutter/material.dart';
import 'package:islam_app/l10n/gen/app_localizations.dart';
import 'package:islam_app/shared_widgets/new_look/look_buttons.dart';
import 'package:islam_app/shared_widgets/new_look/look_tokens.dart';

/// A screen that is still getting ready.
class LookLoading extends StatelessWidget {
  /// Creates a [LookLoading].
  const LookLoading({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: CircularProgressIndicator(
        semanticsLabel: IslamMobLocalizations.of(context).lookLoading,
      ),
    );
  }
}

/// A screen with nothing to show yet.
class LookEmpty extends StatelessWidget {
  /// Creates a [LookEmpty].
  const LookEmpty({
    super.key,
    this.message,
    this.icon = Icons.inbox_outlined,
    this.actionLabel,
    this.onAction,
  });

  /// Says what is missing. Without it: "no item to show".
  final String? message;

  /// The picture above the words.
  final IconData icon;

  /// The words of the button. It shows only with [onAction].
  final String? actionLabel;

  /// What the button does.
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return _LookState(
      icon: icon,
      title: message ?? IslamMobLocalizations.of(context).noItemToShow,
      actionLabel: actionLabel,
      onAction: onAction,
    );
  }
}

/// A screen that needs the internet and has none.
class LookNoInternet extends StatelessWidget {
  /// Creates a [LookNoInternet].
  const LookNoInternet({super.key, required this.onRetry});

  /// Tries again.
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final localize = IslamMobLocalizations.of(context);
    return _LookState(
      icon: Icons.wifi_off,
      title: localize.internetconnection,
      message: localize.intenetshouldbeenableforthispage,
      actionLabel: localize.titleofretry,
      onAction: onRetry,
    );
  }
}

/// A screen that failed, with a button to try again.
class LookError extends StatelessWidget {
  /// Creates a [LookError].
  const LookError({super.key, required this.onRetry, this.message});

  /// Tries again.
  final VoidCallback onRetry;

  /// What the person can do about it, under "something went wrong".
  final String? message;

  @override
  Widget build(BuildContext context) {
    final localize = IslamMobLocalizations.of(context);
    return _LookState(
      icon: Icons.error_outline,
      title: localize.lookSomethingWentWrong,
      message: message,
      actionLabel: localize.titleofretry,
      onAction: onRetry,
    );
  }
}

/// An icon, a title, a note and a button in the middle. It scrolls when large
/// text doesn't fit.
class _LookState extends StatelessWidget {
  const _LookState({
    required this.icon,
    required this.title,
    this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String? message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Widget content = Padding(
      padding: const EdgeInsets.fromLTRB(
        LookSpace.xl,
        44,
        LookSpace.xl,
        58,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: LookSize.stateIcon,
            color: theme.colorScheme.primary,
          ),
          const SizedBox(height: 18),
          Text(
            title,
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineMedium,
          ),
          if (message != null) ...[
            const SizedBox(height: LookSpace.s),
            Text(
              message!,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                fontSize: LookType.large,
                height: 1.75,
              ),
            ),
          ],
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 26),
            LookButton(label: actionLabel!, onPressed: onAction),
          ],
        ],
      ),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        // Inside another scroll view there is no height to fill.
        if (!constraints.hasBoundedHeight) {
          return Center(child: content);
        }
        return SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Center(child: content),
          ),
        );
      },
    );
  }
}
