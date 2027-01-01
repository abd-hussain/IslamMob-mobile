import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islam_app/l10n/gen/app_localizations.dart';
import 'package:islam_app/shared_widgets/new_look/new_look.dart';

/// The pieces inside an app set up as the real one is: it locks the text size.
Widget lookTestApp(Widget child, {String language = 'en'}) {
  return MaterialApp(
    locale: Locale(language),
    localizationsDelegates: IslamMobLocalizations.localizationsDelegates,
    supportedLocales: IslamMobLocalizations.supportedLocales,
    theme: ThemeData(useMaterial3: false),
    builder: (context, app) => MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling),
      child: app!,
    ),
    home: child,
  );
}

/// The same, with [child] in the new look and on a [Scaffold].
Widget lookTestPage(Widget child, {String language = 'en'}) {
  return lookTestApp(
    LookScope(child: Scaffold(body: child)),
    language: language,
  );
}

/// A small old phone with the largest text an iPhone offers.
void useSmallPhoneWithHugeText(WidgetTester tester) {
  tester.view.physicalSize = const Size(320, 568);
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = 3.1;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
}

/// How large 10 points of text are where [finder] is.
double textSizeAt(WidgetTester tester, Finder finder) =>
    MediaQuery.textScalerOf(tester.element(finder)).scale(10);
