import 'package:flutter/material.dart';
import 'package:islam_app/shared_widgets/new_look/look_scope.dart';
import 'package:islam_app/shared_widgets/new_look/look_tokens.dart';

/// The title bar. A title too long for it gets smaller, never cut. It brings
/// the new look with it, so an old screen can use it too.
class LookAppBar extends StatelessWidget implements PreferredSizeWidget {
  /// Creates a [LookAppBar].
  const LookAppBar({super.key, required this.title, this.actions});

  /// The name of the screen.
  final String title;

  /// Buttons at the end of the bar.
  final List<Widget>? actions;

  @override
  Widget build(BuildContext context) {
    return LookScope(
      child: AppBar(
        title: FittedBox(fit: BoxFit.scaleDown, child: Text(title)),
        actions: actions,
      ),
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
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

  @override
  Widget build(BuildContext context) {
    return LookScope(
      dark: dark,
      child: Scaffold(
        appBar: LookAppBar(title: title, actions: actions),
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
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: LookSpace.xs),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final (int index, LookTab tab) in tabs.indexed)
                Expanded(child: _tab(theme, index, tab)),
            ],
          ),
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
          borderRadius: BorderRadius.circular(LookSize.corner),
          onTap: () => onSelected(index),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: LookSize.touch),
            child: Padding(
              padding: const EdgeInsets.all(LookSpace.xs),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: selected ? colors.primaryContainer : null,
                      borderRadius: BorderRadius.circular(LookSize.corner),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: LookSpace.l,
                        vertical: LookSpace.xs,
                      ),
                      // The label names the tab: the icon adds nothing.
                      child: ExcludeSemantics(child: tab.icon(color)),
                    ),
                  ),
                  const SizedBox(height: LookSpace.xs),
                  Text(
                    tab.label,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelMedium?.copyWith(color: color),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
