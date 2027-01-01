import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islam_app/shared_widgets/new_look/new_look.dart';

import 'look_test_app.dart';

List<LookTab> _tabs(List<String> names) => [
  for (final String name in names)
    LookTab(
      label: name,
      icon: (color) => Icon(Icons.circle, color: color),
    ),
];

void main() {
  const List<String> arabic = [
    'الرئيسية',
    'الصلاة',
    'القرآن الكريم',
    'الاعدادات',
  ];

  testWidgets('the tabs run from the right in Arabic, and say which is open', (
    tester,
  ) async {
    final List<int> tapped = [];
    await tester.pumpWidget(
      lookTestApp(
        LookPage(
          title: 'عنوان',
          body: const SizedBox(),
          bottomBar: LookTabBar(
            tabs: _tabs(arabic),
            selectedIndex: 0,
            onSelected: tapped.add,
          ),
        ),
        language: 'ar',
      ),
    );

    expect(
      tester.getCenter(find.text(arabic.first)).dx,
      greaterThan(tester.getCenter(find.text(arabic.last)).dx),
    );
    await tester.tap(find.text(arabic[2]));
    expect(tapped, [2]);
    expect(
      tester.getSemantics(find.text(arabic.first)),
      containsSemantics(isButton: true, isSelected: true),
    );
  });

  testWidgets('the open tab has a teal mark on top and bold words, the others '
      'are muted', (tester) async {
    await tester.pumpWidget(
      lookTestApp(
        LookPage(
          title: 'title',
          body: const SizedBox(),
          bottomBar: LookTabBar(
            tabs: _tabs(['one', 'two']),
            selectedIndex: 1,
            onSelected: (_) {},
          ),
        ),
      ),
    );

    final Finder mark = find.byKey(LookTabBar.markKey);
    expect(tester.getSize(mark), const Size(44, 5));
    expect(tester.getCenter(mark).dx, tester.getCenter(find.text('two')).dx);
    expect(
      tester.getTopLeft(mark).dy,
      tester.getTopLeft(find.byType(LookTabBar)).dy,
    );
    expect(
      tester.getSize(find.byType(LookTabBar)).height,
      greaterThanOrEqualTo(LookSize.tab),
    );

    TextStyle of(String text) => tester.widget<Text>(find.text(text)).style!;
    expect(of('two').fontWeight, FontWeight.w700);
    expect(of('two').color, LookColors.light.primary);
    expect(of('one').fontWeight, FontWeight.w400);
    expect(of('one').color, LookColors.light.onSurfaceVariant);
  });

  for (final String language in ['ar', 'en']) {
    for (final bool teal in [false, true]) {
      testWidgets('the ${teal ? 'teal header' : 'plain bar'} has its colours, '
          'and a back arrow at the start ($language)', (tester) async {
        late BuildContext first;
        await tester.pumpWidget(
          lookTestApp(
            Builder(
              builder: (context) {
                first = context;
                return LookPage(
                  title: 'first',
                  teal: teal,
                  body: const SizedBox(),
                );
              },
            ),
            language: language,
          ),
        );
        // The first screen has nowhere to go back to.
        expect(find.byType(BackButton), findsNothing);

        unawaited(
          Navigator.of(first).push(
            MaterialPageRoute<void>(
              builder: (_) => LookPage(
                title: 'second',
                teal: teal,
                body: const SizedBox(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final Material bar = tester.widget<Material>(
          find
              .descendant(
                of: find.byType(AppBar),
                matching: find.byType(Material),
              )
              .first,
        );
        expect(
          bar.color,
          teal ? LookColors.light.primary : const Color(0xFFF5F6F7),
        );
        final Text words = tester.widget<Text>(find.text('second'));
        final TextStyle style = DefaultTextStyle.of(
          tester.element(find.text('second')),
        ).style.merge(words.style);
        expect(style.fontSize, teal ? 28 : 20);
        expect(style.color, teal ? Colors.white : LookColors.light.onSurface);

        final Finder arrow = find.byIcon(Icons.chevron_left_rounded);
        expect(Icons.chevron_left_rounded.matchTextDirection, isTrue);
        expect(
          IconTheme.of(tester.element(arrow)).color,
          teal ? Colors.white : LookColors.light.primary,
        );
        final Size target = tester.getSize(find.byType(IconButton));
        expect(target.height, greaterThanOrEqualTo(LookSize.touch));
        expect(target.width, greaterThanOrEqualTo(LookSize.touch));
        expect(
          tester.getCenter(arrow).dx >
              tester.getCenter(find.text('second')).dx,
          language == 'ar',
        );

        await tester.tap(arrow);
        await tester.pumpAndSettle();
        expect(find.text('second'), findsNothing);
      });
    }
  }

  testWidgets('the title bar and the tabs have the new look on an old screen', (
    tester,
  ) async {
    await tester.pumpWidget(
      lookTestApp(
        Scaffold(
          appBar: const LookAppBar(title: 'title'),
          bottomNavigationBar: LookTabBar(
            tabs: _tabs(['one', 'two']),
            selectedIndex: 0,
            onSelected: (_) {},
          ),
        ),
      ),
    );

    for (final String text in ['title', 'one']) {
      expect(
        Theme.of(tester.element(find.text(text))).colorScheme.primary,
        LookColors.light.primary,
      );
    }
  });

  testWidgets('a long title and four tabs fit a small phone with huge text', (
    tester,
  ) async {
    useSmallPhoneWithHugeText(tester);
    const String title = 'الإبلاغ عن مشكلة أو اقتراحها في التطبيق';
    await tester.pumpWidget(
      lookTestApp(
        LookPage(
          title: title,
          actions: [IconButton(onPressed: () {}, icon: const Icon(Icons.add))],
          body: const SizedBox(),
          bottomBar: LookTabBar(
            tabs: _tabs(arabic),
            selectedIndex: 1,
            onSelected: (_) {},
          ),
        ),
        language: 'ar',
      ),
    );

    expect(tester.takeException(), isNull);
    // The whole title is inside the screen: smaller, not cut.
    final Rect shown = tester.getRect(find.byType(FittedBox));
    expect(shown.left, greaterThanOrEqualTo(0));
    expect(shown.right, lessThanOrEqualTo(320));
    expect(textSizeAt(tester, find.text(arabic.first)), 13);
  });
}
