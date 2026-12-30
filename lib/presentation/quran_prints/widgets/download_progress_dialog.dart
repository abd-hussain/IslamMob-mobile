import 'package:dio/dio.dart';
import 'package:firebase_manager/firebase_manager.dart';
import 'package:flutter/material.dart';
import 'package:islam_app/domain/usecase/download_file_usecase.dart';
import 'package:islam_app/l10n/gen/app_localizations.dart';
import 'package:islam_app/my_app/locator.dart';

/// A dialog widget that displays download progress for file downloads.
///
/// This dialog shows a progress bar, percentage indicator, and cancel button
/// while downloading files. It automatically starts the download when created
/// and provides callbacks for completion. When the download fails it says so
/// and offers to try again. The dialog includes Firebase Analytics tracking and
/// proper cancellation handling.
class DownloadProgressDialog extends StatefulWidget {
  /// The URL of the file to download.
  ///
  /// This should be a valid HTTP/HTTPS URL pointing to the file
  /// that needs to be downloaded.
  final String fileUrl;

  /// The filename with extension for the downloaded file.
  ///
  /// This will be used as the local filename when saving the
  /// downloaded file to the device storage.
  final String fileNameWithExtension;

  /// Callback function called when the download completes successfully.
  ///
  /// This function receives the local file path as a parameter,
  /// allowing the caller to handle the downloaded file.
  final Function(String) filePathCallback;

  /// Creates a [DownloadProgressDialog] with the specified download parameters.
  ///
  /// All parameters are required:
  /// - [fileUrl]: The URL of the file to download
  /// - [fileNameWithExtension]: The local filename for the downloaded file
  /// - [filePathCallback]: Callback to handle the downloaded file path
  const DownloadProgressDialog({
    super.key,
    required this.fileUrl,
    required this.fileNameWithExtension,
    required this.filePathCallback,
  });

  @override
  State<DownloadProgressDialog> createState() => _DownloadProgressDialogState();
}

class _DownloadProgressDialogState extends State<DownloadProgressDialog> {
  /// From 0 to 1, or null while the size of the file isn't known.
  double? progress = 0;
  bool failed = false;
  late CancelToken cancelToken;

  @override
  void initState() {
    super.initState();
    _startDownload();
  }

  @override
  void dispose() {
    if (!cancelToken.isCancelled) {
      cancelToken.cancel(); // Ensure download is canceled if widget is disposed
    }
    super.dispose();
  }

  void _startDownload() {
    final DownloadFileUsecase downloadFileUsecase =
        locator<DownloadFileUsecase>();
    final CancelToken token = cancelToken = CancelToken();

    downloadFileUsecase.startDownloading(
      fileUrl: widget.fileUrl,
      fileNameWithExtension: widget.fileNameWithExtension,
      progressCallback: (receivedBytes, totalBytes) {
        if (mounted) {
          setState(() {
            progress = totalBytes > 0 ? receivedBytes / totalBytes : null;
          });
        }
      },
      finishCallback: (path) {
        // Cancel has already closed the window: closing again would close the
        // screen under it.
        if (mounted && !token.isCancelled) {
          widget.filePathCallback(path);
          Navigator.pop(context);
        }
      },
      errorCallback: () {
        if (mounted) setState(() => failed = true);
      },
      cancelToken: token, // Pass the cancel token to manage cancellation
    );
  }

  void _retry() {
    setState(() {
      failed = false;
      progress = 0;
    });
    _startDownload();
  }

  void _cancel() {
    FirebaseAnalyticsRepository.logEvent(name: "QuranPrintsScreenCancelButton");
    cancelToken.cancel(); // Cancel the download when pressing Cancel
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final localize = IslamMobLocalizations.of(context);
    final double? done = progress;

    return AlertDialog(
      // So Cancel can be reached with large text on a small phone.
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            liveRegion: true,
            child: Text(
              failed
                  ? localize.quranPrintsDownloadFailed
                  : localize.downloading,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ),
          if (!failed) ...[
            const SizedBox(height: 16),
            LinearProgressIndicator(value: done, minHeight: 10),
            if (done != null) ...[
              const SizedBox(height: 8),
              Text(
                "${(done * 100).toInt()}%",
                textDirection: TextDirection.ltr,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
            const SizedBox(height: 16),
            Text(
              localize.downloadpopupmessage,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 14),
            ),
          ],
          const SizedBox(height: 16),
          if (failed)
            OutlinedButton(
              onPressed: _retry,
              child: Text(
                localize.quranPrintsTryAgain,
                textAlign: TextAlign.center,
              ),
            ),
          TextButton(
            onPressed: _cancel,
            child: Text(localize.cancel, textAlign: TextAlign.center),
          ),
        ],
      ),
    );
  }
}
