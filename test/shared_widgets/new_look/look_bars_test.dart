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
