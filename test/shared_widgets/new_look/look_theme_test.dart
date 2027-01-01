import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:islam_app/shared_widgets/new_look/look_theme.dart';
import 'package:islam_app/shared_widgets/new_look/look_tokens.dart';

/// How readable [a] is on [b], from 1 to 21. Text needs 4.5.
double _contrast(Color a, Color b) {
  final double first = a.computeLuminance();
  final double second = b.computeLuminance();
  return (max(first, second) + 0.05) / (min(first, second) + 0.05);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the Arabic font of religious text is inside the app', () async {
    final List<dynamic> fonts =
        jsonDecode(await rootBundle.loadString('FontManifest.json'))
            as List<dynamic>;
    final Iterable<String> families = fonts.map(
      (font) => (font as Map<String, dynamic>)['family'] as String,
    );

    expect(families, contains(LookType.scripture.fontFamily));
  });

  test('the colours are the drawn ones', () {
    const ColorScheme light = LookColors.light;
    expect(
      [
        light.primary,
        light.primaryContainer,
        light.surfaceContainerLow,
        light.surface,
        light.onPrimary,
        light.onSurface,
        light.onSurfaceVariant,
        light.outlineVariant,
        LookShades.light.teal,
        LookShades.light.tealSoft,
      ],
      const [
        Color(0xFF0B5C60),
        Color(0xFFDDEBEB),
        Color(0xFFF5F6F7),
        Color(0xFFFFFFFF),
        Color(0xFFFFFFFF),
        Color(0xFF14292B),
        Color(0xFF47595B),
        Color(0xFFDCE3E4),
        Color(0xFF0B5C60),
        Color(0xFFCFE6E6),
      ],
    );
    // In dark the teal of text and the teal of a header differ.
    expect(LookColors.dark.primary, const Color(0xFF8FCFCF));
    expect(LookShades.dark.teal, const Color(0xFF0A4447));
  });

  test('nothing is smaller than 16, and lines share their space evenly', () {
    final TextTheme text = lookTheme(Brightness.light).textTheme;
    for (final TextStyle? style in [
      text.bodyLarge,
      text.bodyMedium,
      text.bodySmall,
      text.titleSmall,
      text.labelLarge,
      text.labelMedium,
      text.labelSmall,
    ]) {
      expect(style!.fontSize, greaterThanOrEqualTo(16));
      expect(style.leadingDistribution, TextLeadingDistribution.even);
    }
  });

  for (final Brightness brightness in Brightness.values) {
    test('buttons, the title bar and windows write in the same font as the '
        'rest (${brightness.name})', () {
      final ThemeData theme = lookTheme(brightness);
      final String? font = theme.textTheme.bodyLarge!.fontFamily;

      expect(font, isNotNull);
      for (final TextStyle? style in [
        theme.appBarTheme.titleTextStyle,
        theme.filledButtonTheme.style!.textStyle!.resolve({}),
        theme.outlinedButtonTheme.style!.textStyle!.resolve({}),
        theme.textButtonTheme.style!.textStyle!.resolve({}),
        theme.dialogTheme.titleTextStyle,
        theme.dialogTheme.contentTextStyle,
      ]) {
        expect(style!.fontFamily, font);
      }
    });

    test('every text colour is readable (${brightness.name})', () {
      final ThemeData theme = lookTheme(brightness);
      final ColorScheme c = theme.colorScheme;
      final Color page = theme.scaffoldBackgroundColor;
      final LookShades shades = theme.extension<LookShades>()!;

      final Map<String, (Color, Color)> pairs = {
        'text on a card': (c.onSurface, c.surface),
        'text on the page': (c.onSurface, page),
        'a note on a card': (c.onSurfaceVariant, c.surface),
        'a note on the page': (c.onSurfaceVariant, page),
        'a note on a marked row': (c.onSurfaceVariant, c.primaryContainer),
        'text on a marked row': (c.onPrimaryContainer, c.primaryContainer),
        'the main button': (c.onPrimary, c.primary),
        'a light button': (c.primary, c.surface),
        'the delete button': (c.onError, c.error),
        'the short message': (c.onInverseSurface, c.inverseSurface),
        'the title bar': (
          theme.appBarTheme.foregroundColor!,
          theme.appBarTheme.backgroundColor!,
        ),
        'the teal header': (shades.onTeal, shades.teal),
        'second words on teal': (shades.tealSoft, shades.teal),
        'the button of a short message': (
          shades.messageAccent,
          c.inverseSurface,
        ),
        'teal words on a marked row': (c.primary, c.primaryContainer),
      };

      for (final MapEntry<String, (Color, Color)> pair in pairs.entries) {
        expect(
          _contrast(pair.value.$1, pair.value.$2),
          greaterThanOrEqualTo(4.5),
          reason: pair.key,
        );
      }
    });

    test('no letter spacing, which pulls Arabic apart (${brightness.name})', () {
      final TextTheme text = lookTheme(brightness).textTheme;
      for (final TextStyle? style in [
        text.displayLarge,
        text.displayMedium,
        text.displaySmall,
        text.headlineLarge,
        text.headlineMedium,
        text.headlineSmall,
        text.titleLarge,
        text.titleMedium,
        text.titleSmall,
        text.bodyLarge,
        text.bodyMedium,
        text.bodySmall,
        text.labelLarge,
        text.labelMedium,
        text.labelSmall,
      ]) {
        expect(style!.letterSpacing, 0);
      }
      expect(LookType.scripture.letterSpacing, 0);
    });
  }
}
