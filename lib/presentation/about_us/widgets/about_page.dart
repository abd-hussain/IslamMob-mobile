import 'package:flutter/material.dart';

// The new look of About, Privacy and Terms. The values are those of the shared
// new-look pieces (`shared_widgets/new_look/`), which are not on `dev` yet. Use
// those pieces here once they are.

/// The colours of the new look, light and dark.
class AboutColors {
  const AboutColors._({
    required this.teal,
    required this.page,
    required this.surface,
    required this.ink,
    required this.muted,
    required this.line,
    required this.accent,
  });

  final Color teal;
  final Color page;
  final Color surface;
  final Color ink;
  final Color muted;
  final Color line;
  final Color accent;

  /// Text and icons on [teal].
  Color get onTeal => const Color(0xFFFFFFFF);

  /// Second-level text on [teal].
  Color get tealSoft => const Color(0xFFCFE6E6);

  static const light = AboutColors._(
    teal: Color(0xFF0B5C60),
    page: Color(0xFFF5F6F7),
    surface: Color(0xFFFFFFFF),
    ink: Color(0xFF14292B),
    muted: Color(0xFF47595B),
    line: Color(0xFFDCE3E4),
    accent: Color(0xFF0B5C60),
  );

  static const dark = AboutColors._(
    teal: Color(0xFF0A4447),
    page: Color(0xFF0A1213),
    surface: Color(0xFF142426),
    ink: Color(0xFFE8EFEF),
    muted: Color(0xFFAFC0C1),
    line: Color(0xFF2C4143),
    accent: Color(0xFF8FCFCF),
  );

  /// Dark only where the app's theme is dark.
  static AboutColors of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? dark : light;

  /// Text of the new look, in the phone's own font. No letter spacing: it
  /// pulls Arabic letters apart.
  static TextStyle text(
    double size,
    Color color, {
    FontWeight weight = FontWeight.w400,
    double height = 1.6,
  }) => TextStyle(
    fontSize: size,
    color: color,
    fontWeight: weight,
    height: height,
    letterSpacing: 0,
    leadingDistribution: TextLeadingDistribution.even,
  );
}

/// A page with the new title bar. Its text follows the phone's text size up to
/// [textLimit]: the app still locks the size for the older screens, so this
/// reads it from the phone again.
class AboutPage extends StatefulWidget {
  const AboutPage({
    super.key,
    required this.title,
    required this.body,
    this.tealBar = false,
    this.textLimit = 1.3,
  });

  final String title;
  final Widget body;

  /// A teal title bar, which the coloured top of About continues.
  final bool tealBar;

  /// 1.3 for titles and rows, 2 for reading text.
  final double textLimit;

  @override
  State<AboutPage> createState() => _AboutPageState();
}

class _AboutPageState extends State<AboutPage> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // Nothing above tells us, because the app's lock hides the change.
  @override
  void didChangeTextScaleFactor() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final AboutColors look = AboutColors.of(context);
    final Color words = widget.tealBar ? look.onTeal : look.ink;
    final Color bar = widget.tealBar ? look.teal : look.page;
    final icons = IconThemeData(
      size: 26,
      color: widget.tealBar ? look.onTeal : look.accent,
    );

    return MediaQuery(
      data: MediaQuery.of(context).copyWith(
        textScaler: MediaQueryData.fromView(
          View.of(context),
        ).textScaler.clamp(maxScaleFactor: widget.textLimit),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(
          // Points to where you came from, in both languages.
          actionIconTheme: ActionIconThemeData(
            backButtonIconBuilder: (_) => const Icon(Icons.chevron_left),
          ),
        ),
        child: Scaffold(
          backgroundColor: look.page,
          appBar: AppBar(
            backgroundColor: bar,
            foregroundColor: words,
            iconTheme: icons,
            elevation: 0,
            centerTitle: true,
            // A title too long for the bar gets smaller, never cut.
            title: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                widget.title,
                style: AboutColors.text(20, words, weight: FontWeight.w700),
              ),
            ),
          ),
          body: SafeArea(top: false, child: widget.body),
        ),
      ),
    );
  }
}

/// A white card with round corners, with no border and no shadow.
class AboutCard extends StatelessWidget {
  const AboutCard({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AboutColors.of(context).surface,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: SizedBox(width: double.infinity, child: child),
    );
  }
}

/// A row that opens something: an icon, its name and an arrow.
class AboutRow extends StatelessWidget {
  const AboutRow({
    super.key,
    required this.icon,
    required this.title,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AboutColors look = AboutColors.of(context);

    return Semantics(
      container: true,
      button: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 60),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              children: [
                Icon(icon, size: 24, color: look.accent),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    title,
                    style: AboutColors.text(
                      17,
                      look.ink,
                      weight: FontWeight.w500,
                      height: 1.5,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                // Points the other way by itself in Arabic.
                Icon(Icons.chevron_right, size: 20, color: look.muted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
