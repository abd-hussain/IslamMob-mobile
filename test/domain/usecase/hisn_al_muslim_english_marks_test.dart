import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The English of Hisn Al-Muslim was scanned from a book, and the signs after
/// the Prophet's ﷺ name and a companion's name came out as broken characters.
void main() {
  final String texts = File(
    'assets/json/hisn_al_muslim.json',
  ).readAsStringSync();

  test('no broken honorific signs are left', () {
    expect(texts, isNot(contains('§')));
    expect(texts, isNot(contains('«fe')));
  });

  test('the words of respect stand in the morning and evening azkar', () {
    const narration =
        'Abu Hurayrah (may Allah be pleased with him) narrated that the '
        'Prophet (ﷺ) said:';

    expect(narration.allMatches(texts), hasLength(2));
    expect('the Prophet ﷺ (Marfu1)'.allMatches(texts), hasLength(2));
  });
}
