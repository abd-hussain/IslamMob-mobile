import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:islam_app/domain/constants/app_constant.dart';
import 'package:islam_app/domain/usecase/invite_friend_usecase.dart';
import 'package:islam_app/domain/usecase/referral_usecase.dart';
import 'package:islam_app/l10n/gen/app_localizations.dart';
import 'package:islam_app/my_app/locator.dart';
import 'package:islam_app/presentation/contacts/contacts_screen.dart';
import 'package:islam_app/presentation/settings_tab/widgets/invite_friend_option.dart';
import 'package:islam_app/shared_widgets/dialogs/share_app/share_app_widget.dart';
import 'package:preferences/preferences.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String _link = 'https://invite.example/?c=K7M2QX9F';
const ReferralInvite _invite = ReferralInvite(code: 'K7M2QX9F', link: _link);

class _Referral extends ReferralUseCase {
  _Referral(this.answer);

  final Future<ReferralInvite?> answer;

  @override
  Future<ReferralInvite?> myInvite() => answer;
}

_Referral _with(String? link) =>
    _Referral(Future.value(ReferralInvite(code: 'K7M2QX9F', link: link)));

/// The user's own link on the invitation screen, in the share pop-up and in
/// what they send.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const contactsChannel = MethodChannel('github.com/QuisApp/flutter_contacts');
  const shareChannel = MethodChannel('dev.fluttercommunity.plus/share');
  final shared = <String>[];
  var allowContacts = false;

  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    shared.clear();
    allowContacts = false;
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(contactsChannel, (call) async {
      if (call.method == 'requestPermission') return allowContacts;
      return <Object>[];
    });
    messenger.setMockMethodCallHandler(shareChannel, (call) async {
      shared.add((call.arguments as Map)['text'] as String);
      return 'done';
    });
  });

  tearDown(() {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(contactsChannel, null);
    messenger.setMockMethodCallHandler(shareChannel, null);
  });

  Future<IslamMobLocalizations> open(
    WidgetTester tester,
    Widget screen, {
    String language = 'en',
    double textScale = 1,
  }) async {
    await tester.pumpWidget(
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
        home: screen,
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    return IslamMobLocalizations.delegate.load(Locale(language));
  }

  test('the message carries my link once, in place of the store links', () {
    final String message = InviteFriendUsecase.message(_invite);

    expect(message, endsWith('\n\n$_link'));
    expect(_link.allMatches(message), hasLength(1));
    expect(message, isNot(contains(AppConstant.androidInviteLink)));
    expect(message, isNot(contains(AppConstant.iOSInviteLink)));
  });

  test('without a link the message stays as it was', () {
    expect(
      InviteFriendUsecase.message(const ReferralInvite(code: 'K7M2QX9F')),
      InviteFriendUsecase.message(),
    );
  });

  testWidgets('a second tap during the wait opens no second share sheet', (
    tester,
  ) async {
    final answer = Completer<ReferralInvite?>();

    final first = InviteFriendUsecase.share(
      subject: 'x',
      invite: answer.future,
    );
    final second = InviteFriendUsecase.share(
      subject: 'x',
      invite: answer.future,
    );
    answer.complete(_invite);
    await Future.wait([first, second]);

    expect(shared.single, InviteFriendUsecase.message(_invite));
  });

  testWidgets('the Settings row asks for the link before the tap, and a slow '
      'server does not delay the share', (tester) async {
    await locator.reset();
    addTearDown(locator.reset);
    SharedPreferences.setMockInitialValues({});
    locator.registerSingleton<IslamPreferences>(
      await IslamPreferencesImpl.create(),
    );
    var requests = 0;
    final referral = ReferralUseCase(
      serverUrl: 'https://server.example',
      // The first answer takes two seconds, and no other one ever comes.
      client: MockClient((_) async {
        if (requests++ > 0) await Completer<void>().future;
        await Future<void>.delayed(const Duration(seconds: 2));
        return http.Response('{"code":"K7M2QX9F","link":"$_link"}', 201);
      }),
    );

    final strings = await open(
      tester,
      Scaffold(body: InviteFriendOption(referral: referral)),
    );
    expect(requests, 1);
    await tester.pump(const Duration(seconds: 2));

    await tester.tap(find.text(strings.inviteAFriend));
    await tester.pump();

    expect(shared.single, InviteFriendUsecase.message(_invite));
    // Lets the background request give up.
    await tester.pump(const Duration(seconds: 6));
  });

  for (final language in ['ar', 'en']) {
    testWidgets('the screen shows my link and shares it ($language)', (
      tester,
    ) async {
      final strings = await open(
        tester,
        ContactsScreen(referral: _with(_link)),
        language: language,
      );
      await tester.pumpAndSettle();

      expect(find.text(strings.your_invite_link), findsOneWidget);
      expect(
        tester.widget<SelectableText>(find.byType(SelectableText)).data,
        _link,
      );

      await tester.tap(find.byIcon(Icons.ios_share_rounded));
      await tester.pumpAndSettle();

      expect(shared.single, startsWith(strings.shareMessageTitle));
      expect(shared.single, endsWith(_link));
      expect(shared.single, isNot(contains(AppConstant.iOSInviteLink)));
    });

    testWidgets('the share pop-up shows my link and sends it ($language)', (
      tester,
    ) async {
      final strings = await open(
        tester,
        Scaffold(body: ShareAppDialogWidget(referral: _with(_link))),
        language: language,
      );
      await tester.pumpAndSettle();

      expect(find.text(strings.your_invite_link), findsOneWidget);

      final button = find.text(strings.shareOnSocialMedia);
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pumpAndSettle();

      expect(shared.single, InviteFriendUsecase.message(_invite));
    });
  }

  testWidgets('with no link yet, nothing new shows and the stores are shared', (
    tester,
  ) async {
    final strings = await open(tester, ContactsScreen(referral: _with(null)));
    await tester.pumpAndSettle();

    expect(find.text(strings.your_invite_link), findsNothing);
    expect(find.byType(SelectableText), findsNothing);

    await tester.tap(find.byIcon(Icons.ios_share_rounded));
    await tester.pumpAndSettle();

    expect(shared.single, contains(AppConstant.androidInviteLink));
    expect(shared.single, endsWith(AppConstant.iOSInviteLink));
  });

  testWidgets('sharing waits for a slow answer, and sends once', (
    tester,
  ) async {
    final answer = Completer<ReferralInvite?>();
    await open(tester, ContactsScreen(referral: _Referral(answer.future)));

    await tester.tap(find.byIcon(Icons.ios_share_rounded));
    await tester.tap(find.byIcon(Icons.ios_share_rounded));
    await tester.pump(const Duration(seconds: 1));
    expect(shared, isEmpty);

    answer.complete(_invite);
    await tester.pumpAndSettle();

    expect(shared.single, endsWith(_link));
  });

  for (final language in ['ar', 'en']) {
    for (final allowed in [false, true]) {
      testWidgets('a small phone with large text fits the link '
          '($language, contacts allowed: $allowed)', (tester) async {
        allowContacts = allowed;
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        await open(
          tester,
          ContactsScreen(referral: _with(_link)),
          language: language,
          textScale: 2,
        );
        await tester.pumpAndSettle();

        expect(find.byType(SelectableText), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
