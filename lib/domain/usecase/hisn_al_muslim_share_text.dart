import 'package:islam_app/domain/model/hisn_al_muslim.dart';

/// The words to share from a Hisn Al-Muslim chapter: exactly what the screen
/// shows, with its count and its source.
class HisnAlMuslimShareText {
  /// [page] is the supplication on screen, for chapters that are counted one
  /// by one. [repetitionLabel] is the word the screen puts before the count.
  static String build(
    HisnAlMuslimModel item, {
    required bool isArabic,
    required int page,
    required String repetitionLabel,
  }) {
    String text(MultiLanguageString value) =>
        value.getText(isArabic: isArabic);

    final List<String> parts = switch (item.details) {
      HisnAlMuslimModelStateText(:final list, :final referance) => [
        ...list.map(text),
        ...referance.map(text),
      ],
      HisnAlMuslimModelStateCounter(:final list) => [
        text(list[page].descriptionTitle),
        text(list[page].description),
        if (list[page].showsCount)
          "$repetitionLabel : (${list[page].readCount})",
        ...list[page].references.map(text),
      ],
    };

    return parts.where((part) => part.trim().isNotEmpty).join("\n\n");
  }
}
