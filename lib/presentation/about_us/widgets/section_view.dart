import 'package:flutter/material.dart';
import 'package:islam_app/presentation/about_us/widgets/about_page.dart';

/// One section of a legal page: its title and its paragraphs.
class LegalSection {
  const LegalSection(this.title, this.paragraphs);

  final String title;
  final List<String> paragraphs;
}

/// A calm reading page: numbered sections with a line between them. No
/// paragraph has a line limit, and the text grows with the phone's text size.
class LegalPage extends StatelessWidget {
  const LegalPage({super.key, required this.title, required this.sections});

  final String title;
  final List<LegalSection> sections;

  @override
  Widget build(BuildContext context) {
    return AboutPage(
      title: title,
      textLimit: 2,
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (int index, LegalSection section) in sections.indexed)
              _SectionView(section: section, divided: index > 0),
          ],
        ),
      ),
    );
  }
}

class _SectionView extends StatelessWidget {
  const _SectionView({required this.section, required this.divided});

  final LegalSection section;

  /// A line above, between this section and the one before.
  final bool divided;

  @override
  Widget build(BuildContext context) {
    final AboutColors look = AboutColors.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (divided) Divider(height: 33, thickness: 1, color: look.line),
        Semantics(
          header: true,
          child: Text(
            section.title,
            style: AboutColors.text(
              18,
              look.accent,
              weight: FontWeight.w700,
              height: 1.5,
            ),
          ),
        ),
        for (final String paragraph in section.paragraphs)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              paragraph,
              style: AboutColors.text(16, look.ink, height: 1.7),
            ),
          ),
      ],
    );
  }
}
