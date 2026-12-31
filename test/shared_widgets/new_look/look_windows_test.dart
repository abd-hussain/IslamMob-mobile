import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islam_app/shared_widgets/new_look/new_look.dart';

import 'look_test_app.dart';

/// Pumps a screen that does NOT have the new look, and gives its context.
Future<BuildContext> _oldScreen(
  WidgetTester tester, {
  String language = 'en',
}) async {
  late BuildContext screen;
  await tester.pumpWidget(
    lookTestApp(
      Scaffold(
        body: Builder(
          builder: (context) {
            screen = context;
            return const SizedBox();
          },
        ),
      ),
      language: language,
    ),
  );
  return screen;
}

void main() {
  testWidgets('a dialog is yes only for its yes button', (tester) async {
    final BuildContext screen = await _oldScreen(tester);
    Future<bool> ask() => showLookDialog(
      context: screen,
      title: 'title',
      message: 'message',
      confirmLabel: 'yes',
      cancelLabel: 'no',
      danger: true,
    );

    for (final (Future<void> Function() answer, bool expected) in [
      (() => tester.tap(find.text('yes')), true),
      (() => tester.tap(find.text('no')), false),
      (() => tester.tapAt(const Offset(5, 5)), false),
      (() async => tester.binding.handlePopRoute(), false),
    ]) {
      final Future<bool> result = ask();
      await tester.pumpAndSettle();
      expect(find.text('message'), findsOneWidget);
      await answer();
      await tester.pumpAndSettle();
      expect(await result, expected);
      expect(find.text('message'), findsNothing);
    }
  });

  testWidgets('a sheet has a title and closes with ×', (tester) async {
    final BuildContext screen = await _oldScreen(tester, language: 'ar');
    final Future<void> closed = showLookSheet<void>(
      context: screen,
      title: 'title',
      builder: (_) => const Text('content'),
    );
    await tester.pumpAndSettle();
    expect(find.text('content'), findsOneWidget);
    // In Arabic, × is at the left end.
    expect(
      tester.getCenter(find.byIcon(Icons.close)).dx,
      lessThan(tester.getCenter(find.text('title')).dx),
    );

    await tester.tap(find.byTooltip('إغلاق'));
    await tester.pumpAndSettle();
    await closed;
    expect(find.text('content'), findsNothing);
  });

  testWidgets('progress stays through Back and outside taps until closed', (
    tester,
  ) async {
    final BuildContext screen = await _oldScreen(tester);
    final VoidCallback close = showLookProgress(
      context: screen,
      message: 'working',
    );
    await tester.pump(const Duration(seconds: 1));

    await tester.tapAt(const Offset(5, 5));
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('working'), findsOneWidget);
    expect(find.text('Cancel'), findsNothing);

    close();
    close();
    await tester.pumpAndSettle();
    expect(find.text('working'), findsNothing);
    expect(screen.mounted, isTrue);
  });

  testWidgets('progress closes itself, not the window opened above it', (
    tester,
  ) async {
    final BuildContext screen = await _oldScreen(tester);
    final VoidCallback close = showLookProgress(
      context: screen,
      message: 'working',
    );
    await tester.pump(const Duration(seconds: 1));
    final Future<bool> above = showLookDialog(
      context: screen,
      title: 'above',
      confirmLabel: 'yes',
    );
    await tester.pump(const Duration(seconds: 1));

    close();
    await tester.pumpAndSettle();
    expect(find.text('working'), findsNothing);
    expect(find.text('above'), findsOneWidget);

    await tester.tap(find.text('yes'));
    await tester.pumpAndSettle();
    expect(await above, isTrue);
  });

  testWidgets('progress that can be cancelled gives a way out, by button or '
      'Back', (tester) async {
    final BuildContext screen = await _oldScreen(tester);
    int cancels = 0;
    for (final Future<void> Function() leave in [
      () => tester.tap(find.text('Cancel')),
      () async => tester.binding.handlePopRoute(),
    ]) {
      showLookProgress(
        context: screen,
        message: 'working',
        onCancel: () => cancels++,
      );
      await tester.pump(const Duration(seconds: 1));
      await leave();
      await tester.pumpAndSettle();
      expect(find.text('working'), findsNothing);
    }
    expect(cancels, 2);
  });

  testWidgets('a new short message replaces the old one and leaves by itself', (
    tester,
  ) async {
    final BuildContext screen = await _oldScreen(tester);
    showLookMessage(context: screen, message: 'first');
    await tester.pumpAndSettle();
    showLookMessage(context: screen, message: 'second');
    await tester.pumpAndSettle();

    expect(find.text('first'), findsNothing);
    expect(find.text('second'), findsOneWidget);

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.text('second'), findsNothing);
  });

  testWidgets('every window holds huge text on a small phone, and grows it to '
      '130% although opened from an old screen', (tester) async {
    useSmallPhoneWithHugeText(tester);
    final BuildContext screen = await _oldScreen(tester, language: 'ar');
    const String long =
        'قد يستغرق التنزيل بعض الوقت، اعتمادًا على اتصالك بالإنترنت';
    double scaleOf(String text) => textSizeAt(tester, find.text(text));

    final Future<bool> dialog = showLookDialog(
      context: screen,
      title: long,
      message: long * 3,
      confirmLabel: 'نعم',
      cancelLabel: 'إلغاء',
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(scaleOf('نعم'), 13);
    await tester.ensureVisible(find.text('إلغاء'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('إلغاء'));
    await tester.pumpAndSettle();
    expect(await dialog, isFalse);

    final Future<void> sheet = showLookSheet<void>(
      context: screen,
      title: long,
      builder: (_) => Column(
        children: [
          Text(long * 4),
          const LookScope.reading(child: Text('ذكر')),
        ],
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(scaleOf(long * 4), 13);
    // Reading text grows further, in a window too.
    expect(scaleOf('ذكر'), 20);
    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();
    await sheet;

    final VoidCallback close = showLookProgress(
      context: screen,
      message: long,
      onCancel: () {},
    );
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
    expect(scaleOf(long), 13);
    close();
    await tester.pumpAndSettle();

    showLookMessage(context: screen, message: long);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(scaleOf(long), 13);
  });
}
