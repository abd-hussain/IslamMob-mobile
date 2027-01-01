import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:islam_app/domain/constants/app_constant.dart';
import 'package:islam_app/domain/usecase/application_version_usecase.dart';
import 'package:islam_app/domain/usecase/invite_friend_usecase.dart';
import 'package:islam_app/domain/usecase/timing_usecase.dart';
import 'package:islam_app/l10n/gen/app_localizations.dart';
import 'package:islam_app/my_app/locator.dart';
import 'package:islam_app/presentation/settings_tab/settings_screen.dart';
import 'package:islam_app/presentation/settings_tab/widgets/invite_friend_option.dart';

/// Invite a friend: the phone's share sheet, and nothing else.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const shareChannel = MethodChannel('dev.fluttercommunity.plus/share');
  final shared = <Map<Object?, Object?>>[];

  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    shared.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(shareChannel, (call) async {
          shared.add(call.arguments as Map<Object?, Object?>);
          return 'done';
        });
  });

  tearDown(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(shareChannel, null);
    await locator.reset();
  });

  Widget app(Widget home, String language, {double textScale = 1}) =>
      MaterialApp(
        locale: Locale(language),
        localizationsDelegates: IslamMobLocalizations.localizationsDelegates,
        supportedLocales: IslamMobLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: Scaffold(body: home),
      );

  test('the message is Arabic first, then English, then each link once', () {
    final arabic = lookupIslamMobLocalizations(const Locale('ar'));
    final english = lookupIslamMobLocalizations(const Locale('en'));

    expect(
      InviteFriendUsecase.message(),
      '${arabic.shareMessageBody}\n\n'
      '${english.shareMessageBody}\n\n'
      'Android: ${AppConstant.androidInviteLink}\n'
      'iOS: ${AppConstant.iOSInviteLink}',
    );
  });

  for (final language in ['ar', 'en']) {
    testWidgets('one tap opens the share sheet from the row ($language)', (
      tester,
    ) async {
      final strings = lookupIslamMobLocalizations(Locale(language));
      await tester.pumpWidget(
        app(
          const Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [InviteFriendOption()],
          ),
          language,
        ),
      );
      await tester.pumpAndSettle();

      final row = find.text(strings.inviteAFriend);
      final rowCentre = tester.getCenter(row);
      await tester.tap(row);
      await tester.pumpAndSettle();

      final sent = shared.single;
      expect(sent['text'], InviteFriendUsecase.message());
      expect(sent['subject'], strings.shareMessageTitle);
      // iPhone and iPad need the place of the row.
      final origin = Rect.fromLTWH(
        sent['originX']! as double,
        sent['originY']! as double,
        sent['originWidth']! as double,
        sent['originHeight']! as double,
      );
      expect(origin.contains(rowCentre), isTrue);
      expect(origin.height, lessThan(200));
    });

    testWidgets('Settings has the row, beside Share App ($language)', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1170, 4000);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      locator
        ..registerSingleton<TimingUseCase>(TimingUseCase())
        ..registerSingleton<ApplicationVersionUsecase>(
          ApplicationVersionUsecase(),
        );
      final strings = lookupIslamMobLocalizations(Locale(language));

      await tester.pumpWidget(app(const SettingsScreen(), language));
      await tester.pumpAndSettle();

      expect(find.text(strings.shareapp), findsOneWidget);
      await tester.tap(find.text(strings.inviteAFriend));
      await tester.pumpAndSettle();

      expect(shared.single['text'], InviteFriendUsecase.message());
    });

    testWidgets('large text on a small phone does not overflow ($language)', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(640, 1136);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        app(
          const SingleChildScrollView(child: InviteFriendOption()),
          language,
          textScale: 3,
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });
  }

  // The one server call is the invite link's, in `referral_usecase.dart`:
  // `referral_usecase_test.dart` checks that it sends a random number only.
  test('inviting reads no contacts and sends nothing about the person', () {
    for (final path in [
      'lib/domain/usecase/invite_friend_usecase.dart',
      'lib/domain/usecase/referral_usecase.dart',
      'lib/presentation/settings_tab/widgets/invite_friend_option.dart',
    ]) {
      final imports = File(path)
          .readAsLinesSync()
          .where((line) => line.startsWith('import '))
          .join('\n');

      for (final banned in [
        'contacts',
        'permission',
        'firebase',
        'location',
        'device_info',
        // Only the referral use case may open a connection.
        if (!path.endsWith('referral_usecase.dart')) 'http',
        'dio',
        'network',
      ]) {
        expect(imports, isNot(contains(banned)), reason: path);
      }
    }
  });
}
