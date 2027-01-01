import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islam_app/domain/constants/argument_constant.dart';
import 'package:islam_app/domain/model/hisn_al_muslim.dart';
import 'package:islam_app/l10n/gen/app_localizations.dart';
import 'package:islam_app/my_app/locator.dart';
import 'package:islam_app/presentation/hisn_al_muslim/details/hisn_al_muslim_details_screen.dart';
import 'package:preferences/preferences.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences/shared_preferences.dart';

MultiLanguageString _words(String name) =>
    MultiLanguageString(ar: 'ar $name', en: 'en $name');

HisnAlMuslimCounterDetailsModel _counted(
  String name,
  int count, {
  bool hasCounter = true,
}) => HisnAlMuslimCounterDetailsModel(
  descriptionTitle: _words('title $name'),
  description: _words(name),
  references: [_words('source $name')],
  readCount: count,
  hasCounter: hasCounter,
);

/// The share button sends the supplication the user is looking at, not a
/// neighbouring page that was built beside it.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const share = MethodChannel('dev.fluttercommunity.plus/share');
  const connectivity = MethodChannel('dev.fluttercommunity.plus/connectivity');
  const ads = MethodChannel('plugins.flutter.io/google_mobile_ads');
  final shared = <String>[];

  setUp(() async {
    shared.clear();
    messenger
      ..setMockMethodCallHandler(share, (call) async {
        shared.add((call.arguments as Map<Object?, Object?>)['text']! as String);
        return 'done';
      })
      ..setMockMethodCallHandler(connectivity, (call) async => ['none'])
      ..setMockMethodCallHandler(ads, (call) async => null);
    SharedPreferences.setMockInitialValues({
      DatabaseFieldConstant.userLanguageCode: 'en',
    });
    locator.registerSingleton<IslamPreferences>(
      await IslamPreferencesImpl.create(),
    );
  });

  tearDown(() async {
    messenger
      ..setMockMethodCallHandler(share, null)
      ..setMockMethodCallHandler(connectivity, null)
      ..setMockMethodCallHandler(ads, null);
    await locator.reset();
  });

  Future<void> open(
    WidgetTester tester,
    List<HisnAlMuslimCounterDetailsModel> pages,
  ) async {
    final item = HisnAlMuslimModel(
      id: 1,
      title: _words('chapter'),
      details: HisnAlMuslimModelState.counter(pages),
    );
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: IslamMobLocalizations.localizationsDelegates,
        supportedLocales: IslamMobLocalizations.supportedLocales,
        onGenerateRoute: (_) => MaterialPageRoute<void>(
          settings: RouteSettings(
            arguments: {ArgumentConstant.hisnAlMuslimItem: item},
          ),
          builder: (_) => const HisnAlMuslimDetailsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('shares the page on screen with its count and source', (
    tester,
  ) async {
    await open(tester, [
      _counted('first', 1),
      _counted('second', 3),
      _counted('third', 7),
    ]);
    final button = find.byIcon(Icons.ios_share_rounded);

    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(shared.last, startsWith('en title first\n\nen first'));

    await tester.drag(find.byType(PageView), const Offset(-600, 0));
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pumpAndSettle();

    expect(
      shared.last,
      startsWith(
        'en title second\n\nen second\n\nRepetition : (3)\n\nen source second',
      ),
    );
    expect(shared.last, isNot(contains('third')));
    expect(shared.last, isNot(contains('first')));
  });

  testWidgets('a page without a counter has no circle and counts no tap', (
    tester,
  ) async {
    final once = _counted('once', 1, hasCounter: false);
    await open(tester, [once, _counted('thrice', 3, hasCounter: false)]);
    final button = find.byIcon(Icons.ios_share_rounded);

    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.textContaining('Repetition'), findsNothing);
    await tester.tap(find.text('en once'));
    await tester.pumpAndSettle();
    expect(once.currentCount, 0);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(shared.last, isNot(contains('Repetition')));

    // A number above one is still written, because the text asks for it.
    await tester.drag(find.byType(PageView), const Offset(-600, 0));
    await tester.pumpAndSettle();

    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('Repetition : (3)'), findsOneWidget);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(shared.last, contains('Repetition : (3)'));
  });
}
