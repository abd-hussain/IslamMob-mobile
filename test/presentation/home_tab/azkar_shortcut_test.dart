import 'package:azkar/azkar.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islam_app/domain/constants/argument_constant.dart';
import 'package:islam_app/l10n/gen/app_localizations.dart';
import 'package:islam_app/my_app/islam_mob_app/routes.dart';
import 'package:islam_app/my_app/locator.dart';
import 'package:islam_app/presentation/home_tab/widgets/toolbar_shortcut/toolbar_shortcut_view.dart';
import 'package:preferences/preferences.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({
      DatabaseFieldLocationConstant.selectedLat: 31.963158,
      DatabaseFieldLocationConstant.selectedLong: 35.930359,
      DatabaseFieldPrayCalculationConstant.selectedDifferenceWithUTCHour: '3',
      DatabaseFieldPrayCalculationConstant.selectedDifferenceWithUTCMin: '0',
    });
    await locator.reset();
    locator.registerSingleton<IslamPreferences>(
      await IslamPreferencesImpl.create(),
    );
  });

  testWidgets('opens the prayer that just passed while Home stays open', (
    tester,
  ) async {
    // Offline, so that nothing is sent to analytics.
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('dev.fluttercommunity.plus/connectivity'),
      (call) async => ['none'],
    );
    final opened = <Object?>[];
    // 02:00 in Amman: after midnight, before Fajr.
    var now = DateTime.utc(2026, 12, 27, 23);

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        localizationsDelegates: IslamMobLocalizations.localizationsDelegates,
        supportedLocales: IslamMobLocalizations.supportedLocales,
        home: Scaffold(body: ToolbarShortcutView(now: () => now)),
        onGenerateRoute: (settings) {
          final arguments = settings.arguments! as Map<String, Object?>;
          opened.add(arguments[ArgumentConstant.salahTime]);
          expect(settings.name, RoutesConstants.azkarAfterSalahScreen);
          return MaterialPageRoute<void>(builder: (_) => const SizedBox());
        },
      ),
    );

    Future<void> openAzkar() async {
      await tester.tap(find.text('الأذكار بعد الصلاة'));
      await tester.pumpAndSettle();
      tester.state<NavigatorState>(find.byType(Navigator)).pop();
      await tester.pumpAndSettle();
    }

    await openAzkar();
    now = DateTime.utc(2026, 12, 28, 5); // 08:00, after sunrise
    await openAzkar();
    now = DateTime.utc(2026, 12, 28, 19); // 22:00, after Isha
    await openAzkar();

    expect(opened, const [
      AzkarSalahTimeState.isha(),
      AzkarSalahTimeState.fajir(),
      AzkarSalahTimeState.isha(),
    ]);
  });
}
