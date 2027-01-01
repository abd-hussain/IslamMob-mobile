import 'package:flutter/material.dart';
import 'package:islam_app/shared_widgets/new_look/look_tokens.dart';

// Built once each: a screen rebuilds often, such as while a keyboard opens.
final ThemeData _light = _theme(Brightness.light);
final ThemeData _dark = _theme(Brightness.dark);

/// The theme of the new look. Screens get it from `LookScope`, not from here.
ThemeData lookTheme(Brightness brightness) =>
    brightness == Brightness.dark ? _dark : _light;

ThemeData _theme(Brightness brightness) {
  final bool isDark = brightness == Brightness.dark;
  final ColorScheme colors = isDark ? LookColors.dark : LookColors.light;
  final corners = BorderRadius.circular(LookSize.corner);

  final base = ThemeData(
    brightness: brightness,
    colorScheme: colors,
    textTheme: _textTheme(colors),
    scaffoldBackgroundColor: colors.surfaceContainerLow,
    // The same spacing on phones, computers and in tests.
    visualDensity: VisualDensity.standard,
    materialTapTargetSize: MaterialTapTargetSize.padded,
    extensions: [if (isDark) LookShades.dark else LookShades.light],
  );
  // These carry the phone's font. A style written for a button, the title bar
  // or a window replaces the text style around it, so it must have the font.
  final TextTheme text = base.textTheme;

  // [focus] is the ring a keyboard leaves on the button.
  ButtonStyle button({
    required double height,
    required double vertical,
    required TextStyle textStyle,
    required Color focus,
    BorderSide? side,
  }) {
    return ButtonStyle(
      minimumSize: WidgetStatePropertyAll(Size(64, height)),
      padding: WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: LookSpace.l, vertical: vertical),
      ),
      shape: WidgetStatePropertyAll(
        RoundedRectangleBorder(borderRadius: corners),
      ),
      textStyle: WidgetStatePropertyAll(textStyle),
      side: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.focused)) {
          return BorderSide(color: focus, width: 3);
        }
        if (side != null && states.contains(WidgetState.disabled)) {
          return side.copyWith(color: colors.outlineVariant);
        }
        return side;
      }),
    );
  }

  final TextStyle lightLabel = text.labelLarge!.copyWith(
    fontSize: LookType.row,
  );

  return base.copyWith(
    // The plain title bar: the page's colour. `LookAppBar` draws the teal one.
    appBarTheme: AppBarTheme(
      backgroundColor: colors.surfaceContainerLow,
      foregroundColor: colors.onSurface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      toolbarHeight: LookSize.bar,
      // The back button sits 8 from the edge.
      leadingWidth: LookSize.touch + LookSpace.l,
      iconTheme: IconThemeData(color: colors.primary, size: LookSize.barIcon),
      actionsIconTheme: IconThemeData(
        color: colors.primary,
        size: LookSize.barIcon,
      ),
      titleTextStyle: text.titleMedium,
    ),
    // The drawn arrow. It points the other way by itself in Arabic.
    actionIconTheme: ActionIconThemeData(
      backButtonIconBuilder: (_) =>
          const Icon(Icons.chevron_left_rounded, size: LookSize.barIcon + 6),
    ),
    cardTheme: CardThemeData(
      color: colors.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: corners),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style:
          button(
            height: LookSize.button,
            vertical: 10,
            textStyle: text.labelLarge!,
            focus: colors.onPrimary,
          ).copyWith(
            backgroundColor: WidgetStateProperty.resolveWith(
              (states) => states.contains(WidgetState.disabled)
                  ? colors.outlineVariant
                  : null,
            ),
            foregroundColor: WidgetStateProperty.resolveWith(
              (states) => states.contains(WidgetState.disabled)
                  ? colors.onSurfaceVariant
                  : null,
            ),
          ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: button(
        height: LookSize.lightButton,
        vertical: LookSpace.s,
        textStyle: lightLabel,
        focus: colors.onSurface,
        side: BorderSide(color: colors.primary, width: 2),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: button(
        height: LookSize.lightButton,
        vertical: LookSpace.s,
        textStyle: lightLabel.copyWith(fontWeight: FontWeight.w600),
        focus: colors.onSurface,
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: colors.surface,
      surfaceTintColor: Colors.transparent,
      barrierColor: colors.scrim,
      // As wide as the screen, less 16 on each side.
      insetPadding: const EdgeInsets.symmetric(
        horizontal: LookSpace.l,
        vertical: LookSpace.xl,
      ),
      shape: RoundedRectangleBorder(borderRadius: corners),
      titleTextStyle: text.titleLarge,
      contentTextStyle: text.bodyLarge,
    ),
    dividerTheme: DividerThemeData(
      color: colors.outlineVariant,
      space: 1,
      thickness: 1,
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: colors.primary),
  );
}

/// No letter spacing anywhere: it pulls Arabic letters apart. Numbers all have
/// the same width, so a countdown doesn't move.
TextTheme _textTheme(ColorScheme colors) {
  TextStyle style(
    double size, {
    FontWeight weight = FontWeight.w400,
    Color? color,
    double height = 1.5,
  }) {
    return TextStyle(
      fontSize: size,
      fontWeight: weight,
      color: color ?? colors.onSurface,
      height: height,
      // The space of a line is shared above and below, as in the drawings.
      leadingDistribution: TextLeadingDistribution.even,
      letterSpacing: 0,
      fontFeatures: const [
        FontFeature.tabularFigures(),
        FontFeature.liningFigures(),
      ],
    );
  }

  final Color muted = colors.onSurfaceVariant;
  final TextStyle display = style(
    LookType.display,
    weight: FontWeight.w700,
    height: 1.4,
  );
  final TextStyle screenTitle = style(
    LookType.screenTitle,
    weight: FontWeight.w700,
  );
  return TextTheme(
    displayLarge: display,
    displayMedium: display,
    displaySmall: display,
    headlineLarge: screenTitle,
    headlineMedium: screenTitle,
    headlineSmall: screenTitle,
    titleLarge: style(LookType.title, weight: FontWeight.w700),
    titleMedium: style(LookType.heading, weight: FontWeight.w700),
    titleSmall: style(LookType.body, weight: FontWeight.w600, color: muted),
    bodyLarge: style(LookType.row, height: 1.6),
    bodyMedium: style(LookType.body, height: 1.6),
    bodySmall: style(LookType.body, color: muted),
    labelLarge: style(LookType.large, weight: FontWeight.w700, height: 1.6),
    labelMedium: style(LookType.body, height: 1.55),
    labelSmall: style(LookType.body, color: muted),
  );
}
