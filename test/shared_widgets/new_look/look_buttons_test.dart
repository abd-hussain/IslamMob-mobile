import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islam_app/shared_widgets/new_look/new_look.dart';

import 'look_test_app.dart';

void main() {
  testWidgets('every kind can be tapped, and is off without an action', (
    tester,
  ) async {
    final List<LookButtonKind> tapped = [];
    await tester.pumpWidget(
      lookTestPage(
        Column(
          children: [
            for (final LookButtonKind kind in LookButtonKind.values)
              LookButton(
                label: kind.name,
                kind: kind,
                icon: Icons.share,
                onPressed: () => tapped.add(kind),
              ),
            const LookButton(label: 'off', onPressed: null),
          ],
        ),
      ),
    );

    for (final LookButtonKind kind in LookButtonKind.values) {
      await tester.tap(find.text(kind.name));
    }
    expect(tapped, LookButtonKind.values);
    expect(
      tester.getSemantics(find.text('off')),
      containsSemantics(isButton: true, isEnabled: false),
    );
    expect(
      tester.getSize(find.byType(FilledButton).first).height,
      greaterThanOrEqualTo(LookSize.touch),
    );
  });

  testWidgets('each kind is as drawn: its height, the whole width, and 16 '
      'corners', (tester) async {
    await tester.pumpWidget(
      lookTestPage(
        ListView(
          children: [
            for (final LookButtonKind kind in LookButtonKind.values)
              LookButton(label: kind.name, kind: kind, onPressed: () {}),
            const LookButton(label: 'off', onPressed: null),
          ],
        ),
      ),
    );

    Finder material(String label) => find
        .ancestor(of: find.text(label), matching: find.byType(Material))
        .first;

    for (final (String label, double height) in [
      ('primary', 54),
      ('secondary', 50),
      ('soft', 52),
      ('quiet', 50),
      ('danger', 54),
    ]) {
      expect(tester.getSize(material(label)), Size(800, height), reason: label);
      final OutlinedBorder shape =
          tester.widget<Material>(material(label)).shape! as OutlinedBorder;
      expect(
        (shape as RoundedRectangleBorder).borderRadius,
        BorderRadius.circular(16),
      );
    }

    Color? fill(String label) =>
        tester.widget<Material>(material(label)).color;
    expect(fill('primary'), LookColors.light.primary);
    expect(fill('soft'), LookColors.light.secondaryContainer);
    expect(fill('danger'), LookColors.light.error);
    expect(fill('off'), LookColors.light.surfaceContainerHighest);

    final BorderSide outline =
        (tester.widget<Material>(material('secondary')).shape!
                as OutlinedBorder)
            .side;
    expect((outline.width, outline.color), (2, LookColors.light.primary));
  });

  testWidgets('a button can be as narrow as its words, inside a row', (
    tester,
  ) async {
    await tester.pumpWidget(
      lookTestPage(
        Row(
          children: [LookButton(label: 'ok', expand: false, onPressed: () {})],
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.byType(FilledButton)).width, lessThan(200));
  });

  testWidgets('a long label wraps with huge text on a small phone', (
    tester,
  ) async {
    useSmallPhoneWithHugeText(tester);
    const String label = 'إعدادات حساب مواقيت الصلاة والإشعارات';
    await tester.pumpWidget(
      lookTestPage(
        ListView(
          children: [
            LookButton(
              label: label,
              icon: Icons.share,
              onPressed: () {},
            ),
          ],
        ),
        language: 'ar',
      ),
    );

    expect(tester.takeException(), isNull);
    // Two lines or more.
    expect(
      tester.getSize(find.text(label)).height,
      greaterThan(LookType.body * LookTextLimit.general * 2),
    );
  });
}
