import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islam_app/l10n/gen/app_localizations.dart';
import 'package:islam_app/presentation/hisn_al_muslim/details/bloc/hisn_al_muslim_details_bloc.dart';
import 'package:islam_app/shared_widgets/dialogs/share_app/share_app_widget.dart';

/// iOS refuses to open the share sheet without the place of the button.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('dev.fluttercommunity.plus/share');
  final calls = <Map<Object?, Object?>>[];

  setUp(() {
    calls.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call.arguments as Map<Object?, Object?>);
          return 'done';
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  testWidgets('sharing the app sends the place of the button', (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: IslamMobLocalizations.localizationsDelegates,
        supportedLocales: IslamMobLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => showDialog<void>(
              context: context,
              builder: (_) => const Dialog(
                child: SingleChildScrollView(child: ShareAppDialogWidget()),
              ),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    final localize = await IslamMobLocalizations.delegate.load(
      const Locale('en'),
    );
    final button = find.text(localize.shareOnSocialMedia);
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    final buttonCentre = tester.getCenter(button);
    await tester.tap(button);
    await tester.pumpAndSettle();

    final sent = calls.single;
    final origin = Rect.fromLTWH(
      sent['originX']! as double,
      sent['originY']! as double,
      sent['originWidth']! as double,
      sent['originHeight']! as double,
    );
    expect(origin.contains(buttonCentre), isTrue);
  });

  test('sharing a supplication passes the place on', () async {
    final bloc = HisnAlMuslimDetailsBloc()
      ..add(
        const HisnAlMuslimDetailsEvent.shareItem(
          title: 'title',
          origin: Rect.fromLTWH(10, 20, 30, 40),
        ),
      );
    await bloc.close();

    expect(calls.single['originX'], 10);
    expect(calls.single['originHeight'], 40);
  });
}
