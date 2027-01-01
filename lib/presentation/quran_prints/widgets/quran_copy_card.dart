import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:islam_app/l10n/gen/app_localizations.dart';

/// The corners of the buttons and of the panel of the copy being read.
const BorderRadius _corners = BorderRadius.all(Radius.circular(12));

/// One Mushaf: its sample page, what is known about it, and one button.
///
/// A line with no data is left out.
class QuranCopyCard extends StatelessWidget {
  const QuranCopyCard({
    super.key,
    required this.name,
    this.readingLabel,
    this.place = '',
    this.description = '',
    this.details = const [],
    this.sampleUrl = '',
    required this.actionLabel,
    required this.onAction,
    this.filled = false,
  });

  final String name;

  /// Given for the copy being read only. The card then becomes a tinted panel
  /// with this label inside and the name larger.
  final String? readingLabel;

  /// Where the reader was, for the copy being read.
  final String place;

  final String description;

  /// Language and size, shown on one line.
  final List<String> details;

  final String sampleUrl;
  final String actionLabel;
  final VoidCallback onAction;

  /// Only «متابعة القراءة» is filled; every other button is outlined.
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final TextTheme text = theme.textTheme;
    final Color teal = theme.colorScheme.primary;
    final String facts = details.where((fact) => fact.isNotEmpty).join(' · ');
    final bool current = readingLabel != null;

    const Size smallest = Size(48, 48);
    const shape = RoundedRectangleBorder(borderRadius: _corners);
    // A screen reader also says which copy the button is for.
    final Widget label = Text(
      actionLabel,
      semanticsLabel: '$actionLabel: $name',
      textAlign: TextAlign.center,
    );

    return Card(
      // The sample page and the button stay separate for screen readers.
      semanticContainer: false,
      margin: const EdgeInsets.symmetric(vertical: 6),
      color: current
          ? Color.alphaBlend(teal.withValues(alpha: 0.08), theme.cardColor)
          : null,
      elevation: current ? 0 : null,
      shape: current ? shape : null,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (current) ...[
              Semantics(
                header: true,
                child: Row(
                  children: [
                    Icon(Icons.menu_book, color: teal),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        readingLabel!,
                        style: text.titleSmall?.copyWith(color: teal),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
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
                      Text(
                        name,
                        style: current
                            ? text.titleMedium?.copyWith(fontSize: 24)
                            : text.titleMedium,
                      ),
                      for (final line in [description, facts])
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
            // Where the reader was, right above the button that goes back there.
            if (place.isNotEmpty) ...[
              Text(
                place,
                style: text.bodyLarge?.copyWith(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
            ],
            if (filled)
              FilledButton(
                style: FilledButton.styleFrom(
                  minimumSize: smallest,
                  shape: shape,
                ),
                onPressed: onAction,
                child: label,
              )
            else
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  minimumSize: smallest,
                  shape: shape,
                  side: BorderSide(color: teal),
                ),
                onPressed: onAction,
                child: label,
              ),
          ],
        ),
      ),
    );
  }
}

/// The small sample page. A tap shows it large, once its picture has arrived:
/// a picture that failed or is still loading has nothing to show.
class _SamplePage extends StatelessWidget {
  const _SamplePage({required this.url, required this.name});

  final String url;
  final String name;

  @override
  Widget build(BuildContext context) {
    final localize = IslamMobLocalizations.of(context);

    return SizedBox(
      width: 72,
      height: 104,
      child: CachedNetworkImage(
        imageUrl: url,
        // Only the width, so the page keeps its shape.
        memCacheWidth: 240,
        placeholder: (_, _) => const Icon(Icons.menu_book_outlined),
        errorWidget: (_, _, _) => const Icon(Icons.menu_book_outlined),
        imageBuilder: (context, image) => Semantics(
          container: true,
          button: true,
          label: localize.quranPrintsSample(name),
          child: InkWell(
            onTap: () => showDialog<void>(
              context: context,
              builder: (_) => _LargeSamplePage(url: url),
            ),
            child: Image(image: image, fit: BoxFit.contain),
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
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  shape: const RoundedRectangleBorder(borderRadius: _corners),
                  side: BorderSide(
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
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
