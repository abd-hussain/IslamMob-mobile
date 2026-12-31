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
              expand: true,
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
