import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islam_app/domain/usecase/application_version_usecase.dart';
import 'package:islam_app/domain/usecase/invite_friend_usecase.dart';
import 'package:islam_app/l10n/gen/app_localizations.dart';
import 'package:islam_app/my_app/islam_mob_app/routes.dart';
import 'package:islam_app/my_app/locator.dart';
import 'package:islam_app/presentation/about_us/widgets/about_mark.dart';
import 'package:islam_app/presentation/about_us/widgets/about_page.dart';
// ignore: depend_on_referenced_packages
import 'package:package_info_plus/package_info_plus.dart';

/// About, Privacy and Terms.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const shareChannel = MethodChannel('dev.fluttercommunity.plus/share');
  final shared = <Map<Object?, Object?>>[];

  setUp(() {
    PackageInfo.setMockInitialValues(
      appName: 'Islam Mob',
      packageName: 'test',
      version: '9.8.7',
      buildNumber: '1',
      buildSignature: '',
    );
    locator.registerSingleton<ApplicationVersionUsecase>(
      ApplicationVersionUsecase(),
    );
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

  /// A small phone whose text is set to [textScale].
  void smallPhone(WidgetTester tester, {double textScale = 1}) {
    tester.view.physicalSize = const Size(640, 1136);
    tester.view.devicePixelRatio = 2;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }

  /// [route] opened from another page, with the text lock the app has.
  Future<void> open(
    WidgetTester tester,
    String route,
    String language, {
    Brightness brightness = Brightness.light,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: Locale(language),
        localizationsDelegates: IslamMobLocalizations.localizationsDelegates,
        supportedLocales: IslamMobLocalizations.supportedLocales,
        theme: ThemeData(useMaterial3: false, brightness: brightness),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.noScaling),
          child: child!,
        ),
        onGenerateRoute: (settings) => MaterialPageRoute<void>(
          builder: (_) => routes[settings.name]!,
        ),
        // Not "/", which would ask for a route of its own first.
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.pushNamed(context, route),
              child: const Text('came from here'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('came from here'));
    await tester.pumpAndSettle();
  }

  RenderParagraph paragraph(WidgetTester tester, String text) =>
      tester.renderObject<RenderParagraph>(
        find.descendant(of: find.text(text), matching: find.byType(RichText)),
      );

  /// Scrolls to [text] and checks that all of it can be read.
  Future<void> expectWhole(WidgetTester tester, String text) async {
    final finder = find.text(text);
    // About builds its lower rows as they come near.
    if (finder.evaluate().isEmpty) {
      await tester.scrollUntilVisible(finder, 200);
    }
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();

    expect(paragraph(tester, text).didExceedMaxLines, isFalse, reason: text);
    expect(paragraph(tester, text).maxLines, isNull, reason: text);
    final rect = tester.getRect(finder);
    expect(rect.left, greaterThanOrEqualTo(0), reason: text);
    expect(rect.right, lessThanOrEqualTo(320), reason: text);
  }

  List<String> termsTexts(IslamMobLocalizations s) => [
    s.termstitle1,
    s.termsdesc1,
    s.termstitle2,
    s.termsdesc2,
    s.termstitle3,
    s.termsdesc31,
    s.termsdesc32,
    s.termsdesc33,
    s.termstitle4,
    s.termsdesc4,
    s.termstitle5,
    s.termsdesc5,
    s.termstitle6,
    s.termsdesc61,
    s.termsdesc62,
    s.termsdesc63,
    s.termsdesc64,
    s.termstitle7,
    s.termsdesc7,
    s.termstitle8,
    s.termsdesc8,
  ];

  for (final language in ['ar', 'en']) {
    final strings = lookupIslamMobLocalizations(Locale(language));

    for (final brightness in Brightness.values) {
      for (final textScale in [1.0, 3.0]) {
        final variant = '$language, ${brightness.name}, text x$textScale';

        testWidgets('About is whole ($variant)', (tester) async {
          smallPhone(tester, textScale: textScale);
          await open(
            tester,
            RoutesConstants.aboutUsScreen,
            language,
            brightness: brightness,
          );

          for (final text in [
            strings.appName,
            strings.appshortdesc,
            strings.privacypolicy,
            strings.termsandconditions,
            strings.appmaindesc,
            strings.about1,
            strings.about2,
            strings.about3,
            strings.about5,
            strings.about6,
            strings.appmaindesc2,
            strings.inviteAFriend,
            '${strings.version} 9.8.7',
            strings.rightsreserved,
          ]) {
            await expectWhole(tester, text);
          }
          expect(find.text(strings.supportus), findsNothing);
          expect(tester.takeException(), isNull);
        });

        for (final route in [
          RoutesConstants.privacyPolicyScreen,
          RoutesConstants.termsConditionScreen,
        ]) {
          testWidgets('all of $route can be read ($variant)', (tester) async {
            smallPhone(tester, textScale: textScale);
            await open(tester, route, language, brightness: brightness);

            final isPrivacy = route == RoutesConstants.privacyPolicyScreen;
            for (final text in [
              ...termsTexts(strings),
              if (isPrivacy) ...[
                strings.location_privecy_title,
                strings.locationDataDisclosure,
              ],
            ]) {
              await expectWhole(tester, text);
            }

            // The end of the page comes fully onto the screen.
            await tester.drag(
              find.byType(SingleChildScrollView),
              const Offset(0, -20000),
            );
            await tester.pumpAndSettle();
            expect(
              tester.getRect(find.text(strings.termsdesc8)).bottom,
              lessThanOrEqualTo(568),
            );
            expect(tester.takeException(), isNull);

            final AboutColors look = brightness == Brightness.dark
                ? AboutColors.dark
                : AboutColors.light;
            expect(
              tester.widget<Scaffold>(find.byType(Scaffold)).backgroundColor,
              look.page,
            );
          });
        }
      }
    }

    testWidgets('About is in the drawn order ($language)', (tester) async {
      // Tall enough to lay out the whole page at once.
      tester.view.physicalSize = const Size(390, 3000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await open(tester, RoutesConstants.aboutUsScreen, language);

      final tops = [
        for (final text in [
          strings.appName,
          strings.privacypolicy,
          strings.termsandconditions,
          strings.appmaindesc,
          strings.appmaindesc2,
          strings.inviteAFriend,
          '${strings.version} 9.8.7',
          strings.rightsreserved,
        ])
          tester.getTopLeft(find.text(text)).dy,
      ];
      for (var i = 1; i < tops.length; i++) {
        expect(tops[i], greaterThan(tops[i - 1]), reason: 'item $i');
      }
    });

    // The test font is far wider than a phone's, so large text is tried on a
    // 375 wide phone rather than the smallest one.
    for (final (double textScale, Size screen) in [
      (1.0, const Size(320, 568)),
      (3.0, const Size(375, 667)),
    ]) {
      testWidgets(
        'both legal rows show without scrolling ($language, x$textScale)',
        (tester) async {
          smallPhone(tester, textScale: textScale);
          tester.view.physicalSize = screen * 2;
          await open(tester, RoutesConstants.aboutUsScreen, language);

          for (final text in [
            strings.privacypolicy,
            strings.termsandconditions,
          ]) {
            final row = find.widgetWithText(AboutRow, text);
            expect(
              tester.getRect(row).bottom,
              lessThanOrEqualTo(screen.height),
            );
          }
        },
      );
    }

    testWidgets('the icon stands beside the name, at the start ($language)', (
      tester,
    ) async {
      smallPhone(tester);
      await open(tester, RoutesConstants.aboutUsScreen, language);

      final mark = tester.getRect(find.byType(AboutMark));
      final name = tester.getRect(find.text(strings.appName));
      final desc = tester.getRect(find.text(strings.appshortdesc));
      expect(mark.center.dy, greaterThan(name.top));
      expect(mark.center.dy, lessThan(desc.bottom));
      if (language == 'ar') {
        expect(mark.right, 320 - 20);
        expect(name.right, lessThan(mark.left));
        expect(desc.right, name.right);
      } else {
        expect(mark.left, 20);
        expect(name.left, greaterThan(mark.right));
        expect(desc.left, name.left);
      }

      // The teal top is the whole width and has square corners.
      final top = find.ancestor(
        of: find.byType(AboutMark),
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is ColoredBox && widget.color == AboutColors.light.teal,
        ),
      );
      expect(tester.getRect(top).width, 320);
      expect(
        find.ancestor(
          of: find.byType(AboutMark),
          matching: find.byWidgetPredicate(
            (widget) => widget is ClipRRect || widget is DecoratedBox,
          ),
        ),
        findsNothing,
      );
    });

    for (final (String route, String Function() title) in [
      (RoutesConstants.aboutUsScreen, () => strings.aboutus),
      (RoutesConstants.privacyPolicyScreen, () => strings.privacypolicy),
      (RoutesConstants.termsConditionScreen, () => strings.termsandconditions),
    ]) {
      testWidgets('teal bar, title next to the arrow: $route ($language)', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await open(tester, route, language);

        final bar = tester.widget<AppBar>(find.byType(AppBar));
        expect(bar.backgroundColor, AboutColors.light.teal);

        final words = find.descendant(
          of: find.byType(AppBar),
          matching: find.text(title()),
        );
        expect(
          tester.widget<Text>(words).style!.color,
          AboutColors.light.onTeal,
        );
        final arrow = tester.getRect(find.byType(BackButton));
        final text = tester.getRect(words);
        final double gap = language == 'ar'
            ? arrow.left - text.right
            : text.left - arrow.right;
        expect(gap, inInclusiveRange(0, 16));
      });
    }

    testWidgets('reading text grows to 200%, About to 130% ($language)', (
      tester,
    ) async {
      smallPhone(tester, textScale: 3);

      await open(tester, RoutesConstants.termsConditionScreen, language);
      expect(
        paragraph(tester, strings.termsdesc1).textScaler.scale(10),
        closeTo(20, 0.01),
      );

      await tester.pumpWidget(const SizedBox());
      await open(tester, RoutesConstants.aboutUsScreen, language);
      await tester.scrollUntilVisible(find.text(strings.appmaindesc), 200);
      expect(
        paragraph(tester, strings.appmaindesc).textScaler.scale(10),
        closeTo(13, 0.01),
      );
    });

    for (final (String route, String Function() row) in [
      (RoutesConstants.privacyPolicyScreen, () => strings.privacypolicy),
      (RoutesConstants.termsConditionScreen, () => strings.termsandconditions),
    ]) {
      testWidgets('back from $route goes where you came from ($language)', (
        tester,
      ) async {
        // Opened from another page.
        await open(tester, route, language);
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();
        expect(find.text('came from here'), findsOneWidget);

        // Opened from About.
        await tester.pumpWidget(const SizedBox());
        await open(tester, RoutesConstants.aboutUsScreen, language);
        await tester.scrollUntilVisible(find.text(row()), 200);
        await tester.ensureVisible(find.text(row()));
        await tester.pumpAndSettle();
        await tester.tap(find.text(row()));
        await tester.pumpAndSettle();
        expect(find.text(strings.termsdesc1), findsOneWidget);
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();
        expect(find.text(strings.termsdesc1), findsNothing);
        expect(find.text(strings.aboutus), findsOneWidget);
      });
    }

    testWidgets('inviting a friend from About ($language)', (tester) async {
      await open(tester, RoutesConstants.aboutUsScreen, language);

      final row = find.text(strings.inviteAFriend);
      await tester.scrollUntilVisible(row, 200);
      await tester.ensureVisible(row);
      await tester.pumpAndSettle();
      final centre = tester.getCenter(row);
      await tester.tap(row);
      await tester.pumpAndSettle();

      final sent = shared.single;
      expect(sent['text'], InviteFriendUsecase.message());
      // iPhone and iPad need the place of the row.
      final origin = Rect.fromLTWH(
        sent['originX']! as double,
        sent['originY']! as double,
        sent['originWidth']! as double,
        sent['originHeight']! as double,
      );
      expect(origin.contains(centre), isTrue);
      expect(origin.height, lessThan(200));
    });

    test('no blanket disclaimer in the terms ($language)', () {
      expect(strings.termsdesc7, isNot(contains('damages')));
      expect(strings.termsdesc7, isNot(contains('أضرار')));
    });
  }

  test('the cut-out of the logo is the Mushaf alone, and all of it', () async {
    final codec = await ui.instantiateImageCodec(
      await File(AboutMark.asset).readAsBytes(),
    );
    final image = (await codec.getNextFrame()).image;
    expect(image.width, AboutMark.logoSide);
    expect(image.height, AboutMark.logoSide);
    final ByteData data = (await image.toByteData(
      format: ui.ImageByteFormat.rawStraightRgba,
    ))!;

    // The green of a solid pixel, or null: soft edges tell no colour.
    int? green(int x, int y) {
      final int at = (y * image.width + x) * 4;
      return data.getUint8(at + 3) < 250 ? null : data.getUint8(at + 1);
    }

    final area = AboutMark.area;
    // The Mushaf is the lighter teal (0x84), the crescent and star darker.
    bool isDarker(int value) => value < 0x70;
    var mushaf = 0;
    for (var y = area.top.toInt(); y < area.bottom; y++) {
      for (var x = area.left.toInt(); x < area.right; x++) {
        final int? value = green(x, y);
        if (value == null) continue;
        expect(isDarker(value), isFalse, reason: 'crescent or star at $x,$y');
        mushaf++;
      }
    }
    expect(mushaf, greaterThan(3000));

    // The crescent and star are left above it.
    var above = 0;
    for (var y = 100; y < area.top; y++) {
      for (var x = 200; x < 300; x++) {
        final int? value = green(x, y);
        if (value != null && isDarker(value)) above++;
      }
    }
    expect(above, greaterThan(500));

    // Nothing of the Mushaf is cut off: the pixels around the cut are clear.
    for (var x = area.left.toInt(); x < area.right; x++) {
      expect(green(x, area.bottom.toInt()), isNull, reason: 'below at $x');
      final int? top = green(x, area.top.toInt() - 3);
      expect(top == null || isDarker(top), isTrue, reason: 'above at $x');
    }
    for (var y = area.top.toInt(); y < area.bottom; y++) {
      expect(green(area.left.toInt() - 1, y), isNull, reason: 'left at $y');
      expect(green(area.right.toInt(), y), isNull, reason: 'right at $y');
    }
  });
}
