import 'package:flutter/material.dart';
import 'package:islam_app/shared_widgets/new_look/look_tokens.dart';

/// A white card with round corners.
class LookCard extends StatelessWidget {
  /// Creates a [LookCard].
  const LookCard({
    super.key,
    required this.child,
    this.onTap,
    this.highlighted = false,
    this.padding = const EdgeInsets.all(LookSpace.l),
  });

  /// What the card holds.
  final Widget child;

  /// Makes the whole card one button. A button inside it stays its own.
  final VoidCallback? onTap;

  /// Tints the card, to mark it out.
  final bool highlighted;

  /// The space inside the card.
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    Widget content = Padding(padding: padding, child: child);
    if (onTap != null) {
      // Not MergeSemantics: it would swallow a button inside the card, and a
      // screen reader could not reach it.
      content = Semantics(
        container: true,
        button: true,
        child: InkWell(onTap: onTap, child: content),
      );
    }
    return Card(
      color: highlighted ? Theme.of(context).colorScheme.primaryContainer : null,
      child: content,
    );
  }
}

/// A row of a list: an icon, a title with a note under it, and at the end a
/// value, your own widget, or an arrow when it can be tapped.
class LookRow extends StatelessWidget {
  /// Creates a [LookRow].
  const LookRow({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    this.value,
    this.trailing,
    this.onTap,
    this.selected = false,
  });

  /// The main words.
  final String title;

  /// A note under the title.
  final String? subtitle;

  /// Shown before the title.
  final IconData? icon;

  /// Words at the end of the row, such as a time.
  final String? value;

  /// A widget at the end of the row, instead of the arrow. A button here is
  /// tapped on its own, such as the bell of a prayer.
  final Widget? trailing;

  /// What a tap does.
  final VoidCallback? onTap;

  /// Marks the row, such as the next prayer or the chosen method.
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final FontWeight? weight = selected ? FontWeight.w700 : null;

    final Widget row = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: LookSize.row),
      child: Padding(
        padding: _rowPadding,
        child: Row(
          children: [
            if (icon != null) ...[
              Icon(icon, size: LookSize.rowIcon, color: colors.primary),
              const SizedBox(width: LookSize.rowGap),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(title, style: _rowTitle(theme, weight)),
                  if (subtitle != null)
                    Text(subtitle!, style: theme.textTheme.bodySmall),
                ],
              ),
            ),
            if (value != null) ...[
              const SizedBox(width: LookSize.rowGap),
              // As wide as its words, so it sits at the end of the row. A long
              // one wraps and leaves the title most of the room.
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: MediaQuery.sizeOf(context).width * 0.35,
                ),
                child: Text(
                  value!,
                  textAlign: TextAlign.end,
                  style: _rowTitle(theme, weight),
                ),
              ),
            ],
            if (trailing != null) ...[
              const SizedBox(width: LookSize.rowGap),
              trailing!,
            ] else if (onTap != null) ...[
              const SizedBox(width: LookSpace.s),
              // Points the other way by itself in Arabic.
              Icon(
                Icons.chevron_right,
                size: LookSize.arrow,
                color: colors.onSurfaceVariant,
              ),
            ],
          ],
        ),
      ),
    );

    // One thing for screen readers, its words read together. A button in
    // [trailing] stays its own.
    return Semantics(
      container: true,
      button: onTap != null,
      selected: selected,
      child: Material(
        color: selected ? colors.primaryContainer : Colors.transparent,
        child: InkWell(onTap: onTap, child: row),
      ),
    );
  }
}

const EdgeInsets _rowPadding = EdgeInsets.symmetric(
  horizontal: LookSpace.l,
  vertical: 10,
);

TextStyle? _rowTitle(ThemeData theme, [FontWeight? weight]) => theme
    .textTheme
    .bodyLarge
    ?.copyWith(fontWeight: weight ?? FontWeight.w500, height: 1.5);

/// Rows in one card, with a line between them. The line starts where the words
/// of the row under it start.
class LookRowGroup extends StatelessWidget {
  /// Creates a [LookRowGroup].
  const LookRowGroup({super.key, required this.rows});

  /// The rows, such as [LookRow] and [LookSwitchRow].
  final List<Widget> rows;

  @override
  Widget build(BuildContext context) {
    return LookCard(
      padding: EdgeInsets.zero,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (int index, Widget row) in rows.indexed) ...[
            if (index > 0)
              Divider(
                indent: row is LookRow && row.icon != null
                    ? LookSpace.l + LookSize.rowIcon + LookSize.rowGap
                    : LookSpace.l,
                endIndent: LookSpace.l,
              ),
            row,
          ],
        ],
      ),
    );
  }
}

/// A row with a switch. A tap anywhere on the row turns it.
class LookSwitchRow extends StatelessWidget {
  /// Creates a [LookSwitchRow]. A null [onChanged] disables it.
  const LookSwitchRow({
    super.key,
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
  });

  /// The track of the switch.
  @visibleForTesting
  static const trackKey = ValueKey<String>('LookSwitchRow.track');

  /// The round knob of the switch.
  @visibleForTesting
  static const knobKey = ValueKey<String>('LookSwitchRow.knob');

  /// The main words.
  final String title;

  /// A note under the title.
  final String? subtitle;

  /// Whether the switch is on.
  final bool value;

  /// Called with the new value.
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool enabled = onChanged != null;

    return MergeSemantics(
      child: Semantics(
        toggled: value,
        enabled: enabled,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: enabled ? () => onChanged!(!value) : null,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: LookSize.row),
              child: Padding(
                padding: _rowPadding,
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(title, style: _rowTitle(theme)),
                          if (subtitle != null)
                            Text(subtitle!, style: theme.textTheme.bodySmall),
                        ],
                      ),
                    ),
                    const SizedBox(width: LookSize.rowGap),
                    _switch(context),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // The knob is at the end when on: the left in Arabic.
  Widget _switch(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final Color track = onChanged == null
        ? colors.outlineVariant
        : value
        ? colors.primary
        : LookShades.of(context).switchOff;
    const Duration turn = Duration(milliseconds: 150);

    return AnimatedContainer(
      key: trackKey,
      duration: turn,
      width: LookSize.switchTrack.width,
      height: LookSize.switchTrack.height,
      padding: EdgeInsets.all(
        (LookSize.switchTrack.height - LookSize.switchKnob) / 2,
      ),
      decoration: ShapeDecoration(color: track, shape: const StadiumBorder()),
      child: AnimatedAlign(
        duration: turn,
        alignment: value
            ? AlignmentDirectional.centerEnd
            : AlignmentDirectional.centerStart,
        child: Container(
          key: knobKey,
          width: LookSize.switchKnob,
          height: LookSize.switchKnob,
          decoration: BoxDecoration(
            color: colors.onPrimary,
            shape: BoxShape.circle,
          ),
        ),
      ),
    );
  }
}

/// The heading above a group of rows or cards.
class LookSectionTitle extends StatelessWidget {
  /// Creates a [LookSectionTitle].
  const LookSectionTitle(this.title, {super.key});

  /// The words of the heading.
  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        LookSpace.xs,
        LookSpace.xl,
        LookSpace.xs,
        LookSpace.s,
      ),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: Semantics(
          header: true,
          child: Text(title, style: Theme.of(context).textTheme.titleSmall),
        ),
      ),
    );
  }
}
