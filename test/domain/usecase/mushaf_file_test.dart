import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:islam_app/domain/usecase/mushaf_file.dart';

/// Copies already on a phone, as version 2.1.0 could have left them.
void main() {
  late Directory folder;

  setUp(() async {
    folder = await Directory.systemTemp.createTemp('mushaf');
  });

  tearDown(() => folder.delete(recursive: true));

  File file(String content) =>
      File('${folder.path}/copy')..writeAsStringSync(content);

  /// Larger than the two ends that are read.
  final String pages = 'x' * (200 * 1024);

  test('a whole copy stays usable', () {
    expect(MushafFile.isWhole(file('%PDF-1.4\n$pages\n%%EOF')), isTrue);
    expect(MushafFile.isWhole(file('%PDF-1.4\n%%EOF\r\n')), isTrue);
  });

  test('something added after the end does not refuse a whole copy', () {
    final added = '\n' * 5000;

    expect(MushafFile.isWhole(file('%PDF-1.4\n$pages%%EOF$added')), isTrue);
  });

  test('a cut-off copy is not whole', () {
    expect(MushafFile.isWhole(file('%PDF-1.4\n$pages')), isFalse);
    // A PDF can carry an early end mark; it says nothing about the rest.
    expect(MushafFile.isWhole(file('%PDF-1.4\n%%EOF\n$pages')), isFalse);
  });

  test('an empty file, a web page, a folder and nothing are not whole', () {
    expect(MushafFile.isWhole(file('')), isFalse);
    expect(MushafFile.isWhole(file('<html>%%EOF</html>')), isFalse);
    expect(MushafFile.isWhole(File(folder.path)), isFalse);
    expect(MushafFile.isWhole(File('${folder.path}/none')), isFalse);
  });

  test('a listed size must match', () {
    final copy = file('%PDF-1.4\n%%EOF');

    expect(MushafFile.isWhole(copy, sizeBytes: copy.lengthSync()), isTrue);
    expect(MushafFile.isWhole(copy, sizeBytes: copy.lengthSync() + 1), isFalse);
  });
}
