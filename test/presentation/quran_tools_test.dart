import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:islam_app/domain/usecase/load_file_from_document_usecase.dart';
import 'package:islam_app/l10n/gen/app_localizations.dart';
import 'package:islam_app/my_app/locator.dart';
import 'package:islam_app/presentation/quran_kareem_tab/bloc/quran_kareem_bloc.dart';
import 'package:islam_app/presentation/quran_kareem_tab/widgets/tool_tips/bottom_help_bar.dart';
import 'package:islam_app/presentation/quran_kareem_tab/widgets/tool_tips/bottom_tile.dart';
import 'package:preferences/preferences.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences/shared_preferences.dart';

/// The Quran's tool bar offers no video ad, and its five tools fill it.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const paths = MethodChannel('plugins.flutter.io/path_provider');

  setUp(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    // No Mushaf downloaded yet.
    messenger.setMockMethodCallHandler(
      paths,
      (call) async => Directory.systemTemp.path,
    );
    SharedPreferences.setMockInitialValues({});
    locator
      ..registerSingleton<IslamPreferences>(
        await IslamPreferencesImpl.create(),
      )
      ..registerSingleton(LoadFileFromDocumentUseCase());
  });

  tearDown(() async {
    messenger.setMockMethodCallHandler(paths, null);
    await locator.reset();
  });

  for (final language in ['ar', 'en']) {
    testWidgets('five tools and no ad ($language)', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final List<Object> errors = [];
      // The app's font comes from the internet, which tests don't have: its
      // failure is caught here, and everything else is kept.
      await runZonedGuarded(
        () async {
          await tester.pumpWidget(
            MaterialApp(
              locale: Locale(language),
              localizationsDelegates:
                  IslamMobLocalizations.localizationsDelegates,
              supportedLocales: IslamMobLocalizations.supportedLocales,
              home: Scaffold(
                body: BlocProvider(
                  create: (_) => QuranKareemBloc(),
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: QuranBottomHelpBar(returnBrightness: (_) {}),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
        },
        (error, _) {
          if (!'$error'.contains('Questrial')) errors.add(error);
        },
      );
      final strings = IslamMobLocalizations.of(
        tester.element(find.byType(QuranBottomHelpBar)),
      );

      expect(find.byType(BottomTile), findsNWidgets(5));
      expect(find.text(strings.quranSettingSupportUs), findsNothing);
      // The second row's two tools share the whole width.
      final double width = [
        strings.quranSettingLighting,
        strings.quranSettingMushaf,
      ].map((title) => find.widgetWithText(BottomTile, title)).fold(
        0,
        (sum, tile) => sum + tester.getSize(tile).width,
      );
      expect(width, 390 - 2);
      expect(errors, isEmpty);
      expect(tester.takeException(), isNull);
    });
  }
}
