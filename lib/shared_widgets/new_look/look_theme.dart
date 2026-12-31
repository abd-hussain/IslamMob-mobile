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
  final Color titleBar = isDark ? LookColors.darkTitleBar : colors.primary;
  final Color onTitleBar = isDark ? colors.onSurface : colors.onPrimary;
  final corners = BorderRadius.circular(LookSize.corner);

  final base = ThemeData(
    brightness: brightness,
    colorScheme: colors,
    textTheme: _textTheme(colors),
    scaffoldBackgroundColor: colors.surfaceContainerLow,
    // The same spacing on phones, computers and in tests.
    visualDensity: VisualDensity.standard,
    materialTapTargetSize: MaterialTapTargetSize.padded,
  );
  // These carry the phone's font. A style written for a button, the title bar
  // or a window replaces the text style around it, so it must have the font.
  final TextTheme text = base.textTheme;

  final button = ButtonStyle(
    minimumSize: const WidgetStatePropertyAll(Size(64, LookSize.touch)),
    padding: const WidgetStatePropertyAll(
      EdgeInsets.symmetric(horizontal: LookSpace.xl, vertical: LookSpace.m),
    ),
    shape: WidgetStatePropertyAll(
      RoundedRectangleBorder(borderRadius: corners),
    ),
    textStyle: WidgetStatePropertyAll(text.labelLarge),
  );

  return base.copyWith(
    appBarTheme: AppBarTheme(
      backgroundColor: titleBar,
      foregroundColor: onTitleBar,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      titleTextStyle: text.titleLarge?.copyWith(
        fontSize: LookType.bar,
        color: onTitleBar,
      ),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          bottom: Radius.circular(LookSize.corner),
        ),
      ),
    ),
    cardTheme: CardThemeData(
      color: colors.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: corners,
        side: BorderSide(color: colors.outlineVariant),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(style: button),
    outlinedButtonTheme: OutlinedButtonThemeData(style: button),
    textButtonTheme: TextButtonThemeData(style: button),
    dialogTheme: DialogThemeData(
      backgroundColor: colors.surface,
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

/// No letter spacing anywhere: it pulls Arabic letters apart.
TextTheme _textTheme(ColorScheme colors) {
  TextStyle style(
    double size, {
    FontWeight weight = FontWeight.w400,
    Color? color,
  }) {
    return TextStyle(
      fontSize: size,
      fontWeight: weight,
      color: color ?? colors.onSurface,
      height: 1.4,
      letterSpacing: 0,
    );
  }

  final Color muted = colors.onSurfaceVariant;
  return TextTheme(
    displayLarge: style(LookType.display, weight: FontWeight.w700),
    displayMedium: style(LookType.display, weight: FontWeight.w700),
    displaySmall: style(LookType.display, weight: FontWeight.w700),
    headlineLarge: style(LookType.title, weight: FontWeight.w700),
    headlineMedium: style(LookType.title, weight: FontWeight.w700),
    headlineSmall: style(LookType.title, weight: FontWeight.w700),
    titleLarge: style(LookType.title, weight: FontWeight.w700),
    titleMedium: style(LookType.heading, weight: FontWeight.w600),
    titleSmall: style(
      LookType.secondary,
      weight: FontWeight.w600,
      color: muted,
    ),
    bodyLarge: style(LookType.body),
    bodyMedium: style(LookType.body),
    bodySmall: style(LookType.secondary, color: muted),
    labelLarge: style(LookType.body, weight: FontWeight.w600),
    labelMedium: style(LookType.caption, weight: FontWeight.w600),
    labelSmall: style(LookType.caption, color: muted),
  );
}
