import 'dart:async';

import 'package:firebase_manager/firebase_manager.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:islam_app/domain/extensions/localization.dart';
import 'package:islam_app/domain/model/quran_prints.dart';
import 'package:islam_app/domain/usecase/quran_referances_usecase.dart';
import 'package:islam_app/domain/usecase/storage_permission_usecase.dart';
import 'package:islam_app/l10n/gen/app_localizations.dart';
import 'package:islam_app/presentation/quran_prints/bloc/quran_prints_cubit.dart';
import 'package:islam_app/presentation/quran_prints/widgets/download_progress_dialog.dart';
import 'package:islam_app/presentation/quran_prints/widgets/quran_copy_card.dart';
import 'package:islam_app/presentation/quran_prints/widgets/quran_print_list_shimmer.dart';
import 'package:islam_app/shared_widgets/custom_toast.dart';

/// The Mushafs in three parts: the one being read, the others on the phone and
/// those to download. The Mushafs screen and the first setup both show it.
class QuranShelfView extends StatelessWidget {
  const QuranShelfView({
    super.key,
    required this.onChosen,
    this.onContinue,
    this.intro,
  });

  /// What the list is for, above it. It scrolls with the list.
  final String? intro;

  /// Called after another copy became the one to read.
  final VoidCallback onChosen;

