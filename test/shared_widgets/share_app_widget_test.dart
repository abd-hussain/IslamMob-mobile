import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:islam_app/domain/usecase/invite_friend_usecase.dart';
import 'package:islam_app/l10n/gen/app_localizations.dart';
import 'package:islam_app/shared_widgets/dialogs/share_app/share_app_widget.dart';

void main() {
  const MethodChannel shareChannel = MethodChannel(
    'dev.fluttercommunity.plus/share',
  );

  setUp(() => GoogleFonts.config.allowRuntimeFetching = false);

  for (final String language in ['ar', 'en']) {
    testWidgets('the shared invitation carries the invitation links '
        '($language)', (tester) async {
      final List<MethodCall> calls = [];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        shareChannel,
        (call) async {
          calls.add(call);
          return 'done';
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          shareChannel,
          null,
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          locale: Locale(language),
          localizationsDelegates:
              IslamMobLocalizations.localizationsDelegates,
          supportedLocales: IslamMobLocalizations.supportedLocales,
          home: const Scaffold(
            body: SingleChildScrollView(child: ShareAppDialogWidget()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final IslamMobLocalizations strings = IslamMobLocalizations.of(
        tester.element(find.byType(ShareAppDialogWidget)),
      );
      final Finder button = find.text(strings.shareOnSocialMedia);
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pumpAndSettle();

      // The same invitation as "Invite a friend", in both languages.
      final Map<Object?, Object?> arguments =
          calls.single.arguments as Map<Object?, Object?>;
      expect(arguments['text'], InviteFriendUsecase.message());
      expect(arguments['subject'], strings.shareMessageTitle);
    });
  }
}
