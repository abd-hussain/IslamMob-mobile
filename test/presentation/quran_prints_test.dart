import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islam_app/domain/model/quran_prints.dart';
import 'package:islam_app/domain/usecase/download_file_usecase.dart';
import 'package:islam_app/domain/usecase/quran_prints_usecase.dart';
import 'package:islam_app/l10n/gen/app_localizations.dart';
import 'package:islam_app/my_app/locator.dart';
import 'package:islam_app/presentation/inboarding/widgets/quran_copy_view.dart';
import 'package:islam_app/presentation/quran_prints/quran_prints_screen.dart';
import 'package:islam_app/presentation/quran_prints/widgets/quran_copy_card.dart';
import 'package:preferences/preferences.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences/shared_preferences.dart';

const _mb = 1024 * 1024;

/// Made-up copies: the screen must show only what the list says.
QuranPrints _copy(String file, {String? sample}) => QuranPrints(
  fieldName: file,
  nameReferance: 'Copy $file',
  description: 'About $file',
  language: 'en',
  previewImage: sample ?? '',
  attachmentLocation: 'https://example.invalid/$file',
  juz2ToPageNumbers: const {'jusone': 1},
  sorahToPageNumbers: const {'quranSorahName1': 1, 'quranSorahName2': 2},
  hidden: false,
);

/// The server's list. Null never answers.
class _Server extends QuranPrintsUsecase {
  static List<QuranPrints>? list = [];
  static bool online = true;

  @override
  Future<bool> isOnline() async => online;

  @override
  Future<List<QuranPrints>> getQuranPrints() =>
      list == null ? Completer<List<QuranPrints>>().future : Future.value(list);
}

/// The phone's files, and a download the test ends by hand.
class _Files extends DownloadFileUsecase {
  static final Map<String, int> sizes = {};
  static int started = 0;
  static CancelToken? token;
  static void Function(int, int)? progress;
  static void Function()? fail;
  static void Function()? finish;

  @override
  Future<int?> fileSize(String fileNameWithExtension) async =>
      sizes[fileNameWithExtension];

  @override
  Future<void> startDownloading({
    required String fileNameWithExtension,
    required String fileUrl,
    required CancelToken cancelToken,
    required Function(int receivedBytes, int totalBytes) progressCallback,
    required Function(String filePath) finishCallback,
    void Function()? errorCallback,
  }) async {
    started++;
    token = cancelToken;
    progress = progressCallback;
    fail = errorCallback;
    finish = () {
      sizes[fileNameWithExtension] = 3 * _mb;
      finishCallback(fileNameWithExtension);
    };
  }
}

String _stored(String key) =>
    locator<IslamPreferences>().getValue(key: key, defaultValue: '');

String get _chosen =>
    _stored(DatabaseFieldQuranCopyConstant.quranKaremPrintNameToUse);

String get _page =>
    _stored(DatabaseFieldQuranCopyConstant.quranKaremLastPageNumber);

/// The loading rows never settle, so this moves time on instead.
Future<void> _wait(WidgetTester tester) async {
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 400));
  }
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await _wait(tester);
  await tester.tap(finder);
  await _wait(tester);
}

