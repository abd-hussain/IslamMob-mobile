import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:islam_app/domain/model/quran_prints.dart';
import 'package:islam_app/domain/usecase/download_file_usecase.dart';
import 'package:islam_app/domain/usecase/quran_prints_usecase.dart';
import 'package:islam_app/my_app/locator.dart';
import 'package:islam_app/presentation/quran_prints/quran_shelf.dart';
import 'package:logger_manager/logger_manager.dart';

/// Where the list from the server stands.
enum QuranListStatus { loading, ready, offline, serverError }

/// What the Mushafs screen shows.
class QuranPrintsState {
  const QuranPrintsState({
    this.status = QuranListStatus.loading,
    this.prints = const [],
    this.sizes = const {},
    this.chosen = '',
    this.page = 1,
  });

  final QuranListStatus status;

  /// The server's list, or the one saved on the phone until it arrives.
  final List<QuranPrints> prints;

  /// The size in bytes of each copy that is on the phone, by file name.
  final Map<String, int> sizes;

  /// The file name of the copy the reader opens.
  final String chosen;

  /// The page the reader was on.
  final int page;

  QuranShelf get shelf => QuranShelf.from(
    prints: [
      // The copy being read stays on top, even when no details of it are
      // known: it was chosen before the app kept them, or it left the list.
      if (sizes.containsKey(chosen) &&
          !prints.any((print) => print.fieldName == chosen))
        QuranPrints(fieldName: chosen),
      ...prints,
    ],
    downloaded: sizes.keys,
    chosen: chosen,
  );
}

/// The list of Mushafs, for the screen and for the first setup.
class QuranPrintsCubit extends Cubit<QuranPrintsState> {
  QuranPrintsCubit() : super(const QuranPrintsState());

  final QuranPrintsUsecase _usecase = locator<QuranPrintsUsecase>();
  final DownloadFileUsecase _files = locator<DownloadFileUsecase>();

  /// How long the server may take before the screen says it isn't answering.
  static const Duration patience = Duration(seconds: 20);

  /// Shows what the phone knows, then asks the server.
  Future<void> load() async {
    await _show(QuranListStatus.loading, _usecase.savedPrints());

    var prints = <QuranPrints>[];
    try {
      // The check can hang too, on a network that leads nowhere.
      if (!await _usecase.isOnline().timeout(patience)) {
        return _show(QuranListStatus.offline, state.prints);
      }
      // The step or the screen can close while the check is still running.
      if (isClosed) return;

      prints = await _usecase.getQuranPrints().timeout(patience);
    } catch (error) {
      LoggerManagerBase.logErrorMessage(
        error: error,
        message: 'The Quran copies could not be listed',
      );
    }

    // An empty list is how a failed request arrives.
    if (prints.isEmpty) {
      return _show(QuranListStatus.serverError, state.prints);
    }
    await _usecase.savePrints(prints);
    await _show(QuranListStatus.ready, prints);
  }

  /// Looks at the files again, after a download.
  Future<void> refresh() => _show(state.status, state.prints);

  bool _choosing = false;

  /// Makes [print] the copy to read. False while a choice is still being saved,
  /// so that two quick taps don't close two screens.
  Future<bool> use(QuranPrints print) async {
    if (_choosing) return false;
    _choosing = true;
    try {
      await _usecase.use(print);
      return true;
    } finally {
      _choosing = false;
    }
  }

  String languageName(QuranPrints print) =>
      _usecase.getLanguageNameByCode(print.language ?? '');

  Future<void> _show(QuranListStatus status, List<QuranPrints> prints) async {
    if (isClosed) return;

    final String chosen = _usecase.chosenCopy();
    final sizes = <String, int>{};
    for (final name in {
      chosen,
      for (final print in prints) print.fieldName ?? '',
    }) {
      final int? size = await _files.fileSize(name);
      if (size != null) sizes[name] = size;
    }
    if (isClosed) return;

    emit(
      QuranPrintsState(
        status: status,
        prints: prints,
        sizes: sizes,
        chosen: chosen,
        page: _usecase.savedPage(),
      ),
    );
  }
}
