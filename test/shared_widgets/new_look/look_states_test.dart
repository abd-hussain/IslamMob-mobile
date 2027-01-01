import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islam_app/shared_widgets/new_look/new_look.dart';

import 'look_test_app.dart';

void main() {
  const Map<String, List<String>> texts = {
    'ar': [
      'إعادة المحاولة',
      'لا يوجد اتصال بالإنترنت',
      'حدث خطأ ما',
      'لا يوجد عناصر لعرضها',
      'جارٍ التحميل',
    ],
    'en': [
      'Retry',
      'No Internet Connection',
      'Something went wrong',
      'No Item To Show',
      'Loading',
    ],
  };

  for (final MapEntry<String, List<String>> language in texts.entries) {
    final [retry, noInternet, error, empty, loading] = language.value;

    testWidgets('loading is named for screen readers (${language.key})', (
      tester,
    ) async {
      await tester.pumpWidget(
        lookTestPage(const LookLoading(), language: language.key),
      );

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.bySemanticsLabel(loading), findsOneWidget);
    });

    testWidgets('no internet and error can try again (${language.key})', (
      tester,
    ) async {
      int retries = 0;
      for (final (Widget state, String title) in [
        (LookNoInternet(onRetry: () => retries++), noInternet),
        (LookError(onRetry: () => retries++), error),
      ]) {
        await tester.pumpWidget(lookTestPage(state, language: language.key));
        await tester.pumpAndSettle();
        expect(find.text(title), findsOneWidget);
        await tester.tap(find.text(retry));
      }
      expect(retries, 2);
    });

    testWidgets('empty says so, with a button only when it does something '
        '(${language.key})', (tester) async {
      await tester.pumpWidget(
        lookTestPage(const LookEmpty(), language: language.key),
      );
      expect(find.text(empty), findsOneWidget);
      expect(find.byType(LookButton), findsNothing);

      int taps = 0;
      await tester.pumpWidget(
        lookTestPage(
          LookEmpty(
            message: 'none',
            actionLabel: 'add',
            onAction: () => taps++,
          ),
          language: language.key,
        ),
      );
      await tester.tap(find.text('add'));
      expect(taps, 1);
    });
  }

  testWidgets('a state scrolls to its button with huge text', (tester) async {
    useSmallPhoneWithHugeText(tester);
    int retries = 0;
    await tester.pumpWidget(
      lookTestPage(
        LookNoInternet(onRetry: () => retries++),
        language: 'ar',
      ),
    );
    expect(tester.takeException(), isNull);

    await tester.ensureVisible(find.text('إعادة المحاولة'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('إعادة المحاولة'));
    expect(retries, 1);
  });

  testWidgets('a state also fits inside another scroll view', (tester) async {
    await tester.pumpWidget(
      lookTestPage(ListView(children: [LookError(onRetry: () {})])),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('Something went wrong'), findsOneWidget);
  });
}
