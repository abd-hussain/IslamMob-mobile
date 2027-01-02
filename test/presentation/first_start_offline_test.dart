import 'dart:async';

// ignore: depend_on_referenced_packages
import 'package:firebase_core_platform_interface/test.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islam_app/domain/repository/local_notifications.dart';
import 'package:islam_app/domain/usecase/download_file_usecase.dart';
import 'package:islam_app/domain/usecase/quran_prints_usecase.dart';
import 'package:islam_app/l10n/gen/app_localizations.dart';
import 'package:islam_app/my_app/locator.dart';
import 'package:islam_app/presentation/inboarding/bloc/inboarding/inboarding_bloc.dart';
import 'package:islam_app/presentation/inboarding/widgets/location_view.dart';
import 'package:islam_app/presentation/inboarding/widgets/notification_view.dart';
import 'package:islam_app/presentation/inboarding/widgets/quran_copy_view.dart';
import 'package:preferences/preferences.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences/shared_preferences.dart';

/// Planning real notifications needs a phone.
class _Notifications extends LocalNotificationRepository {
  @override
  Future<void> initialize() async {}

  @override
  Future<bool> areNotificationsAllowed() async => true;
}

String _stored(String key) =>
    locator<IslamPreferences>().getValue(key: key, defaultValue: '');

/// A small phone, such as an iPhone SE.
Future<void> _pumpStep(WidgetTester tester, Locale locale, Widget step) async {
  tester.view.physicalSize = const Size(750, 1334);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      locale: locale,
      localizationsDelegates: IslamMobLocalizations.localizationsDelegates,
      supportedLocales: IslamMobLocalizations.supportedLocales,
      home: Scaffold(body: SafeArea(child: step)),
    ),
  );
  await tester.pump();
}

/// The animations never settle, so this moves time on instead.
Future<void> _wait(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 1));
  await tester.pump(const Duration(seconds: 1));
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await _wait(tester);
  await tester.tap(finder);
  await _wait(tester);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setupFirebaseCoreMocks();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const permissions = MethodChannel('flutter.baseflow.com/permissions/methods');
  const connectivity = MethodChannel('dev.fluttercommunity.plus/connectivity');
  const messaging = MethodChannel('plugins.flutter.io/firebase_messaging');
  final asked = <String>[];

  setUp(() async {
    messenger
      ..setMockMethodCallHandler(permissions, (call) async {
        // Granted, whether it asks or only reads.
        if (call.method == 'requestPermissions') {
          return {for (final id in call.arguments as List) id: 1};
        }
        return 1;
      })
      ..setMockMethodCallHandler(connectivity, (call) async => ['none'])
      // Offline, the token never arrives.
      ..setMockMethodCallHandler(messaging, (call) {
        asked.add(call.method);
        return Completer<Object?>().future;
      });
    asked.clear();
    SharedPreferences.setMockInitialValues({});
    locator
      ..registerSingleton<IslamPreferences>(await IslamPreferencesImpl.create())
      ..registerSingleton<LocalNotificationRepository>(_Notifications())
      ..registerFactory<DownloadFileUsecase>(DownloadFileUsecase.new)
      ..registerFactory<QuranPrintsUsecase>(QuranPrintsUsecase.new);
  });

  tearDown(() async {
    messenger
      ..setMockMethodCallHandler(permissions, null)
      ..setMockMethodCallHandler(connectivity, null)
      ..setMockMethodCallHandler(messaging, null);
    await locator.reset();
  });

  for (final locale in const [Locale('en'), Locale('ar')]) {
    testWidgets('location without internet: pick from the list ($locale)', (
      tester,
    ) async {
      var done = false;
      await _pumpStep(
        tester,
        locale,
        LocationInBoardingView(doneSelection: () => done = true),
      );
      final localize = await IslamMobLocalizations.delegate.load(locale);

      await _tap(tester, find.text(localize.allowgetlocation));
      await _tap(
        tester,
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text(localize.allow_location),
        ),
      );

      expect(
        find.text(localize.pleasecheckyourinternetconnection),
        findsOneWidget,
      );
      await tester.scrollUntilVisible(
        find.text(localize.egypt),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      // The message at the bottom goes away by itself.
      await tester.pump(const Duration(seconds: 5));
      await _tap(tester, find.text(localize.egypt));

      expect(done, isTrue);
      expect(_stored(DatabaseFieldLocationConstant.selectedCountryCode), 'EG');
    });

    testWidgets('the Quran step can be skipped without internet ($locale)', (
      tester,
    ) async {
      var done = false;
      await _pumpStep(
        tester,
        locale,
        QuranCopyView(doneSelection: () => done = true),
      );
      await _wait(tester);
      final localize = await IslamMobLocalizations.delegate.load(locale);

      expect(find.text(localize.internetconnection), findsOneWidget);
      await _tap(tester, find.text(localize.skip));

      expect(done, isTrue);
    });

    testWidgets('notifications are allowed without internet ($locale)', (
      tester,
    ) async {
      var done = false;
      await _pumpStep(
        tester,
        locale,
        NotificationInBoardingView(doneSelection: () => done = true),
      );
      final localize = await IslamMobLocalizations.delegate.load(locale);

      await _tap(tester, find.text(localize.allowNotifications));
      // The step moves on while the token is still being fetched.
      expect(asked, contains('Messaging#getToken'));
      await _tap(tester, find.text(localize.startPreparingYourAccount));

      expect(done, isTrue);
    });
  }

  testWidgets('skipping while the internet check still runs is safe', (
    tester,
  ) async {
    final answer = Completer<Object?>();
    messenger.setMockMethodCallHandler(connectivity, (_) => answer.future);
    await _pumpStep(
      tester,
      const Locale('en'),
      QuranCopyView(doneSelection: () {}),
    );

    // The step closes, then the answer arrives.
    await tester.pumpWidget(const SizedBox());
    answer.complete(['none']);
    await _wait(tester);

    expect(tester.takeException(), isNull);
  });

  test('the next step does not wait for the usage log', () async {
    // A network without internet: the check before logging hangs.
    messenger.setMockMethodCallHandler(
      connectivity,
      (_) => Completer<Object?>().future,
    );
    final bloc = InboardingBloc()
      ..add(const InboardingEvent.changeInBoardingStage(stage: 2));
    await pumpEventQueue();

    expect(bloc.state.inBoardingStage, 2);
    // Not closed: closing would wait for the log that never ends.
  });
}
