import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islam_app/domain/usecase/timing_usecase.dart';
import 'package:islam_app/l10n/gen/app_localizations.dart';
import 'package:islam_app/my_app/locator.dart';
import 'package:islam_app/presentation/pray_timing_tab/widgets/salah_timing_view/salah_timing_view.dart';
import 'package:islam_app/shared_widgets/dialogs/share_app/share_dialog.dart';
import 'package:preferences/preferences.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences/shared_preferences.dart';

Widget _app(Widget home, Locale locale) => MaterialApp(
  locale: locale,
  localizationsDelegates: IslamMobLocalizations.localizationsDelegates,
  supportedLocales: IslamMobLocalizations.supportedLocales,
  home: home,
);

/// True when some of the text is not drawn.
bool _isCut(WidgetTester tester, String text) => tester
    .renderObject<RenderParagraph>(
      find.descendant(of: find.text(text), matching: find.byType(RichText)),
    )
    .didExceedMaxLines;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final locale in const [Locale('en'), Locale('ar')]) {
    testWidgets('the share hadith is whole on a small phone ($locale)', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(640, 1136);
      tester.view.devicePixelRatio = 2;
      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      await tester.pumpWidget(
        _app(
          Builder(
            builder: (context) => TextButton(
              onPressed: () => ShareDialog().dialog(context: context),
              child: const Text('open'),
            ),
          ),
          locale,
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      final localize = await IslamMobLocalizations.delegate.load(locale);

      expect(_isCut(tester, localize.sharepopuptitle), isFalse);
      expect(_isCut(tester, localize.sharepopupmessage), isFalse);
    });

    testWidgets('the night is named under Midnight ($locale)', (tester) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({
        DatabaseFieldLocationConstant.selectedLat: 31.963158,
        DatabaseFieldLocationConstant.selectedLong: 35.930359,
      });
      locator
        ..registerSingleton<IslamPreferences>(
          await IslamPreferencesImpl.create(),
        )
        ..registerSingleton<TimingUseCase>(TimingUseCase());
      addTearDown(locator.reset);

      await tester.pumpWidget(
        _app(
          const Scaffold(
            body: SingleChildScrollView(child: SalahTimingView()),
          ),
          locale,
        ),
      );
      await tester.pumpAndSettle();
      final localize = await IslamMobLocalizations.delegate.load(locale);

      expect(find.text(localize.midnightNightNote), findsOneWidget);
    });
  }
}
