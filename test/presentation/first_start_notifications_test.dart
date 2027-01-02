// ignore: depend_on_referenced_packages
import 'package:firebase_core_platform_interface/test.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islam_app/domain/repository/local_notifications.dart';
import 'package:islam_app/l10n/gen/app_localizations.dart';
import 'package:islam_app/my_app/locator.dart';
import 'package:islam_app/presentation/inboarding/widgets/notification_view.dart';
import 'package:preferences/preferences.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/place_fakes.dart';

class _Notifications extends FakeNotifications {
  @override
  Future<void> initialize() async {}
}

/// Moves time on, as the animation never settles.
Future<void> _wait(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 1));
  await tester.pump(const Duration(seconds: 1));
}

/// Off to the phone's settings, and back.
Future<void> _leaveAndReturn(WidgetTester tester) async {
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  await _wait(tester);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setupFirebaseCoreMocks();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const permissions = MethodChannel('flutter.baseflow.com/permissions/methods');
  const messaging = MethodChannel('plugins.flutter.io/firebase_messaging');
  late _Notifications notifications;
  // What the permission request answers: 1 granted, 0 refused.
  late int answer;

  setUp(() async {
    notifications = _Notifications();
    answer = 1;
    messenger
      ..setMockMethodCallHandler(permissions, (call) async {
        if (call.method == 'requestPermissions') {
          return {for (final id in call.arguments as List) id: answer};
        }
        return answer;
      })
      ..setMockMethodCallHandler(messaging, (call) async => {'token': 'test'});
    SharedPreferences.setMockInitialValues({});
    locator
      ..registerSingleton<IslamPreferences>(await IslamPreferencesImpl.create())
      ..registerSingleton<LocalNotificationRepository>(notifications);
  });

  tearDown(() async {
    messenger
      ..setMockMethodCallHandler(permissions, null)
      ..setMockMethodCallHandler(messaging, null);
    await locator.reset();
  });

  /// Shows the step and taps "allow".
  Future<IslamMobLocalizations> allow(
    WidgetTester tester,
    Locale locale,
  ) async {
    // A small phone, such as an iPhone SE.
    tester.view.physicalSize = const Size(750, 1334);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        locale: locale,
        localizationsDelegates: IslamMobLocalizations.localizationsDelegates,
        supportedLocales: IslamMobLocalizations.supportedLocales,
        home: Scaffold(
          body: SafeArea(
            child: NotificationInBoardingView(doneSelection: () {}),
          ),
        ),
      ),
    );
    await tester.pump();
    final localize = await IslamMobLocalizations.delegate.load(locale);
    await tester.tap(find.text(localize.allowNotifications));
    await _wait(tester);
    return localize;
  }

  for (final locale in const [Locale('en'), Locale('ar')]) {
    testWidgets('granted but off: shows the refused screen ($locale)', (
      tester,
    ) async {
      notifications.allowed = false;

      final localize = await allow(tester, locale);

      expect(
        find.text(localize.whyyoushouldallownotification),
        findsOneWidget,
      );
      expect(find.text(localize.notificationPermissionSuccses), findsNothing);
    });

    testWidgets('refused but on: shows success ($locale)', (tester) async {
      answer = 0;

      final localize = await allow(tester, locale);

      expect(
        find.text(localize.notificationPermissionSuccses),
        findsOneWidget,
      );
      expect(find.text(localize.whyyoushouldallownotification), findsNothing);
    });

    testWidgets('turned on in the phone settings: success ($locale)', (
      tester,
    ) async {
      answer = 0;
      notifications.allowed = false;
      final localize = await allow(tester, locale);

      // Back without having changed anything.
      await _leaveAndReturn(tester);
      expect(
        find.text(localize.whyyoushouldallownotification),
        findsOneWidget,
      );

      notifications.allowed = true;
      await _leaveAndReturn(tester);

      expect(
        find.text(localize.notificationPermissionSuccses),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  }
}
