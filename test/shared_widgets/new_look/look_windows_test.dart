import 'dart:async';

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

  testWidgets('a short message may have an icon and a button, which closes it', (
    tester,
  ) async {
    final BuildContext screen = await _oldScreen(tester, language: 'ar');
    int actions = 0;
    showLookMessage(
      context: screen,
      message: 'message',
      icon: Icons.wifi_off,
      actionLabel: 'again',
      onAction: () => actions++,
    );
    await tester.pumpAndSettle();

    // In Arabic: the icon on the right, the button on the left.
    final double words = tester.getCenter(find.text('message')).dx;
    expect(tester.getCenter(find.byIcon(Icons.wifi_off)).dx, greaterThan(words));
    expect(tester.getCenter(find.text('again')).dx, lessThan(words));
    final Size target = tester.getSize(find.byType(TextButton));
    expect(target.width, greaterThanOrEqualTo(44));
    expect(target.height, greaterThanOrEqualTo(44));

    // Still there after a plain message would have left.
    await tester.pump(const Duration(seconds: 5));
    await tester.tap(find.text('again'));
    await tester.pumpAndSettle();
    expect(actions, 1);
    expect(find.text('message'), findsNothing);
  });

  testWidgets('a short message without both has no button', (tester) async {
    final BuildContext screen = await _oldScreen(tester);
    showLookMessage(context: screen, message: 'message', actionLabel: 'again');
    await tester.pumpAndSettle();

    expect(find.text('again'), findsNothing);
    expect(find.byType(Icon), findsNothing);
    expect(
      tester.getSize(find.byType(SnackBar)).height,
      greaterThanOrEqualTo(LookSize.message),
    );
  });

  testWidgets('a window is the screen less 16 on each side, and the sheet has '
      'its words under the title, both over the same shade', (tester) async {
    final BuildContext screen = await _oldScreen(tester);
    const Color shade = Color(0x8F14292B);
    bool shaded() => tester
        .widgetList<ModalBarrier>(find.byType(ModalBarrier))
        .any((barrier) => barrier.color == shade);

    unawaited(
      showLookDialog(context: screen, title: 'title', confirmLabel: 'yes'),
    );
    await tester.pumpAndSettle();
    expect(shaded(), isTrue);
    // The button is 20 inside the window.
    expect(tester.getSize(find.byType(FilledButton)).width, 800 - 32 - 40);
    await tester.tap(find.text('yes'));
    await tester.pumpAndSettle();

    unawaited(
      showLookSheet<void>(
        context: screen,
        title: 'title',
        message: 'words',
        builder: (_) => const Text('content'),
      ),
    );
    await tester.pumpAndSettle();
    expect(shaded(), isTrue);
    final double title = tester.getRect(find.text('title')).bottom;
    final double words = tester.getRect(find.text('words')).top;
    expect(words, greaterThan(title));
    expect(tester.getRect(find.text('content')).top, greaterThan(words));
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

    showLookMessage(
      context: screen,
      message: long,
      icon: Icons.wifi_off,
      actionLabel: 'إعادة المحاولة',
      onAction: () {},
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(scaleOf(long), 13);
    expect(scaleOf('إعادة المحاولة'), 13);
  });
}
