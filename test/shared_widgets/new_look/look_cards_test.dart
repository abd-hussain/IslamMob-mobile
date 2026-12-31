import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islam_app/shared_widgets/new_look/new_look.dart';

import 'look_test_app.dart';

void main() {
  testWidgets('a card with an action is one button', (tester) async {
    int taps = 0;
    await tester.pumpWidget(
      lookTestPage(LookCard(onTap: () => taps++, child: const Text('card'))),
    );

    await tester.tap(find.text('card'));
    expect(taps, 1);
    expect(
      tester.getSemantics(find.text('card')),
      containsSemantics(isButton: true, hasTapAction: true),
    );
  });

  testWidgets('a button inside a row or a card is a button of its own, for a '
      'screen reader too', (tester) async {
    final SemanticsHandle handle = tester.ensureSemantics();
    await tester.pumpWidget(
      lookTestPage(
        Column(
          children: [
            LookRow(
              title: 'prayer',
              value: '12:34',
              onTap: () {},
              trailing: IconButton(
                icon: const Icon(Icons.notifications),
                tooltip: 'row bell',
                onPressed: () {},
              ),
            ),
            LookCard(
              onTap: () {},
              child: Column(
                children: [
                  const Text('next'),
                  IconButton(
                    icon: const Icon(Icons.share),
                    tooltip: 'card share',
                    onPressed: () {},
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );

    // The row and the card read their own words, not the button's.
    for (final (String words, String inner) in [
      ('prayer', 'row bell'),
      ('next', 'card share'),
    ]) {
      final outer = tester.getSemantics(find.text(words));
      final button = tester.getSemantics(find.byTooltip(inner));
      expect(button.id, isNot(outer.id), reason: inner);
      expect(outer, containsSemantics(isButton: true, hasTapAction: true));
      expect(button, containsSemantics(isButton: true, hasTapAction: true));
    }
    expect(
      tester.getSemantics(find.text('prayer')).label,
      allOf(contains('prayer'), contains('12:34')),
    );
    handle.dispose();
  });

  for (final String language in ['ar', 'en']) {
    testWidgets('a row starts and ends on the right sides ($language)', (
      tester,
    ) async {
      int taps = 0;
      await tester.pumpWidget(
        lookTestPage(
          LookRowGroup(
            rows: [
              LookRow(
                icon: Icons.schedule,
                title: 'title',
                subtitle: 'note',
                value: '12:34',
                onTap: () => taps++,
              ),
              const LookRow(title: 'second', selected: true),
            ],
          ),
          language: language,
        ),
      );

      await tester.tap(find.text('title'));
      expect(taps, 1);

      final double icon = tester.getCenter(find.byIcon(Icons.schedule)).dx;
      final double title = tester.getCenter(find.text('title')).dx;
      final double value = tester.getCenter(find.text('12:34')).dx;
      final double arrow = tester
          .getCenter(find.byIcon(Icons.chevron_right))
          .dx;
      final List<double> order = [icon, title, value, arrow];
      expect(
        order,
        [...order]..sort(
          (a, b) => language == 'ar' ? b.compareTo(a) : a.compareTo(b),
        ),
      );
      expect(Icons.chevron_right.matchTextDirection, isTrue);
      // The value and the arrow sit at the end of the row, with no gap.
      final Rect group = tester.getRect(find.byType(LookRowGroup));
      final Rect end = tester.getRect(find.byIcon(Icons.chevron_right));
      expect(
        language == 'ar' ? end.left - group.left : group.right - end.right,
        lessThan(LookSpace.l + 2),
      );

      // Only the row that can be tapped has an arrow.
      expect(find.byIcon(Icons.chevron_right), findsOneWidget);
      expect(find.byType(Divider), findsOneWidget);
      expect(
        tester.getSemantics(find.text('second')),
        containsSemantics(isSelected: true),
      );
      // Each row is read on its own.
      expect(
        tester.getSemantics(find.text('second')).label,
        isNot(contains('title')),
      );
    });
  }

  testWidgets('a tap anywhere on a switch row turns it', (tester) async {
    bool on = false;
    await tester.pumpWidget(
      lookTestPage(
        StatefulBuilder(
          builder: (context, setState) => LookSwitchRow(
            title: 'adhan',
            value: on,
            onChanged: (value) => setState(() => on = value),
          ),
        ),
      ),
    );

    await tester.tap(find.text('adhan'));
    await tester.pumpAndSettle();

    expect(on, isTrue);
    expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);
    expect(
      tester.getSemantics(find.text('adhan')),
      containsSemantics(hasToggledState: true, isToggled: true),
    );
  });

  testWidgets('rows, switches and headings hold huge Arabic text on a small '
      'phone', (tester) async {
    useSmallPhoneWithHugeText(tester);
    await tester.pumpWidget(
      lookTestPage(
        ListView(
          children: [
            const LookSectionTitle('الإعدادات العامة للتطبيق'),
            LookRowGroup(
              rows: [
                LookRow(
                  icon: Icons.schedule,
                  title: 'إعدادات حساب مواقيت الصلاة',
                  subtitle: 'ملاحظة طويلة تحت العنوان',
                  value: '12:34 م',
                  onTap: () {},
                ),
                LookSwitchRow(
                  title: 'إعدادات الإشعارات',
                  subtitle: 'ملاحظة طويلة تحت العنوان',
                  value: true,
                  onChanged: (_) {},
                ),
              ],
            ),
          ],
        ),
        language: 'ar',
      ),
    );

    expect(tester.takeException(), isNull);
  });
}
