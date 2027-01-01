import 'package:islam_app/domain/model/quran_prints.dart';

/// The three parts of the Mushafs screen: the copy being read, the other copies
/// on the phone, and the copies still to download.
class QuranShelf {
  const QuranShelf._(this.current, this.onPhone, this.toDownload);

  /// The chosen copy, or null when none is chosen, its file is not on the phone,
  /// or it is no longer in the list.
  final QuranPrints? current;

  /// Downloaded copies other than [current].
  final List<QuranPrints> onPhone;

  /// Copies whose file is not on the phone.
  final List<QuranPrints> toDownload;

  /// Sorts [prints] into the three parts and keeps their order.
  ///
  /// [downloaded] holds the file names found on the phone, and [chosen] the file
  /// name of the copy the reader opens. A copy without a file name is left out,
  /// because it can be neither downloaded nor opened.
  factory QuranShelf.from({
    required List<QuranPrints> prints,
    required Iterable<String> downloaded,
    required String? chosen,
  }) {
    final files = downloaded.toSet();
    QuranPrints? current;
    final onPhone = <QuranPrints>[];
    final toDownload = <QuranPrints>[];

    for (final print in prints) {
      final name = print.fieldName ?? '';
      if (name.isEmpty) continue;

      if (!files.contains(name)) {
        toDownload.add(print);
      } else if (name == chosen && current == null) {
        current = print;
      } else {
        onPhone.add(print);
      }
    }

    return QuranShelf._(current, onPhone, toDownload);
  }
}
