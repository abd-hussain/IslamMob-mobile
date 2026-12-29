import 'dart:async';

import 'package:azkar/azkar.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islam_app/domain/constants/argument_constant.dart';
import 'package:islam_app/l10n/gen/app_localizations.dart';
import 'package:islam_app/my_app/locator.dart';
import 'package:islam_app/presentation/azkar_after_salah/azkar_after_salah_screen.dart';
import 'package:islam_app/presentation/azkar_after_salah/widget/zeker_view.dart';
import 'package:islam_app/presentation/home_tab/widgets/toolbar_shortcut/toolbar_shortcut_view.dart';
import 'package:preferences/preferences.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _sunnahNote = 'السنّة أن تُقال بعد السلام مباشرة';
const _salamNote = 'يُقال قبل السلام أو بعده، على خلاف بين العلماء';

// 12:00 in Amman.
final _monday = DateTime.utc(2026, 12, 28, 9);
final _friday = DateTime.utc(2027, 1, 1, 9);

Widget _app({required Widget home, String language = 'ar', RouteFactory? on}) {
  return MaterialApp(
    locale: Locale(language),
    localizationsDelegates: IslamMobLocalizations.localizationsDelegates,
    supportedLocales: IslamMobLocalizations.supportedLocales,
    onGenerateRoute: on,
    home: home,
  );
}

Route<void> _azkarRoute(RouteSettings settings, DateTime now) {
  return MaterialPageRoute<void>(
    settings: settings,
    builder: (_) =>
        AzkarAfterSalahScreen(now: () => now, banner: const SizedBox()),
  );
}

/// Opens the screen for [prayer], with room for the whole list.
Future<void> _open(
  WidgetTester tester,
  AzkarSalahTimeState prayer, {
  required DateTime now,
  String language = 'ar',
  Size size = const Size(800, 6000),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    _app(
      language: language,
      home: const SizedBox(),
      on: (settings) => _azkarRoute(settings, now),
    ),
  );
  unawaited(
    tester
        .state<NavigatorState>(find.byType(Navigator))
        .pushNamed('azkar', arguments: {ArgumentConstant.salahTime: prayer}),
  );
  await tester.pumpAndSettle();
}

String _title(WidgetTester tester) => tester
    .widget<Text>(
      find.descendant(of: find.byType(AppBar), matching: find.byType(Text)),
    )
    .data!;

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
    // Offline, so that nothing is sent to analytics.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('dev.fluttercommunity.plus/connectivity'),
          (call) async => ['none'],
        );
  });

  final names = {
    const AzkarSalahTimeState.fajir(): 'الفجر',
    const AzkarSalahTimeState.zhur(): 'الظهر',
    const AzkarSalahTimeState.asr(): 'العصر',
    const AzkarSalahTimeState.maghrib(): 'المغرب',
    const AzkarSalahTimeState.isha(): 'العشاء',
  };

  for (final MapEntry(key: prayer, value: name) in names.entries) {
    testWidgets('the title names $name', (tester) async {
      await _open(tester, prayer, now: _monday);

      expect(_title(tester), 'الأذكار بعد صلاة $name');
    });
  }

  testWidgets('on Friday the Dhuhr title names no prayer', (tester) async {
    await _open(tester, const AzkarSalahTimeState.zhur(), now: _friday);

    expect(_title(tester), 'الأذكار بعد الصلاة');
  });

  testWidgets('on Friday the other titles still name the prayer', (
    tester,
  ) async {
    await _open(tester, const AzkarSalahTimeState.asr(), now: _friday);

    expect(_title(tester), 'الأذكار بعد صلاة العصر');
  });

  testWidgets('Friday is read on the prayer clock', (tester) async {
    // Friday 00:30 in Amman, still Thursday in UTC.
    await _open(
      tester,
      const AzkarSalahTimeState.zhur(),
      now: DateTime.utc(2026, 12, 31, 21, 30),
    );

    expect(_title(tester), 'الأذكار بعد الصلاة');
  });

  testWidgets('the Friday title in English', (tester) async {
    await _open(
      tester,
      const AzkarSalahTimeState.zhur(),
      now: _friday,
      language: 'en',
    );

    expect(_title(tester), 'Azkar After Salah');
  });

  for (final language in ['ar', 'en']) {
    testWidgets('shows both notes, each once ($language)', (tester) async {
      await _open(
        tester,
        const AzkarSalahTimeState.fajir(),
        now: _monday,
        language: language,
      );

      expect(find.text(_sunnahNote), findsOneWidget);
      expect(find.text(_salamNote), findsOneWidget);
      // The second note belongs to its own dhikr only.
      final card = tester.widget<ZekerView>(
        find.ancestor(
          of: find.text(_salamNote),
          matching: find.byType(ZekerView),
        ),
      );
      expect(card.azkarModel.id, 14);
    });
  }

  testWidgets('names each of the three surahs', (tester) async {
    await _open(tester, const AzkarSalahTimeState.isha(), now: _monday);

    expect(find.text('سورة الإخلاص'), findsOneWidget);
    expect(find.text('سورة الفلق'), findsOneWidget);
    expect(find.text('سورة الناس'), findsOneWidget);
  });

  for (final language in ['ar', 'en']) {
    testWidgets('fits a small phone with large text ($language)', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      await _open(
        tester,
        const AzkarSalahTimeState.fajir(),
        now: _monday,
        language: language,
        size: const Size(320, 568),
      );
      for (var i = 0; i < 20; i++) {
        await tester.drag(find.byType(ListView), const Offset(0, -400));
        await tester.pumpAndSettle();
      }

      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('from Home after Isha, the title says Isha', (tester) async {
    // 22:00 in Amman.
    final now = DateTime.utc(2026, 12, 28, 19);
    await tester.pumpWidget(
      _app(
        home: Scaffold(body: ToolbarShortcutView(now: () => now)),
        on: (settings) => _azkarRoute(settings, now),
      ),
    );

    await tester.tap(find.text('الأذكار بعد الصلاة'));
    await tester.pumpAndSettle();

    expect(_title(tester), 'الأذكار بعد صلاة العشاء');
  });
}
