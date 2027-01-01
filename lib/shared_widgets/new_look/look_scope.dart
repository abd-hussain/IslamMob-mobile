import 'package:flutter/material.dart';
import 'package:islam_app/shared_widgets/new_look/look_theme.dart';
import 'package:islam_app/shared_widgets/new_look/look_tokens.dart';

/// Forces a language, light or dark, or a text size on every [LookScope]
/// below, and on the windows opened from there. Only the development app's
/// page of pieces uses it.
class LookPreview extends InheritedTheme {
  /// Creates a [LookPreview]. A null value changes nothing.
  const LookPreview({
    super.key,
    this.locale,
    this.brightness,
    this.textScaler,
    required super.child,
  });

  /// The language to show.
  final Locale? locale;

  /// Light or dark.
  final Brightness? brightness;

  /// The phone's text size to pretend. The limits still apply to it.
  final TextScaler? textScaler;

  /// The nearest [LookPreview], or null.
  static LookPreview? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<LookPreview>();

  @override
  Widget wrap(BuildContext context, Widget child) => LookPreview(
    locale: locale,
    brightness: brightness,
    textScaler: textScaler,
    child: child,
  );

  @override
  bool updateShouldNotify(LookPreview oldWidget) =>
      locale != oldWidget.locale ||
      brightness != oldWidget.brightness ||
      textScaler != oldWidget.textScaler;
}

/// Tells the windows and pieces below a dark screen that it is dark.
class _LookDark extends InheritedTheme {
  const _LookDark({required this.dark, required super.child});

  final bool dark;

  @override
  Widget wrap(BuildContext context, Widget child) =>
      _LookDark(dark: dark, child: child);

  @override
  bool updateShouldNotify(_LookDark oldWidget) => dark != oldWidget.dark;
}

/// Puts what is below it in the new look: its theme and the phone's text size.
///
/// It is light whatever the phone is set to, unless [dark] is true. Text grows
/// with the phone up to [LookTextLimit.general]; inside [LookScope.reading] it
/// grows up to [LookTextLimit.reading].
///
/// The app still locks the text size for the screens that don't have the new
/// look yet, so this reads it from the phone again.
class LookScope extends StatefulWidget {
  /// Creates a [LookScope].
  const LookScope({super.key, this.dark, required this.child})
    : textLimit = LookTextLimit.general;

  /// For dhikr and reading text only: it grows further than the rest.
  const LookScope.reading({super.key, this.dark, required this.child})
    : textLimit = LookTextLimit.reading;

  /// Dark colours. Null is the same as the [LookScope] around, else light.
  final bool? dark;

  /// The most the phone may enlarge the text.
  final double textLimit;

  /// What gets the new look.
  final Widget child;

  /// Whether [context] is in a dark part of the app.
  static bool isDark(BuildContext context) {
    final Brightness? preview = LookPreview.maybeOf(context)?.brightness;
    if (preview != null) return preview == Brightness.dark;
    return context.dependOnInheritedWidgetOfExactType<_LookDark>()?.dark ??
        false;
  }

  @override
  State<LookScope> createState() => _LookScopeState();
}

class _LookScopeState extends State<LookScope> with WidgetsBindingObserver {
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
    final LookPreview? preview = LookPreview.maybeOf(context);
    final bool dark = widget.dark ?? LookScope.isDark(context);
    final Brightness brightness =
        preview?.brightness ?? (dark ? Brightness.dark : Brightness.light);
    final TextScaler phone =
        preview?.textScaler ??
        MediaQueryData.fromView(View.of(context)).textScaler;

    Widget result = MediaQuery(
      data: MediaQuery.of(context).copyWith(
        platformBrightness: brightness,
        textScaler: phone.clamp(maxScaleFactor: widget.textLimit),
      ),
      child: _LookDark(
        dark: brightness == Brightness.dark,
        child: Theme(data: lookTheme(brightness), child: widget.child),
      ),
    );

    final Locale? locale = preview?.locale;
    if (locale != null) {
      result = Localizations.override(
        context: context,
        locale: locale,
        child: result,
      );
    }
    return result;
  }
}
