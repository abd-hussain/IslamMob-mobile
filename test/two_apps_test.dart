import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';

/// Islam Mob Dev must stay the same app as Islam Mob, apart from who it is.
/// See docs/two-apps.md.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const modes = ['Debug', 'Profile', 'Release'];

  group('iPhone', () {
    final project = File(
      'ios/Runner.xcodeproj/project.pbxproj',
    ).readAsStringSync();

    // What makes it a second app. Every other setting must be the same, so that
    // a change made for one app (such as a new minimum iOS) reaches both.
    const ownSettings = {
      'ADMOB_APP_ID',
      'APP_DISPLAY_NAME',
      'ASSETCATALOG_COMPILER_APPICON_NAME',
      'PRODUCT_BUNDLE_IDENTIFIER',
      'PROVISIONING_PROFILE_SPECIFIER',
    };

    for (final list in [
      'PBXProject "Runner"',
      'PBXNativeTarget "Runner"',
      'PBXNativeTarget "RunnerTests"',
    ]) {
      test('$list: the development settings follow the normal ones', () {
        final configurations = _configurations(project, list);

        for (final mode in modes) {
          final normal = Map.of(configurations[mode]!);
          final dev = Map.of(configurations['$mode-dev']!);
          normal.removeWhere((key, _) => ownSettings.contains(key));
          dev.removeWhere((key, _) => ownSettings.contains(key));

          expect(normal, isNotEmpty);
          expect(dev, normal, reason: '$mode-dev differs from $mode');
        }
      });
    }

    test('the two apps have their own name, ID, icon and ad account', () {
      final configurations = _configurations(
        project,
        'PBXNativeTarget "Runner"',
      );

      for (final mode in modes) {
        final normal = configurations[mode]!;
        final dev = configurations['$mode-dev']!;

        expect(normal['PRODUCT_BUNDLE_IDENTIFIER'], 'com.islammob.app');
        expect(dev['PRODUCT_BUNDLE_IDENTIFIER'], 'com.islammob.app.dev');
        expect(normal['APP_DISPLAY_NAME'], '"Islam Mob"');
        expect(dev['APP_DISPLAY_NAME'], '"Islam Mob Dev"');
        expect(normal['ASSETCATALOG_COMPILER_APPICON_NAME'], 'AppIcon');
        expect(dev['ASSETCATALOG_COMPILER_APPICON_NAME'], '"AppIcon-Dev"');
        expect(normal['ADMOB_APP_ID'], startsWith('"ca-app-pub-0120000896'));
        expect(dev['ADMOB_APP_ID'], startsWith('"ca-app-pub-3940256099'));
      }
    });

    test('CocoaPods builds each development setting like the normal one', () {
      final podfile = File('ios/Podfile').readAsStringSync();

      for (final (mode, kind) in [
        ('Debug', 'debug'),
        ('Profile', 'release'),
        ('Release', 'release'),
      ]) {
        expect(podfile, contains("'$mode' => :$kind,"));
        expect(podfile, contains("'$mode-dev' => :$kind,"));
        expect(
          File('ios/Flutter/$mode-dev.xcconfig').readAsStringSync(),
          contains('Pods-Runner.${mode.toLowerCase()}-dev.xcconfig'),
        );
      }
    });

    test('each scheme builds only its own app', () {
      List<String> configurationsOf(String scheme) =>
          RegExp('buildConfiguration = "([^"]+)"')
              .allMatches(
                File(
                  'ios/Runner.xcodeproj/xcshareddata/xcschemes/$scheme.xcscheme',
                ).readAsStringSync(),
              )
              .map((match) => match.group(1)!)
              .toList();

      expect(configurationsOf('dev'), isNotEmpty);
      expect(configurationsOf('dev'), everyElement(endsWith('-dev')));
      expect(configurationsOf('Runner'), isNotEmpty);
      expect(configurationsOf('Runner'), everyElement(isIn(modes)));
    });
  });

  group('Android', () {
    // The manifest shows ic_launcher. The band has to be solid: painted only
    // over the drawing, the word DEV could not be read.
    for (final density in ['mdpi', 'hdpi', 'xhdpi', 'xxhdpi', 'xxxhdpi']) {
      test('the development icon has its DEV band ($density)', () async {
        final file = File(
          'android/app/src/dev/res/mipmap-$density/ic_launcher.png',
        );
        final codec = await instantiateImageCodec(file.readAsBytesSync());
        final image = (await codec.getNextFrame()).image;
        final pixels = (await image.toByteData())!;

        // Left of the letters, inside the band, where the normal icon is empty.
        final x = (image.width * 0.08).round();
        final y = (image.height * 0.78).round();
        final offset = (y * image.width + x) * 4;

        expect(pixels.getUint8(offset + 3), 255, reason: 'see-through');
        expect(pixels.getUint8(offset), greaterThan(180), reason: 'red');
        expect(pixels.getUint8(offset + 1), inInclusiveRange(60, 110));
        expect(pixels.getUint8(offset + 2), lessThan(50), reason: 'blue');
      });
    }
  });
}

/// The build settings of one configuration list of the Xcode project, by name.
Map<String, Map<String, String>> _configurations(String project, String list) {
  final entries = RegExp(
    '/\\* Build configuration list for ${RegExp.escape(list)} \\*/ = \\{'
    r'.*?buildConfigurations = \((.*?)\);',
    dotAll: true,
  ).firstMatch(project)!.group(1)!;

  return {
    for (final entry in RegExp(r'(\w+) /\* ([\w-]+) \*/').allMatches(entries))
      entry.group(2)!: _buildSettings(project, entry.group(1)!),
  };
}

Map<String, String> _buildSettings(String project, String id) {
  final block = RegExp(
    '^\\t\\t$id /\\*[^\\n]*= \\{.*?buildSettings = \\{(.*?)^\\t\\t\\t\\};',
    dotAll: true,
    multiLine: true,
  ).firstMatch(project)!.group(1)!;

  return {
    for (final setting in RegExp(
      r'^\t{4}(\S+) = (\(\n.*?^\t{4}\)|[^\n]*);$',
      dotAll: true,
      multiLine: true,
    ).allMatches(block))
      setting.group(1)!: setting.group(2)!,
  };
}
