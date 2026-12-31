import 'package:flutter/material.dart';

/// How much a button stands out.
enum LookButtonKind {
  /// The one main action of a screen or window.
  primary,

  /// Another action.
  secondary,

  /// A light action, such as cancel.
  quiet,

  /// Deletes or resets something.
  danger,
}

/// The button of the new look. A long label gets more lines.
class LookButton extends StatelessWidget {
  /// Creates a [LookButton]. A null [onPressed] disables it.
  const LookButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.kind = LookButtonKind.primary,
    this.icon,
    this.expand = false,
  });

  /// The words on the button.
  final String label;

  /// What a tap does.
  final VoidCallback? onPressed;

  /// How much it stands out.
  final LookButtonKind kind;

  /// Shown before the words.
  final IconData? icon;

  /// Takes the whole width.
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final Widget text = Text(label, textAlign: TextAlign.center);
    final Widget? leading = icon == null ? null : Icon(icon);

    final Widget button = switch (kind) {
      LookButtonKind.primary => FilledButton.icon(
        onPressed: onPressed,
        icon: leading,
        label: text,
      ),
      LookButtonKind.danger => FilledButton.icon(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: colors.error,
          foregroundColor: colors.onError,
        ),
        icon: leading,
        label: text,
      ),
      LookButtonKind.secondary => OutlinedButton.icon(
        onPressed: onPressed,
        icon: leading,
        label: text,
      ),
      LookButtonKind.quiet => TextButton.icon(
        onPressed: onPressed,
        icon: leading,
        label: text,
      ),
    };

    return expand ? SizedBox(width: double.infinity, child: button) : button;
  }
}
