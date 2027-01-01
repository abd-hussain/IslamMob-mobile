import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The camera and photos requests, in English and in Arabic.
const _texts = {
  'NSCameraUsageDescription': (
    'IslamMob uses the camera to take pictures that you attach to the message '
        'you send us.',
    'يستخدم إسلام موب الكاميرا لالتقاط صور ترفقها بالرسالة التي ترسلها إلينا.',
  ),
  'NSPhotoLibraryUsageDescription': (
    'IslamMob uses the photos you choose to attach them to the message you '
        'send us.',
    'يستخدم إسلام موب الصور التي تختارها لإرفاقها بالرسالة التي ترسلها إلينا.',
  ),
};

/// The sentences of an `InfoPlist.strings` file, by key.
Map<String, String> _strings(String language) => {
  for (final match in RegExp(r'^"(\w+)" = "(.*)";$', multiLine: true).allMatches(
    File('ios/Runner/$language.lproj/InfoPlist.strings').readAsStringSync(),
  ))
    match.group(1)!: match.group(2)!,
};

String _plistValue(String key) {
  final plist = File('ios/Runner/Info.plist').readAsStringSync();
  return RegExp('<key>$key</key>\\s*<string>(.*)</string>')
      .firstMatch(plist)!
      .group(1)!;
}

void main() {
  test('the iPhone says what the camera and photos are for', () {
    final english = _strings('en');
    final arabic = _strings('ar');

    for (final MapEntry(:key, value: (en, ar)) in _texts.entries) {
      // Info.plist is what a phone in any other language shows.
      expect(_plistValue(key), en, reason: key);
      expect(english[key], en, reason: key);
      expect(arabic[key], ar, reason: key);
    }
  });

  // The two sentences name one use: pictures attached to a message to us.
  // Another screen that takes pictures has to be named in them too.
  test('only the report screen takes pictures', () {
    final users = [
      for (final file in Directory('lib').listSync(recursive: true))
        if (file is File &&
            file.readAsStringSync().contains('package:image_picker/'))
          file.path,
    ]..sort();

    expect(users, [
      'lib/presentation/report_suggestions/bloc/report_and_suggestion_bloc.dart',
      'lib/presentation/report_suggestions/widgets/attachments.dart',
      // An old field that no screen shows.
      'lib/shared_widgets/image_holder/image_holder_field.dart',
    ]);

    final shown = [
      for (final file in Directory('lib').listSync(recursive: true))
        if (file is File &&
            file.readAsStringSync().contains('image_holder_field.dart'))
          file.path,
    ];
    expect(shown, isEmpty);
  });
}