  /// What «متابعة القراءة» does. Without it, as in the first setup, the button
  /// of the copy being read says «استخدام» and counts as choosing it.
  final VoidCallback? onContinue;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return BlocProvider(
      create: (_) => QuranPrintsCubit()..load(),
      // Today's teal for the buttons, until the screen moves into the shared
      // new-look page.
      child: Theme(
        data: theme.copyWith(
          colorScheme: theme.colorScheme.copyWith(
            primary: const Color(0xff008480),
          ),
        ),
        child: BlocBuilder<QuranPrintsCubit, QuranPrintsState>(
          builder: _buildList,
        ),
      ),
    );
  }

  Widget _buildList(BuildContext context, QuranPrintsState state) {
    final localize = IslamMobLocalizations.of(context);
    final cubit = context.read<QuranPrintsCubit>();
    final shelf = state.shelf;
    final current = shelf.current;
    final bool loading = state.status == QuranListStatus.loading;
    final bool nothingOnPhone = current == null && shelf.onPhone.isEmpty;

    if (loading && nothingOnPhone) {
      return Semantics(
        label: localize.quranPrintsLoading,
        child: const QuranListPrintsShimmer(),
      );
    }

    final String? problem = switch (state.status) {
      QuranListStatus.offline =>
        nothingOnPhone
            ? localize.quranPrintsOfflineEmpty
            : localize.quranPrintsOffline,
      QuranListStatus.serverError => localize.quranPrintsServerError,
      QuranListStatus.loading || QuranListStatus.ready => null,
    };

    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        if (intro != null)
          Padding(
            padding: const EdgeInsets.all(8),
            child: Text(
              intro!,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
          ),
        if (problem != null)
          _Problem(
            title: state.status == QuranListStatus.offline
                ? localize.internetconnection
                : null,
            message: problem,
            onRetry: cubit.load,
          ),
        if (current != null) ...[
          _Heading(localize.quranPrintsReadingNow),
          _card(
            context,
            state,
            current,
            place: _place(localize, state.page),
            actionLabel: onContinue == null
                ? localize.use
                : localize.quranPrintsContinue,
            onAction: () => _keep(context, current),
          ),
        ],
        if (shelf.onPhone.isNotEmpty) ...[
          _Heading(localize.quranPrintsOnPhone),
          for (final print in shelf.onPhone)
            _card(
              context,
              state,
              print,
              actionLabel: localize.use,
              onAction: () => _use(context, state, print),
            ),
        ],
        if (state.status == QuranListStatus.ready && nothingOnPhone)
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              localize.quranPrintsNoneYet,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
        // Without the server there is nothing to download.
        if (state.status == QuranListStatus.ready &&
            shelf.toDownload.isNotEmpty) ...[
          _Heading(localize.quranPrintsToDownload),
          for (final print in shelf.toDownload)
            _card(
              context,
              state,
              print,
              actionLabel: localize.download,
              onAction: () => _download(context, print),
            ),
        ],
        if (loading)
          Padding(
            padding: const EdgeInsets.all(16),
            child: Center(
              child: CircularProgressIndicator(
                semanticsLabel: localize.quranPrintsLoading,
              ),
            ),
          ),
      ],
    );
  }

  Widget _card(
    BuildContext context,
    QuranPrintsState state,
    QuranPrints print, {
    String place = '',
    required String actionLabel,
    required VoidCallback onAction,
  }) {
    final localize = IslamMobLocalizations.of(context);
    final int? size = state.sizes[print.fieldName];

    return QuranCopyCard(
      key: ValueKey(print.fieldName),
      name: _name(localize, print),
      place: place,
      description: print.description ?? '',
      details: [
        context.read<QuranPrintsCubit>().languageName(print),
        // Only a copy on the phone has a size the app knows.
        if (size != null)
          localize.quranPrintsSize((size / (1024 * 1024)).toStringAsFixed(1)),
      ],
      sampleUrl: print.previewImage ?? '',
      actionLabel: actionLabel,
      onAction: onAction,
    );
  }

  String _name(IslamMobLocalizations localize, QuranPrints print) {
    final String name = print.nameReferance ?? '';
    return name.isEmpty ? localize.quranPrintsYourCopy : name;
  }

  /// The surah and page last read, or nothing before anything was read.
  String _place(IslamMobLocalizations localize, int page) {
    if (page <= 1) return '';

    final String surah = localize.getLocalizedString(
      QuranReferancesUsecase.getSurahReferenceNameFromPageNumber(page),
    );
    return surah.isEmpty
        ? localize.quranPrintsPageOnly(page)
        : localize.quranPrintsPlace(surah, page);
  }

  /// Goes on with the copy already being read.
  Future<void> _keep(BuildContext context, QuranPrints current) async {
    // Takes the list's page numbers again, in case they were corrected.
    if (current.sorahToPageNumbers?.isNotEmpty ?? false) {
      await context.read<QuranPrintsCubit>().use(current);
    }
    if (context.mounted) (onContinue ?? onChosen)();
  }

  Future<void> _use(
    BuildContext context,
    QuranPrintsState state,
    QuranPrints print,
  ) async {
    final localize = IslamMobLocalizations.of(context);
    final cubit = context.read<QuranPrintsCubit>();

    // Ask only when there is a copy to switch away from.
    if (state.shelf.current != null) {
      final bool? change = await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          scrollable: true,
          title: Text(localize.quranPrintsSwitchTitle),
          content: Text(
            [
              localize.quranPrintsSwitchBody(_name(localize, print)),
              if (state.page > 1) localize.quranPrintsSwitchPage(state.page),
            ].join('\n\n'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialog).pop(false),
              child: Text(localize.cancel),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialog).pop(true),
              child: Text(localize.use),
            ),
          ],
        ),
      );
      if (change != true) return;
    }

    await cubit.use(print);
    // Not awaited: the log can wait a long time on a bad network.
    unawaited(
      FirebaseAnalyticsRepository.logEvent(
        name: "use_file",
        parameters: {"file": print.fieldName ?? ""},
      ),
    );
    if (context.mounted) onChosen();
  }

  Future<void> _download(BuildContext context, QuranPrints print) async {
    final cubit = context.read<QuranPrintsCubit>();
    final localize = IslamMobLocalizations.of(context);
    final bool allowed =
        await StoragePermissionUseCase.requestStoragePermission();
    if (!context.mounted) return;

    if (!allowed) {
      CustomToast.showWarningToast(
        context: context,
        message: localize.downloadnopermission,
      );
      return;
    }

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => DownloadProgressDialog(
        fileUrl: print.attachmentLocation ?? '',
        fileNameWithExtension: print.fieldName!,
        filePathCallback: (_) => FirebaseAnalyticsRepository.logEvent(
          name: "download_file",
          parameters: {"file": print.fieldName ?? ""},
        ),
      ),
    );
    await cubit.refresh();
  }
}

/// The name of a part, which screen readers can jump to.
class _Heading extends StatelessWidget {
  const _Heading(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: Padding(
        padding: const EdgeInsetsDirectional.only(top: 12, bottom: 4),
        child: Text(title, style: Theme.of(context).textTheme.titleMedium),
      ),
    );
  }
}

/// Why the list is not there, with a way to try again.
class _Problem extends StatelessWidget {
  const _Problem({this.title, required this.message, required this.onRetry});

  final String? title;
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (title != null) ...[
              Text(
                title!,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 4),
            ],
            Semantics(
              liveRegion: true,
              child: Text(message, textAlign: TextAlign.center),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              style: OutlinedButton.styleFrom(minimumSize: const Size(48, 48)),
              onPressed: onRetry,
              child: Text(IslamMobLocalizations.of(context).titleofretry),
            ),
          ],
        ),
      ),
    );
  }
}
