import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islam_app/shared_widgets/new_look/new_look.dart';

import 'look_test_app.dart';

void main() {
  testWidgets('follows the phone text size although the app locks it, also '
      'when it changes while the screen is open: 130%, and 200% for reading', (
    tester,
  ) async {
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await tester.pumpWidget(
      lookTestApp(
        const Column(
          children: [
            Text('old'),
            LookScope(child: Text('page')),
            LookScope(child: LookScope.reading(child: Text('dhikr'))),
          ],
        ),
      ),
    );
    List<double> sizes() => [
      for (final String text in ['old', 'page', 'dhikr'])
        textSizeAt(tester, find.text(text)),
    ];
    expect(sizes(), [10, 10, 10]);

    for (final (double phone, List<double> expected) in [
      (1.2, [10.0, 12.0, 12.0]),
      (3.1, [10.0, 13.0, 20.0]),
      // Smaller text is followed too.
      (0.8, [10.0, 8.0, 8.0]),
    ]) {
      tester.platformDispatcher.textScaleFactorTestValue = phone;
      await tester.pump();
      expect(sizes(), expected, reason: 'phone at $phone');
    }
  });

  testWidgets('is light on a dark phone, and dark only where a screen asks', (
    tester,
  ) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await tester.pumpWidget(
      lookTestApp(
        const Column(
          children: [
            LookScope(child: Text('page')),
            // What is inside a dark screen is dark too.
            LookScope(dark: true, child: LookScope(child: Text('quiet'))),
          ],
        ),
      ),
    );
    Color page(String text) =>
        Theme.of(tester.element(find.text(text))).scaffoldBackgroundColor;

    expect(page('page'), LookColors.light.surfaceContainerLow);
    expect(page('quiet'), LookColors.dark.surfaceContainerLow);
  });

  testWidgets('windows opened inside a dark page are dark', (tester) async {
    late BuildContext inside;
    await tester.pumpWidget(
      lookTestApp(
        LookPage(
          title: 'title',
          dark: true,
          body: Builder(
            builder: (context) {
              inside = context;
              return const SizedBox();
            },
          ),
        ),
      ),
    );
    Brightness of(String text) =>
        Theme.of(tester.element(find.text(text))).brightness;

    unawaited(
      showLookDialog(context: inside, title: 'dialog', confirmLabel: 'yes'),
    );
    await tester.pumpAndSettle();
    expect(of('yes'), Brightness.dark);
    await tester.tap(find.text('yes'));
    await tester.pumpAndSettle();

    unawaited(
      showLookSheet<void>(
        context: inside,
        title: 'sheet',
        builder: (_) => const Text('content'),
      ),
    );
    await tester.pumpAndSettle();
    expect(of('content'), Brightness.dark);
    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();

    final VoidCallback close = showLookProgress(
      context: inside,
      message: 'progress',
    );
    await tester.pump(const Duration(seconds: 1));
    expect(of('progress'), Brightness.dark);
    close();
    await tester.pumpAndSettle();

    showLookMessage(context: inside, message: 'message');
    await tester.pumpAndSettle();
    expect(of('message'), Brightness.dark);
  });
}
