import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:islam_app/l10n/gen/app_localizations.dart';

/// One Mushaf: its sample page, what is known about it, and one button.
///
/// A line with no data is left out.
class QuranCopyCard extends StatelessWidget {
  const QuranCopyCard({
    super.key,
    required this.name,
    this.place = '',
    this.description = '',
    this.details = const [],
    this.sampleUrl = '',
    required this.actionLabel,
    required this.onAction,
  });

  final String name;

  /// Where the reader was, for the copy being read.
  final String place;

  final String description;

  /// Language and size, shown on one line.
  final List<String> details;

  final String sampleUrl;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final String facts = details.where((fact) => fact.isNotEmpty).join(' · ');

    return Card(
      // The sample page and the button stay separate for screen readers.
      semanticContainer: false,
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (sampleUrl.isNotEmpty) ...[
                  _SamplePage(url: sampleUrl, name: name),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, style: text.titleMedium),
                      for (final line in [place, description, facts])
                        if (line.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(line, style: text.bodyMedium),
                        ],
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
              onPressed: onAction,
              // A screen reader also says which copy the button is for.
              child: Text(
                actionLabel,
                semanticsLabel: '$actionLabel: $name',
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The small sample page. A tap shows it large.
class _SamplePage extends StatelessWidget {
  const _SamplePage({required this.url, required this.name});

  final String url;
  final String name;

  @override
  Widget build(BuildContext context) {
    final localize = IslamMobLocalizations.of(context);

    return Semantics(
      container: true,
      button: true,
      label: localize.quranPrintsSample(name),
      child: InkWell(
        onTap: () => showDialog<void>(
          context: context,
          builder: (_) => _LargeSamplePage(url: url),
        ),
        child: SizedBox(
          width: 72,
          height: 104,
          child: CachedNetworkImage(
            imageUrl: url,
            fit: BoxFit.contain,
            // Only the width, so the page keeps its shape.
            memCacheWidth: 240,
            placeholder: (_, _) => const Icon(Icons.menu_book_outlined),
            errorWidget: (_, _, _) => const Icon(Icons.menu_book_outlined),
          ),
        ),
      ),
    );
  }
}

/// The whole sample page, which can be zoomed, with «إغلاق».
class _LargeSamplePage extends StatelessWidget {
  const _LargeSamplePage({required this.url});

  final String url;

  @override
  Widget build(BuildContext context) {
    final localize = IslamMobLocalizations.of(context);

    return Dialog.fullscreen(
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: InteractiveViewer(
                  child: CachedNetworkImage(
                    imageUrl: url,
                    fit: BoxFit.contain,
                    placeholder: (_, _) =>
                        const Center(child: CircularProgressIndicator()),
                    errorWidget: (_, _, _) =>
                        const Center(child: Icon(Icons.error_outline)),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              FilledButton(
                style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
                onPressed: () => Navigator.of(context).pop(),
                child: Text(localize.close),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
