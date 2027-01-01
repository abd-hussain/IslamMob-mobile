import 'package:flutter/material.dart';
import 'package:islam_app/shared_widgets/new_look/look_tokens.dart';

/// How much a button stands out.
enum LookButtonKind {
  /// The one main action of a screen or window: filled.
  primary,

  /// Another action: a teal outline.
  secondary,

  /// An action on a tinted fill.
  soft,

  /// A light action, such as cancel: words only.
  quiet,

  /// Deletes or resets something.
  danger,
}

/// The button of the new look, as wide as the place it is in. A long label gets
/// more lines.
class LookButton extends StatelessWidget {
  /// Creates a [LookButton]. A null [onPressed] disables it.
  const LookButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.kind = LookButtonKind.primary,
    this.icon,
    this.expand = true,
  });

  /// The words on the button.
  final String label;

  /// What a tap does.
  final VoidCallback? onPressed;

  /// How much it stands out.
  final LookButtonKind kind;

  /// Shown before the words.
  final IconData? icon;

  /// Takes the whole width. Make it false inside a [Row].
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
      LookButtonKind.soft => FilledButton.icon(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: colors.secondaryContainer,
          foregroundColor: colors.onSecondaryContainer,
          minimumSize: const Size(64, LookSize.softButton),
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
