/// Every value of the new look: colours, type sizes, spacing and corners.
/// Change a value here and every piece follows.
///
/// They are the designer's values from the confirmed drawings (the report
/// `new-look-values.md`, 30 December 2026). Where drawings differ, Home wins,
/// then Pop-ups. Home and Pop-ups have no dark drawing, so dark takes the
/// dark Quran pages.
library;

import 'package:flutter/material.dart';

const Color _teal = Color(0xFF0B5C60);
const Color _tealSoft = Color(0xFFCFE6E6);
const Color _tint = Color(0xFFDDEBEB);
const Color _white = Color(0xFFFFFFFF);
const Color _ink = Color(0xFF14292B);

const Color _darkAccent = Color(0xFF8FCFCF);
const Color _darkTint = Color(0xFF1D3537);
const Color _darkInk = Color(0xFFE8EFEF);

/// Behind sheets and windows: ink at 56%.
const Color _scrim = Color(0x8F14292B);

/// Colours, one set for light and one for dark. The app is light; dark is only
/// for the screens that ask for it, such as dark Quran pages.
///
/// `primary` is the teal of text, icons and filled buttons. The teal of a
/// header or the next prayer is [LookShades.teal]: the two differ in dark.
abstract final class LookColors {
  /// Light colours. `surface`, `onPrimary` and `onError` are white, as the
  /// scheme already has them.
  static const light = ColorScheme.light(
    primary: _teal,
    primaryContainer: _tint,
    onPrimaryContainer: _ink,
    secondary: _teal,
    onSecondary: _white,
    secondaryContainer: _tint,
    onSecondaryContainer: _ink,
    onSurface: _ink,
    onSurfaceVariant: Color(0xFF47595B),
    surfaceContainerLow: Color(0xFFF5F6F7),
    surfaceContainerHighest: Color(0xFFDCE3E4),
    outline: Color(0xFF6B7C7E),
    outlineVariant: Color(0xFFDCE3E4),
    error: Color(0xFF8E2C22),
    inverseSurface: _ink,
    onInverseSurface: _white,
    scrim: _scrim,
  );

  /// Dark colours.
  static const dark = ColorScheme.dark(
    primary: _darkAccent,
    onPrimary: Color(0xFF0E1718),
    primaryContainer: _darkTint,
    onPrimaryContainer: _darkInk,
    secondary: _darkAccent,
    onSecondary: Color(0xFF0E1718),
    secondaryContainer: _darkTint,
    onSecondaryContainer: _darkInk,
    surface: Color(0xFF142426),
    onSurface: _darkInk,
    onSurfaceVariant: Color(0xFFAFC0C1),
    surfaceContainerLow: Color(0xFF0A1213),
    surfaceContainerHighest: Color(0xFF2C4143),
    outline: Color(0xFF879B9D),
    outlineVariant: Color(0xFF2C4143),
    error: Color(0xFFFFB4AB),
    onError: Color(0xFF690005),
    inverseSurface: _darkTint,
    onInverseSurface: _darkInk,
    scrim: _scrim,
  );
}

/// The colours a [ColorScheme] has no name for.
@immutable
class LookShades extends ThemeExtension<LookShades> {
  const LookShades._({
    required this.teal,
    required this.messageAccent,
    required this.switchOff,
  });

  /// Light.
  static const light = LookShades._(
    teal: _teal,
    messageAccent: _tealSoft,
    switchOff: Color(0xFF6B7C7E),
  );

  /// Dark.
  static const dark = LookShades._(
    teal: Color(0xFF0A4447),
    messageAccent: _darkAccent,
    switchOff: Color(0xFF6B7C7E),
  );

  /// The shades where [context] is. It needs a `LookScope` above.
  static LookShades of(BuildContext context) =>
      Theme.of(context).extension<LookShades>()!;

  /// The fill of a header and of the next prayer.
  final Color teal;

  /// Text and icons on [teal].
  Color get onTeal => _white;

  /// Second-level text on [teal].
  Color get tealSoft => _tealSoft;

  /// The icon and the button of a short message.
  final Color messageAccent;

  /// The track of a switch that is off.
  final Color switchOff;

  @override
  LookShades copyWith() => this;

  @override
  LookShades lerp(LookShades? other, double t) =>
      other == null || t < 0.5 ? this : other;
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
  /// The corners of cards, buttons, sheets and windows.
  static const double corner = 16;

  /// The corners of chips and small buttons.
  static const double smallCorner = 12;

  /// The smallest height and width of anything you can tap.
  static const double touch = 48;

  /// The smallest height of a list row.
  static const double row = 60;

  /// The icon of a row, and the space after it.
  static const double rowIcon = 24;

  /// Between a row's icon and its words.
  static const double rowGap = 14;

  /// The arrow at the end of a row.
  static const double arrow = 20;

  /// The smallest height of the main button.
  static const double button = 54;

  /// The smallest height of the other buttons.
  static const double lightButton = 50;

  /// The smallest height of a soft button.
  static const double softButton = 52;

  /// The smallest height of the title bar, under the status bar.
  static const double bar = 56;

  /// The same for the teal header.
  static const double tealBar = 64;

  /// The back arrow and the icons of the title bar.
  static const double barIcon = 26;

  /// The smallest height of a bottom tab.
  static const double tab = 63;

  /// The icon of a bottom tab.
  static const double tabIcon = 25;

  /// The teal mark on the open tab and on a sheet.
  static const Size mark = Size(44, 5);

  /// A switch's track, and its round knob.
  static const Size switchTrack = Size(54, 32);

  /// The knob of a switch.
  static const double switchKnob = 26;

  /// The smallest height of a short message.
  static const double message = 58;

  /// The icon of an empty or error state.
  static const double stateIcon = 64;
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
/// needs no download. Religious text in Arabic has three styles below.
abstract final class LookType {
  /// A large time or countdown.
  static const double display = 40;

  /// A large screen title, and the title of a full-page state.
  static const double screenTitle = 28;

  /// The title of a sheet or a window.
  static const double title = 24;

  /// The title bar, and the heading of a card.
  static const double heading = 20;

  /// The main button, and the text of a full-page state.
  static const double large = 18;

  /// Rows, the other buttons and the text of windows and messages.
  static const double row = 17;

  /// Running text, notes under a row and tab labels. Nothing is smaller.
  static const double body = 16;

  /// The Uthman font, under its name in pubspec.yaml.
  static const scriptureFont = 'LookScripture';

  /// The dhikr of azkar after prayer and of tasbeeh, and nothing else: the
  /// Uthman font.
  static const scripture = TextStyle(
    fontFamily: scriptureFont,
    fontSize: 24,
    height: 1.9,
    letterSpacing: 0,
  );

  /// The dua of Hisn al-Muslim and istikhara, in the phone's own fonts.
  static const dua = TextStyle(
    fontFamily: 'Noto Naskh Arabic',
    fontFamilyFallback: ['Geeza Pro'],
    fontSize: 26,
    height: 1.95,
    letterSpacing: 0,
  );

  /// The ayat and the words to say of Hajj and Umrah.
  static const ayah = TextStyle(
    fontFamily: 'Geeza Pro',
    fontFamilyFallback: ['Noto Naskh Arabic'],
    fontSize: 24,
    height: 2.2,
    letterSpacing: 0,
  );
}
