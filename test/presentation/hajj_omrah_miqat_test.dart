import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islam_app/domain/model/hajj_omrah_data.dart';
import 'package:islam_app/domain/usecase/hajj_omrah_usecase.dart';
import 'package:islam_app/presentation/hajj_omrah/hajj_omrah_details_screen.dart';

/// The three English sentences, in the order of the Arabic.
const _passingTheMiqat =
    'It is forbidden to pass the Miqat without assuming Ihram. '
    'If he passes it without entering Ihram, he must return to it. '
    'If he passes it without entering Ihram, he must pay Fidyah '
    '(compensation).';

Future<HajjOmrahData> _miqats() async =>
    (await HajjOmrahUsecase.getOmrahList()).singleWhere((item) => item.id == 5);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the English Miqat text says to return, as the Arabic does', () async {
    final data = await _miqats();

    expect(
      data.details['ar']!.join('\n'),
      contains('فإن تجاوزه دون إحرام وجب عليه الرجوع إليه'),
    );
    expect(data.details['en']!.join('\n'), contains(_passingTheMiqat));
  });

  testWidgets('the Miqat text is whole on a small phone with large text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(640, 1136);
    tester.view.devicePixelRatio = 2;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final data = (await tester.runAsync(_miqats))!;

    await tester.pumpWidget(
      MaterialApp(
        onGenerateRoute: (_) => MaterialPageRoute<void>(
          settings: RouteSettings(
            arguments: {'data': data, 'isRtlLanguage': false},
          ),
          builder: (_) => const HajjOmrahDetailsScreen(),
        ),
      ),
    );

    final paragraph = find.textContaining(_passingTheMiqat);
    expect(paragraph, findsOneWidget);
    expect(
      tester
          .renderObject<RenderParagraph>(
            find.descendant(of: paragraph, matching: find.byType(RichText)),
          )
          .didExceedMaxLines,
      isFalse,
    );
  });
}
