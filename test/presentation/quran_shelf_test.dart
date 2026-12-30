import 'package:flutter_test/flutter_test.dart';
import 'package:islam_app/domain/model/quran_prints.dart';
import 'package:islam_app/presentation/quran_prints/quran_shelf.dart';

List<QuranPrints> _prints(List<String> names) => [
  for (final name in names) QuranPrints(fieldName: name),
];

List<String?> _names(List<QuranPrints> prints) => [
  for (final print in prints) print.fieldName,
];

void main() {
  test('puts each copy in one part and keeps the order', () {
    final shelf = QuranShelf.from(
      prints: _prints(['a', 'b', 'c', 'd']),
      downloaded: ['a', 'c', 'd'],
      chosen: 'c',
    );

    expect(shelf.current?.fieldName, 'c');
    expect(_names(shelf.onPhone), ['a', 'd']);
    expect(_names(shelf.toDownload), ['b']);
  });

  test('a new phone has only copies to download', () {
    final shelf = QuranShelf.from(
      prints: _prints(['a', 'b']),
      downloaded: [],
      chosen: '',
    );

    expect(shelf.current, isNull);
    expect(shelf.onPhone, isEmpty);
    expect(_names(shelf.toDownload), ['a', 'b']);
  });

  test('a chosen copy whose file is gone has to be downloaded again', () {
    final shelf = QuranShelf.from(
      prints: _prints(['a', 'b']),
      downloaded: ['b'],
      chosen: 'a',
    );

    expect(shelf.current, isNull);
    expect(_names(shelf.onPhone), ['b']);
    expect(_names(shelf.toDownload), ['a']);
  });

  test('downloaded copies stay usable when the chosen one left the list', () {
    final shelf = QuranShelf.from(
      prints: _prints(['b']),
      downloaded: ['a', 'b'],
      chosen: 'a',
    );

    expect(shelf.current, isNull);
    expect(_names(shelf.onPhone), ['b']);
  });

  test('a copy without a file name is left out', () {
    final shelf = QuranShelf.from(
      prints: [QuranPrints(), QuranPrints(fieldName: '')],
      downloaded: [''],
      chosen: '',
    );

    expect(shelf.current, isNull);
    expect(shelf.onPhone, isEmpty);
    expect(shelf.toDownload, isEmpty);
  });
}
