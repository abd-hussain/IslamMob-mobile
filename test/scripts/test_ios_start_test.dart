@TestOn('mac-os || linux')
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// Stand-ins for Apple's tools and Flutter. Shell functions come before real programs,
// so no simulator and no Xcode is touched.
const _standIns = r'''
xcrun() { cat "$DEVICES_JSON"; }
flutter_stand_in() { echo "flutter $*" >> "$CALLS"; }
xcodebuild() {
  echo "xcodebuild $*" >> "$CALLS"
  case "$*" in *"-scheme $FAILING_SCHEME "*) return 65 ;; esac
}
export -f xcrun flutter_stand_in xcodebuild
bash scripts/test_ios_start.sh "$@"
''';

Map<String, String> _phone(String name, String id, {bool booted = false}) =>
    {'name': name, 'udid': id, 'state': booted ? 'Booted' : 'Shutdown'};

void main() {
  late Directory folder;
  late File calls;

  setUp(() {
    folder = Directory.systemTemp.createTempSync('ios_start');
    calls = File('${folder.path}/calls');
    File('${folder.path}/devices.json').writeAsStringSync(
      jsonEncode({
        'devices': {
          'com.apple.CoreSimulator.SimRuntime.iOS-26-0': [
            _phone('iPhone 17', 'on-26', booted: true),
            _phone('iPad Air', 'ipad-26', booted: true),
          ],
          'com.apple.CoreSimulator.SimRuntime.iOS-26-2': [
            _phone('iPhone 17 Pro', 'newer-26'),
          ],
          'com.apple.CoreSimulator.SimRuntime.iOS-27-0': [
            _phone('iPhone 18', 'on-27', booted: true),
          ],
        },
      }),
    );
  });

  tearDown(() => folder.deleteSync(recursive: true));

  Future<ProcessResult> run({
    List<String> apps = const [],
    String failingScheme = 'none',
    String iosVersion = '',
  }) => Process.run(
    'bash',
    ['-c', _standIns, 'stand-ins', ...apps],
    environment: {
      'CALLS': calls.path,
      'DEVICES_JSON': '${folder.path}/devices.json',
      'FAILING_SCHEME': failingScheme,
      'FLUTTER': 'flutter_stand_in',
      'IOS_VERSION': iosVersion,
      'SIMULATOR': '',
    },
  );

  List<String> made(String tool) => calls.existsSync()
      ? calls.readAsLinesSync().where((line) => line.startsWith(tool)).toList()
      : [];

  test('tests both apps on the iPhone that is on, with iOS 26', () async {
    final result = await run();

    expect(result.exitCode, 0, reason: '${result.stderr}');
    expect(made('flutter'), [
      'flutter build ios --config-only --simulator --debug --flavor dev',
      'flutter build ios --config-only --simulator --debug',
    ]);
    expect(made('xcodebuild'), hasLength(2));
    expect(made('xcodebuild').first, contains('-scheme dev '));
    expect(made('xcodebuild').last, contains('-scheme Runner '));
    for (final call in made('xcodebuild')) {
      expect(call, contains('id=on-26 '));
      expect(call, contains('-only-testing:RunnerTests'));
    }
    expect(result.stdout, contains('dev: passed\nprod: passed'));
  });

  test('a failed app fails the command and the other is still tested', () async {
    final result = await run(failingScheme: 'dev');

    expect(result.exitCode, 1);
    expect(made('xcodebuild'), hasLength(2));
    expect(result.stdout, contains('dev: FAILED\nprod: passed'));
  });

  test('a failure of the store app also fails the command', () async {
    final result = await run(failingScheme: 'Runner');

    expect(result.exitCode, 1);
    expect(result.stdout, contains('dev: passed\nprod: FAILED'));
  });

  test('one app can be tested alone, on another iOS', () async {
    final result = await run(apps: ['prod'], iosVersion: '27');

    expect(result.exitCode, 0, reason: '${result.stderr}');
    expect(made('xcodebuild').single, contains('-scheme Runner '));
    expect(made('xcodebuild').single, contains('id=on-27 '));
  });

  test('stops with a message when no iPhone has that iOS', () async {
    final result = await run(iosVersion: '25');

    expect(result.exitCode, isNot(0));
    expect(result.stderr, contains('No iPhone simulator with iOS 25'));
    expect(made('xcodebuild'), isEmpty);
  });
}
