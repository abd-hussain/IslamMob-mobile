import 'dart:io';
import 'dart:math';

import 'package:pdfx/pdfx.dart';

/// The one place that decides whether a Mushaf file on the phone is complete.
///
/// Whatever downloads a copy writes it to [partOf] and hands it to [keep].
/// Whatever lists or opens a copy asks [isWhole] first.
///
/// The list the app reads today gives no size and no SHA-256, so a file damaged
/// in the middle can't be recognised yet. The server's `pdf.size_bytes` is
/// passed as `sizeBytes`; its `pdf.sha256` belongs in [keep] too, once the app
/// reads the server (docs/api.md of the backend, section 7).
abstract final class MushafFile {
  /// Where a download is written until it has passed.
  static String partOf(String path) => '$path.part';

  /// Whether [file] looks like a whole PDF: it begins like one, it ends like
  /// one, and it has [sizeBytes] bytes when that is known.
  ///
  /// It reads only the two ends, so it is quick on old phones. Copies that
  /// version 2.1.0 downloaded pass it too, unless their download was cut off.
  static bool isWhole(File file, {int? sizeBytes}) {
    RandomAccessFile? reader;
    try {
      if (!file.existsSync()) return false;
      final int length = file.lengthSync();
      if (sizeBytes != null && length != sizeBytes) return false;

      reader = file.openSync();
      final head = String.fromCharCodes(reader.readSync(min(length, 1024)));
      // Wider than a PDF needs, so a whole copy with something added after its
      // end is not refused.
      reader.setPositionSync(max(0, length - 64 * 1024));
      final tail = String.fromCharCodes(reader.readSync(min(length, 64 * 1024)));
      return head.contains('%PDF-') && tail.contains('%%EOF');
    } on FileSystemException {
      return false;
    } finally {
      reader?.closeSync();
    }
  }

  /// Gives the finished download [part] its name [path], replacing an older
  /// file, only when it is whole and the reader's PDF engine can open it.
  /// Otherwise deletes it and returns false.
  static Future<bool> keep(
    File part,
    String path, {
    int? sizeBytes,
    Future<bool> Function(String path) opens = opensAsPdf,
  }) async {
    if (isWhole(part, sizeBytes: sizeBytes) && await opens(part.path)) {
      await part.rename(path);
      return true;
    }
    if (part.existsSync()) part.deleteSync();
    return false;
  }

  /// Whether the PDF engine opens [path] and finds pages in it.
  static Future<bool> opensAsPdf(String path) async {
    try {
      final PdfDocument document = await PdfDocument.openFile(path);
      final int pages = document.pagesCount;
      await document.close();
      return pages > 0;
    } catch (_) {
      return false;
    }
  }
}