/// The button of the copy called [name].
Finder _button(String name, String label) => find.descendant(
  of: find.ancestor(
    of: find.text(name),
    matching: find.byType(QuranCopyCard),
  ),
  matching: find.text(label),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const permissions = MethodChannel('flutter.baseflow.com/permissions/methods');
  Object? result;

  setUp(() async {
    _Server.online = true;
    result = null;
    messenger.setMockMethodCallHandler(permissions, (call) async {
      if (call.method == 'requestPermissions') {
        return {for (final id in call.arguments as List) id: 1};
      }
      return 1;
    });
    _Server.list = [_copy('a'), _copy('b'), _copy('c')];
    _Files.sizes
      ..clear()
      ..addAll({'a': 2 * _mb, 'b': 5 * _mb ~/ 2});
    _Files.started = 0;
    SharedPreferences.setMockInitialValues({
      DatabaseFieldQuranCopyConstant.quranKaremPrintNameToUse: 'a',
      DatabaseFieldQuranCopyConstant.quranKaremLastPageNumber: '5',
      DatabaseFieldQuranCopyConstant.quranKaremSorahToPageNumbers:
          '{"quranSorahName1":1,"quranSorahName2":2}',
    });
    locator
      ..registerSingleton<IslamPreferences>(await IslamPreferencesImpl.create())
      ..registerFactory<DownloadFileUsecase>(_Files.new)
      ..registerFactory<QuranPrintsUsecase>(_Server.new);
  });

  tearDown(() async {
    messenger.setMockMethodCallHandler(permissions, null);
    await locator.reset();
  });

  Widget app(Locale locale, Widget home) => MaterialApp(
    locale: locale,
    theme: ThemeData(useMaterial3: false),
    localizationsDelegates: IslamMobLocalizations.localizationsDelegates,
    supportedLocales: IslamMobLocalizations.supportedLocales,
    home: home,
  );

  /// Opens the Mushafs screen from a page that keeps what it returns.
  Future<IslamMobLocalizations> open(
    WidgetTester tester, [
    Locale locale = const Locale('en'),
  ]) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      app(
        locale,
        Builder(
          builder: (context) => TextButton(
            onPressed: () async => result = await Navigator.of(context).push(
              MaterialPageRoute<bool>(
                builder: (_) => const QuranPrintsScreen(),
              ),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await _tap(tester, find.text('open'));
    return IslamMobLocalizations.delegate.load(locale);
  }

  for (final locale in const [Locale('en'), Locale('ar')]) {
    testWidgets('three parts, with the copy being read on top ($locale)', (
      tester,
    ) async {
      final localize = await open(tester, locale);

      final tops = [
        for (final text in [
          localize.quranPrintsReadingNow,
          'Copy a',
          localize.quranPrintsOnPhone,
          'Copy b',
          localize.quranPrintsToDownload,
          'Copy c',
        ])
          tester.getTopLeft(find.text(text)).dy,
      ];
      expect(tops, [...tops]..sort());
      expect(find.text(localize.quranprints), findsOneWidget);
      expect(
        find.text(
          localize.quranPrintsPlace(localize.quranSorahName2, 5),
        ),
        findsOneWidget,
      );
      expect(
        find.text('English · ${localize.quranPrintsSize('2.0')}'),
        findsOneWidget,
      );
      // No size is known for a copy that isn't on the phone.
      expect(find.text('English'), findsOneWidget);
      expect(
        Directionality.of(tester.element(find.text('Copy a'))),
        locale.languageCode == 'ar' ? TextDirection.rtl : TextDirection.ltr,
      );
    });

    testWidgets('large text on a small phone cuts nothing ($locale)', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final localize = await open(tester, locale);
      tester.view.physicalSize = const Size(640, 1136);
      tester.view.devicePixelRatio = 2;
      await _wait(tester);

      await tester.scrollUntilVisible(
        _button('Copy c', localize.download),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('continue reading returns to the reader', (tester) async {
    final localize = await open(tester);

    await _tap(tester, find.text(localize.quranPrintsContinue));

    expect(result, isTrue);
    expect(_chosen, 'a');
    expect(_page, '5');
  });

  testWidgets('before anything is read there is no place line', (tester) async {
    await locator<IslamPreferences>().setValue(
      key: DatabaseFieldQuranCopyConstant.quranKaremLastPageNumber,
      value: '1',
    );
    final localize = await open(tester);

    expect(find.text(localize.quranPrintsContinue), findsOneWidget);
    expect(find.textContaining('page'), findsNothing);
  });

  testWidgets('switching asks, and keeps the page and bookmarks', (
    tester,
  ) async {
    await locator<IslamPreferences>().setValue(
      key: DatabaseFieldQuranCopyConstant.quranKaremBookMarkList,
      value: <int>[3, 9],
    );
    final localize = await open(tester);

    await _tap(tester, _button('Copy b', localize.use));
    expect(find.text(localize.quranPrintsSwitchTitle), findsOneWidget);
    expect(
      find.textContaining(localize.quranPrintsSwitchPage(5)),
      findsOneWidget,
    );
    await _tap(tester, find.text(localize.cancel));
    expect(_chosen, 'a');

    await _tap(tester, _button('Copy b', localize.use));
    await _tap(
      tester,
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text(localize.use),
      ),
    );

    expect(result, isTrue);
    expect(_chosen, 'b');
    expect(_page, '5');
    expect(
      locator<IslamPreferences>().getValue(
        key: DatabaseFieldQuranCopyConstant.quranKaremBookMarkList,
        defaultValue: <dynamic>[],
      ),
      [3, 9],
    );
  });

  testWidgets('without internet the copies on the phone stay usable', (
    tester,
  ) async {
    // A visit with internet keeps the details on the phone.
    final localize = await open(tester);
    await _tap(tester, find.byType(BackButton));

    _Server.online = false;
    await _tap(tester, find.text('open'));

    expect(find.text(localize.quranPrintsOffline), findsOneWidget);
    expect(find.text('Copy a'), findsOneWidget);
    expect(find.text('About b'), findsOneWidget);
    expect(find.text('Copy c'), findsNothing);
    expect(find.text(localize.quranPrintsToDownload), findsNothing);

    // The internet returns.
    _Server.online = true;
    await _tap(tester, find.text(localize.titleofretry));
    expect(find.text(localize.quranPrintsOffline), findsNothing);
    expect(find.text('Copy c'), findsOneWidget);

    _Server.online = false;
    await _tap(tester, find.byType(BackButton));
    await _tap(tester, find.text('open'));
    await _tap(tester, _button('Copy b', localize.use));
    await _tap(
      tester,
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text(localize.use),
      ),
    );
    expect(_chosen, 'b');
    expect(
      locator<IslamPreferences>().getValue(
        key: DatabaseFieldQuranCopyConstant.quranKaremSorahToPageNumbers,
        defaultValue: <dynamic, dynamic>{},
      ),
      {'quranSorahName1': 1, 'quranSorahName2': 2},
    );
  });

  testWidgets('after the update, the chosen copy works without internet', (
    tester,
  ) async {
    // Nothing is saved about the copies yet.
    _Server.online = false;
    final localize = await open(tester);

    expect(find.text(localize.quranPrintsYourCopy), findsOneWidget);
    await _tap(tester, find.text(localize.quranPrintsContinue));
    expect(result, isTrue);
  });

  testWidgets('without internet and without a copy, it says why', (
    tester,
  ) async {
    _Server.online = false;
    _Files.sizes.clear();
    final localize = await open(tester);

    expect(find.text(localize.quranPrintsOfflineEmpty), findsOneWidget);
    expect(find.text(localize.titleofretry), findsOneWidget);
  });

  testWidgets('a server that fails is named, with a retry', (tester) async {
    _Server.list = [];
    final localize = await open(tester);

    expect(find.text(localize.quranPrintsServerError), findsOneWidget);
    expect(find.text(localize.quranPrintsContinue), findsOneWidget);

    _Server.list = [_copy('a'), _copy('c')];
    await _tap(tester, find.text(localize.titleofretry));

    expect(find.text(localize.quranPrintsServerError), findsNothing);
    expect(find.text('Copy c'), findsOneWidget);
  });

  testWidgets('a server that never answers does not load for ever', (
    tester,
  ) async {
    _Server.list = null;
    _Files.sizes.clear();
    final localize = await open(tester);
    expect(find.text(localize.quranPrintsServerError), findsNothing);

    await tester.pump(const Duration(seconds: 21));
    await _wait(tester);

    expect(find.text(localize.quranPrintsServerError), findsOneWidget);
  });

  testWidgets('a phone with no Mushaf says so', (tester) async {
    _Files.sizes.clear();
    final localize = await open(tester);

    expect(find.text(localize.quranPrintsNoneYet), findsOneWidget);
    expect(find.text(localize.quranPrintsReadingNow), findsNothing);
    expect(find.text(localize.quranPrintsOnPhone), findsNothing);
    expect(find.text(localize.download), findsNWidgets(3));
  });

  testWidgets('a download shows its progress, fails, and is tried again', (
    tester,
  ) async {
    final localize = await open(tester);

    await _tap(tester, _button('Copy c', localize.download));
    _Files.progress!(45, 100);
    await tester.pump();
    expect(find.text('45%'), findsOneWidget);

    _Files.fail!();
    await tester.pump();
    expect(find.text(localize.quranPrintsDownloadFailed), findsOneWidget);
    expect(find.text('45%'), findsNothing);

    await _tap(tester, find.text(localize.titleofretry));
    expect(_Files.started, 2);
    expect(find.text('0%'), findsOneWidget);

    _Files.finish!();
    await _wait(tester);

    expect(find.byType(AlertDialog), findsNothing);
    expect(_button('Copy c', localize.use), findsOneWidget);
    expect(find.text(localize.quranPrintsToDownload), findsNothing);
    // The copy being read did not change.
    expect(_chosen, 'a');
  });

  testWidgets('cancel stops the download', (tester) async {
    final localize = await open(tester);

    await _tap(tester, _button('Copy c', localize.download));
    await _tap(tester, find.text(localize.cancel));

    expect(_Files.token!.isCancelled, isTrue);
    expect(find.byType(AlertDialog), findsNothing);
    expect(_button('Copy c', localize.download), findsOneWidget);
  });

  testWidgets('the sample page opens large and closes', (tester) async {
    _Server.list = [_copy('c', sample: 'https://example.invalid/page.png')];
    final localize = await open(tester);

    await _tap(
      tester,
      find.bySemanticsLabel(localize.quranPrintsSample('Copy c')),
    );
    await _tap(tester, find.text(localize.close));

    expect(find.text(localize.close), findsNothing);
  });

  testWidgets('a screen reader hears which copy a button is for', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final localize = await open(tester);

    expect(
      find.bySemanticsLabel('${localize.download}: Copy c'),
      findsOneWidget,
    );
    handle.dispose();
  });

  testWidgets('continuing takes corrected page numbers, keeping the page', (
    tester,
  ) async {
    _Server.list = [
      _copy('a').copyWith(
        sorahToPageNumbers: const {'quranSorahName1': 1, 'quranSorahName2': 3},
      ),
    ];
    final localize = await open(tester);

    await _tap(tester, find.text(localize.quranPrintsContinue));

    expect(_page, '5');
    expect(
      locator<IslamPreferences>().getValue(
        key: DatabaseFieldQuranCopyConstant.quranKaremSorahToPageNumbers,
        defaultValue: <dynamic, dynamic>{},
      ),
      {'quranSorahName1': 1, 'quranSorahName2': 3},
    );
  });

  for (final locale in const [Locale('en'), Locale('ar')]) {
    testWidgets('first setup with large text cuts nothing ($locale)', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(640, 1136);
      tester.view.devicePixelRatio = 2;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final localize = await IslamMobLocalizations.delegate.load(locale);

      await tester.pumpWidget(
        app(locale, Scaffold(body: QuranCopyView(doneSelection: () {}))),
      );
      await _wait(tester);

      expect(find.text(localize.qurancopytitle), findsOneWidget);
      await tester.scrollUntilVisible(
        _button('Copy c', localize.download),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('first setup shows the same rows and «تخطي»', (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    var done = 0;
    const locale = Locale('ar');
    final localize = await IslamMobLocalizations.delegate.load(locale);
    await tester.pumpWidget(
      app(locale, Scaffold(body: QuranCopyView(doneSelection: () => done++))),
    );
    await _wait(tester);

    expect(find.text(localize.skip), findsOneWidget);
    expect(find.text(localize.quranPrintsContinue), findsNothing);
    await _tap(tester, _button('Copy a', localize.use));

    expect(done, 1);
    expect(_page, '5');
  });
}
