import 'package:islam_app/domain/model/choose_location.dart';

/// The country code of a place picked from the list.
extension ChooseLocationCountryCode on ChooseLocation {
  /// The ISO 3166-1 alpha-2 code, read from the flag: a flag emoji is the two
  /// letters of the code. Empty for "Other", which has no flag.
  String get isoCountryCode {
    const int firstLetter = 0x1F1E6; // Regional indicator "A".
    const int lastLetter = 0x1F1FF;

    final letters = flag.runes.toList();
    if (letters.length != 2 ||
        letters.any((rune) => rune < firstLetter || rune > lastLetter)) {
      return "";
    }
    return String.fromCharCodes(
      letters.map((rune) => rune - firstLetter + "A".codeUnitAt(0)),
    );
  }
}
