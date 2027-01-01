import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islam_app/l10n/gen/app_localizations.dart';
import 'package:islam_app/my_app/locator.dart';
import 'package:islam_app/presentation/pray_notification_setting/widgets/notifications_off_view.dart';

import '../helpers/place_fakes.dart';

void main() {
  late FakeNotifications notifications;

  setUp(() async {
    notifications = FakeNotifications();
    await registerPlaceServices(
      saved: savedAmman,
      location: FakeLocation(),
      notifications: notifications,
    );
  });

  tearDown(() async => locator.reset());

  Future<IslamMobLocalizations> show(
    WidgetTester tester, {
    Locale locale = const Locale('en'),
    double textScale = 1,
  }) async {
    // A small, old phone.
    tester.view.physicalSize = const Size(640, 1136);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        locale: locale,
        localizationsDelegates: IslamMobLocalizations.localizationsDelegates,
        supportedLocales: IslamMobLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: const Scaffold(
          body: SingleChildScrollView(child: NotificationsOffView()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return IslamMobLocalizations.delegate.load(locale);
  }

  testWidgets('takes no room while notifications are allowed', (tester) async {
    final localize = await show(tester);

    expect(find.text(localize.notificationsOffWarning), findsNothing);
    expect(tester.getSize(find.byType(NotificationsOffView)).height, 0);
  });

  for (final locale in const [Locale('en'), Locale('ar')]) {
    testWidgets('warns, with a way to the settings ($locale)', (tester) async {
      notifications.allowed = false;

      final localize = await show(tester, locale: locale, textScale: 2);

      expect(find.text(localize.notificationsOffWarning), findsOneWidget);
      expect(find.text(localize.nolocationPermissionButton), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('goes away and plans again once they are allowed', (
    tester,
  ) async {
    notifications.allowed = false;
    final localize = await show(tester);
    expect(notifications.cancels, 0);

    // Off to the phone's settings, and back.
    notifications.allowed = true;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();

    expect(find.text(localize.notificationsOffWarning), findsNothing);
    expect(notifications.cancels, 1);
    expect(notifications.scheduled, isNotEmpty);
  });
}
