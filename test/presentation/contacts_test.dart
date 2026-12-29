import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:islam_app/domain/constants/app_constant.dart';
import 'package:islam_app/l10n/gen/app_localizations.dart';
import 'package:islam_app/presentation/contacts/contacts_screen.dart';
// ignore: depend_on_referenced_packages
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';

/// The phone's way of opening the SMS app.
class _SmsApp extends UrlLauncherPlatform {
  final List<String> opened = [];
  bool opens = true;

  @override
  Null get linkDelegate => null;

  @override
  Future<bool> launchUrl(String url, LaunchOptions options) async {
    opened.add(url);
    return opens;
  }
}

/// The invitation screen: the user sends it from their own phone.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const contactsChannel = MethodChannel('github.com/QuisApp/flutter_contacts');
  const shareChannel = MethodChannel('dev.fluttercommunity.plus/share');

  final contactCalls = <String>[];
  final shared = <Map<Object?, Object?>>[];
  late _SmsApp smsApp;
  var allowContacts = true;

  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    contactCalls.clear();
    shared.clear();
    allowContacts = true;
    UrlLauncherPlatform.instance = smsApp = _SmsApp();

    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(contactsChannel, (call) async {
      contactCalls.add(call.method);
      if (call.method == 'requestPermission') return allowContacts;
      return [
        {
          'id': '1',
          'displayName': 'Ahmad',
          'phones': [
            {'number': '+962 79 000 0001'},
            {'number': '+962 79 000 0009'},
          ],
        },
        {
          'id': '2',
          'displayName': 'Sara',
          'phones': [
            {'number': '+962790000002'},
          ],
        },
        {'id': '3', 'displayName': 'No Phone'},
      ];
    });
    messenger.setMockMethodCallHandler(shareChannel, (call) async {
      shared.add(call.arguments as Map<Object?, Object?>);
      return 'done';
    });
  });

  tearDown(() {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(contactsChannel, null);
    messenger.setMockMethodCallHandler(shareChannel, null);
  });

  Future<IslamMobLocalizations> openScreen(
    WidgetTester tester, [
    String language = 'en',
  ]) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: Locale(language),
        localizationsDelegates: IslamMobLocalizations.localizationsDelegates,
        supportedLocales: IslamMobLocalizations.supportedLocales,
        home: const ContactsScreen(),
      ),
    );
    await tester.pumpAndSettle();
    return IslamMobLocalizations.delegate.load(Locale(language));
  }

  /// Taps, then waits: the list is rebuilt by its own builder.
  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  final Finder shareButton = find.byIcon(Icons.ios_share_rounded);

  for (final language in ['ar', 'en']) {
    testWidgets('with nobody ticked, the share sheet sends the invitation '
        '($language)', (tester) async {
      final strings = await openScreen(tester, language);
      await tap(tester, shareButton);

      final text = shared.single['text']! as String;
      expect(text, startsWith(strings.shareMessageTitle));
      expect(text, contains(strings.shareMessageBody));
      expect(text, contains(AppConstant.androidInviteLink));
      expect(text, endsWith(AppConstant.iOSInviteLink));
      // iOS needs the place of the button.
      expect(shared.single['originWidth']! as double, greaterThan(0));
      expect(smsApp.opened, isEmpty);
    });
  }

  testWidgets('contacts with a number are listed', (tester) async {
    await openScreen(tester);

    expect(find.text('Ahmad'), findsOneWidget);
    expect(find.text('Sara'), findsOneWidget);
    expect(find.text('No Phone'), findsNothing);
  });

  testWidgets('the ticked person gets an SMS, to their first number only', (
    tester,
  ) async {
    final strings = await openScreen(tester);
    await tap(tester, find.text('Ahmad'));
    await tap(tester, shareButton);

    final String sms = smsApp.opened.single;
    expect(sms, startsWith('sms:+962790000001?body='));
    expect(
      Uri.decodeComponent(sms.split('?body=').last),
      contains(strings.shareMessageBody),
    );
    expect(shared, isEmpty);
  });

  testWidgets('without an SMS app, the share sheet opens', (tester) async {
    await openScreen(tester);
    smsApp.opens = false;
    await tap(tester, find.text('Sara'));
    await tap(tester, shareButton);

    expect(smsApp.opened, hasLength(1));
    expect(shared, hasLength(1));
  });

  testWidgets('without permission, inviting still works and nothing is read', (
    tester,
  ) async {
    allowContacts = false;
    final strings = await openScreen(tester);

    expect(find.text(strings.no_permission_for_contact), findsOneWidget);
    await tap(tester, shareButton);

    expect(shared, hasLength(1));
    expect(contactCalls, ['requestPermission']);
  });

  group('Contacts stay on the phone', () {
    /// The files of the app and its packages that hold [text].
    Set<String> filesWith(String text) => {
      for (final folder in ['lib', 'utilities'])
        for (final file in Directory(folder).listSync(recursive: true))
          if (file is File &&
              file.path.endsWith('.dart') &&
              (file.path.startsWith('lib/') || file.path.contains('/lib/')) &&
              file.readAsStringSync().contains(text))
            file.path,
    };

    test('no code names the old contacts collection', () {
      expect(filesWith("'user_contacts'"), isEmpty);
      expect(filesWith('"user_contacts"'), isEmpty);
    });

    test('only the invitation screen reads the contacts', () {
      expect(filesWith('package:flutter_contacts/'), {
        'lib/domain/usecase/fetch_user_contacts_usecase.dart',
      });
      expect(filesWith('FetchUserContactsUsecase.'), {
        'lib/presentation/contacts/bloc/contacts_bloc.dart',
      });
    });
  });
}
