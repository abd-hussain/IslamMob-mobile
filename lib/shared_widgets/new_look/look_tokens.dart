/// Every value of the new look: colours, type sizes, spacing and corners.
/// Change a value here and every piece follows.
///
/// The light colours are the website's "Quiet Teal" (IslamMob-website,
/// css/site.css). The dark colours and the type sizes are not yet compared
/// with the confirmed drawings.
library;

import 'package:flutter/material.dart';

/// Colours, one set for light and one for dark. The app is light; dark is only
/// for the screens that ask for it, such as dark Quran pages.
abstract final class LookColors {
  /// Light colours.
  static const light = ColorScheme.light(
    primary: Color(0xFF0B5C60),
    primaryContainer: Color(0xFFCFE6E6),
    onPrimaryContainer: Color(0xFF14292B),
    secondary: Color(0xFF0B5C60),
    onSecondary: Color(0xFFFFFFFF),
    secondaryContainer: Color(0xFFDDEBEB),
    onSecondaryContainer: Color(0xFF14292B),
    onSurface: Color(0xFF14292B),
    onSurfaceVariant: Color(0xFF47595B),
    surfaceContainerLow: Color(0xFFF5F6F7),
    surfaceContainerHighest: Color(0xFFDCE3E4),
    outline: Color(0xFF6B7F81),
    outlineVariant: Color(0xFFDCE3E4),
    error: Color(0xFFB3261E),
    inverseSurface: Color(0xFF14292B),
    onInverseSurface: Color(0xFFFFFFFF),
  );

  /// Dark colours.
  static const dark = ColorScheme.dark(
    primary: Color(0xFF7CCBCC),
    onPrimary: Color(0xFF002D30),
    primaryContainer: Color(0xFF1F4245),
    onPrimaryContainer: Color(0xFFE6F1F1),
    secondary: Color(0xFF7CCBCC),
    onSecondary: Color(0xFF002D30),
    secondaryContainer: Color(0xFF1C3133),
    onSecondaryContainer: Color(0xFFE6F1F1),
    surface: Color(0xFF182224),
    onSurface: Color(0xFFE6F1F1),
    onSurfaceVariant: Color(0xFFAFC1C2),
    surfaceContainerLow: Color(0xFF0E1516),
    surfaceContainerHighest: Color(0xFF2C3B3D),
    outline: Color(0xFF879B9D),
    outlineVariant: Color(0xFF2C3B3D),
    error: Color(0xFFFFB4AB),
    onError: Color(0xFF690005),
    inverseSurface: Color(0xFFE6F1F1),
    onInverseSurface: Color(0xFF14292B),
  );

  /// The title bar in dark. In light it is [ColorScheme.primary].
  static const darkTitleBar = Color(0xFF123538);
}

/// Spacing between things.
abstract final class LookSpace {
  /// 4
  static const double xs = 4;

  /// 8
  static const double s = 8;

  /// 12
  static const double m = 12;

  /// 16, the margin of a page.
  static const double l = 16;

  /// 24
  static const double xl = 24;

  /// 32
  static const double xxl = 32;
}

/// Sizes that are not spacing.
abstract final class LookSize {
  /// The corners of cards, buttons and windows.
  static const double corner = 16;

  /// The smallest height of anything you can tap.
  static const double touch = 48;

  /// The smallest height of a list row.
  static const double row = 56;

  /// The icon of an empty or error state.
  static const double stateIcon = 56;
}

/// How far text follows the phone's text size (the founder's decision,
/// 30 December 2026).
abstract final class LookTextLimit {
  /// Titles, rows, buttons, tabs and windows: up to 130%.
  static const double general = 1.3;

  /// Dhikr and reading text: up to 200%.
  static const double reading = 2;
}

/// Type sizes, before the phone's text size is applied.
///
/// The interface uses the phone's own font, in Arabic and in English, which
/// needs no download. Religious text in Arabic uses [scripture].
abstract final class LookType {
  /// A large time or countdown.
  static const double display = 40;

  /// The heading of a state or a window.
  static const double title = 22;

  /// The title bar.
  static const double bar = 20;

  /// The heading of a card.
  static const double heading = 18;

  /// Running text and rows.
  static const double body = 16;

  /// Notes under a row.
  static const double secondary = 14;

  /// Tab labels and small print.
  static const double caption = 12;

  /// The Uthman font, under its name in pubspec.yaml.
  static const scriptureFont = 'LookScripture';

  /// Religious text in Arabic.
  static const scripture = TextStyle(
    fontFamily: scriptureFont,
    fontSize: 24,
    height: 1.9,
    letterSpacing: 0,
  );
}
