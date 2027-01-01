import 'package:flutter/material.dart';
import 'package:islam_app/shared_widgets/new_look/look_scope.dart';
import 'package:islam_app/shared_widgets/new_look/look_tokens.dart';

/// The title bar: plain, in the page's colour, or the teal header with a large
/// title. A title too long for it gets smaller, never cut. It brings the new
/// look with it, so an old screen can use it too.
class LookAppBar extends StatelessWidget implements PreferredSizeWidget {
  /// Creates a [LookAppBar].
  const LookAppBar({
    super.key,
    required this.title,
    this.actions,
    this.teal = false,
  });

  /// The name of the screen.
  final String title;

  /// Buttons at the end of the bar.
  final List<Widget>? actions;

  /// The teal header, such as on Settings or the Hajj guide.
  final bool teal;

  @override
  Widget build(BuildContext context) {
    return LookScope(
      child: Builder(
        builder: (context) {
          final ThemeData theme = Theme.of(context);
          final LookShades shades = LookShades.of(context);
          final bool back =
              ModalRoute.of(context)?.impliesAppBarDismissal ?? false;
          final IconThemeData? onTeal = teal
              ? IconThemeData(color: shades.onTeal, size: LookSize.barIcon)
              : null;

          return AppBar(
            // The words start 20 from the edge, or right after the arrow.
            titleSpacing: back ? 0 : LookSpace.l + LookSpace.xs,
            toolbarHeight: teal ? LookSize.tealBar : LookSize.bar,
            backgroundColor: teal ? shades.teal : null,
            foregroundColor: teal ? shades.onTeal : null,
            iconTheme: onTeal,
            actionsIconTheme: onTeal,
            titleTextStyle: teal
                ? theme.textTheme.headlineMedium?.copyWith(color: shades.onTeal)
                : null,
            title: FittedBox(fit: BoxFit.scaleDown, child: Text(title)),
            actions: actions,
            actionsPadding: const EdgeInsetsDirectional.only(end: LookSpace.s),
          );
        },
      ),
    );
  }

  @override
  Size get preferredSize =>
      Size.fromHeight(teal ? LookSize.tealBar : LookSize.bar);
}

/// A whole screen in the new look: the title bar, the body, and the bottom
/// tabs when [bottomBar] is given.
class LookPage extends StatelessWidget {
  /// Creates a [LookPage].
  const LookPage({
    super.key,
    required this.title,
    required this.body,
    this.actions,
    this.bottomBar,
    this.dark,
    this.teal = false,
  });

  /// The name of the screen.
  final String title;

  /// The screen itself.
  final Widget body;

  /// Buttons at the end of the title bar.
  final List<Widget>? actions;

  /// Such as a [LookTabBar].
  final Widget? bottomBar;

  /// Only for a screen that is dark on purpose, such as a quiet counter.
  final bool? dark;

  /// Gives the screen the teal header.
  final bool teal;

  @override
  Widget build(BuildContext context) {
    return LookScope(
      dark: dark,
      child: Scaffold(
        appBar: LookAppBar(title: title, actions: actions, teal: teal),
        body: SafeArea(top: false, child: body),
        bottomNavigationBar: bottomBar,
      ),
    );
  }
}

/// One of the bottom tabs.
class LookTab {
  /// Creates a [LookTab].
  const LookTab({required this.label, required this.icon});

  /// The name under the icon.
  final String label;

  /// Draws the icon in the given colour.
  final Widget Function(Color color) icon;
}

/// The bottom tabs. It brings the new look with it, so the old frame around
/// today's tabs can use it too.
class LookTabBar extends StatelessWidget {
  /// Creates a [LookTabBar].
  const LookTabBar({
    super.key,
    required this.tabs,
    required this.selectedIndex,
    required this.onSelected,
  });

  /// The teal mark on the open tab.
  @visibleForTesting
  static const markKey = ValueKey<String>('LookTabBar.mark');

  /// The tabs, first at the start of the line.
  final List<LookTab> tabs;

  /// The tab that is open.
  final int selectedIndex;

  /// Called with the tapped tab's place in [tabs].
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return LookScope(child: Builder(builder: _bar));
  }

  Widget _bar(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;

    return Material(
      color: colors.surface,
      shape: Border(top: BorderSide(color: colors.outlineVariant)),
      child: SafeArea(
        top: false,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final (int index, LookTab tab) in tabs.indexed)
              Expanded(child: _tab(theme, index, tab)),
          ],
        ),
      ),
    );
  }

  Widget _tab(ThemeData theme, int index, LookTab tab) {
    final ColorScheme colors = theme.colorScheme;
    final bool selected = index == selectedIndex;
    final Color color = selected ? colors.primary : colors.onSurfaceVariant;

    return MergeSemantics(
      child: Semantics(
        button: true,
        selected: selected,
        child: InkWell(
          onTap: () => onSelected(index),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: LookSize.tab),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (selected)
                  Container(
                    key: markKey,
                    width: LookSize.mark.width,
                    height: LookSize.mark.height,
                    decoration: BoxDecoration(
                      color: colors.primary,
                      borderRadius: BorderRadius.vertical(
                        bottom: Radius.circular(LookSize.mark.height),
                      ),
                    ),
                  )
                else
                  SizedBox(height: LookSize.mark.height),
                // The icon starts 7 from the top.
                const SizedBox(height: 2),
                // The label names the tab: the icon adds nothing.
                ExcludeSemantics(
                  child: SizedBox.square(
                    dimension: LookSize.tabIcon,
                    child: IconTheme.merge(
                      data: IconThemeData(
                        color: color,
                        size: LookSize.tabIcon,
                      ),
                      child: tab.icon(color),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(bottom: LookSpace.xs),
                  child: Text(
                    tab.label,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: color,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
