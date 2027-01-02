import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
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

  /// Set to hold a choice while it is being saved.
  static Completer<void>? saving;

  @override
  Future<void> use(QuranPrints print) async {
    await saving?.future;
    await super.use(print);
  }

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
    int? sizeBytes,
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

  for (final locale in const [Locale('en'), Locale('ar')]) {
    testWidgets('the place stands right above «متابعة القراءة» ($locale)', (
      tester,
    ) async {
      final localize = await open(tester, locale);
      final place = find.text(
        localize.quranPrintsPlace(localize.quranSorahName2, 5),
      );
      final facts = find.text('English · ${localize.quranPrintsSize('2.0')}');
      final button = find.ancestor(
        of: find.text(localize.quranPrintsContinue),
        matching: find.byType(FilledButton),
      );

      final tops = [
        for (final part in [find.text('About a'), facts, place, button])
          tester.getTopLeft(part).dy,
      ];
      expect(tops, [...tops]..sort());
      // Nothing stands between the place and the button.
      expect(
        tester.getTopLeft(button).dy - tester.getBottomLeft(place).dy,
        lessThanOrEqualTo(12),
      );
      final style = tester.widget<Text>(place).style!;
      expect(style.fontWeight, FontWeight.w600);
      expect(
        style.fontSize,
        greaterThan(tester.widget<Text>(facts).style!.fontSize!),
      );
    });
  }

  testWidgets('before anything is read there is no place line', (tester) async {
    await locator<IslamPreferences>().setValue(
      key: DatabaseFieldQuranCopyConstant.quranKaremLastPageNumber,
      value: '1',
    );
    final localize = await open(tester);

    expect(find.text(localize.quranPrintsContinue), findsOneWidget);
    expect(find.textContaining('page'), findsNothing);
  });

  testWidgets('switching asks nothing, and keeps the page and bookmarks', (
    tester,
  ) async {
    await locator<IslamPreferences>().setValue(
      key: DatabaseFieldQuranCopyConstant.quranKaremBookMarkList,
      value: <int>[3, 9],
    );
    final localize = await open(tester);

    await _tap(tester, _button('Copy b', localize.use));

    expect(find.byType(AlertDialog), findsNothing);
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
    // The reason stands where the downloads would be, under their heading.
    final tops = [
      for (final text in [
        'Copy b',
        localize.quranPrintsToDownload,
        localize.quranPrintsOffline,
      ])
        tester.getTopLeft(find.text(text)).dy,
    ];
    expect(tops, [...tops]..sort());

    // The internet returns.
    _Server.online = true;
    await _tap(tester, find.text(localize.quranPrintsTryAgain));
    expect(find.text(localize.quranPrintsOffline), findsNothing);
    expect(find.text('Copy c'), findsOneWidget);

    _Server.online = false;
    await _tap(tester, find.byType(BackButton));
    await _tap(tester, find.text('open'));
    await _tap(tester, _button('Copy b', localize.use));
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

    final tops = [
      for (final text in [
        localize.quranPrintsNoneYet,
        localize.qurancopytitle,
        localize.quranPrintsToDownload,
        localize.quranPrintsOffline,
      ])
        tester.getTopLeft(find.text(text)).dy,
    ];
    expect(tops, [...tops]..sort());
    expect(find.text(localize.quranPrintsTryAgain), findsOneWidget);
  });

  testWidgets('a server that fails is named, with a retry', (tester) async {
    // A visit that works keeps the details on the phone.
    final localize = await open(tester);
    await _tap(tester, find.byType(BackButton));

    _Server.list = [];
    await _tap(tester, find.text('open'));

    expect(find.text(localize.quranPrintsServerError), findsOneWidget);
    // The copies on the phone stay on top; the reason stands where the
    // downloads would be, under their heading.
    final tops = [
      for (final text in [
        localize.quranPrintsReadingNow,
        'Copy a',
        localize.quranPrintsContinue,
        'Copy b',
        localize.quranPrintsToDownload,
        localize.quranPrintsServerError,
      ])
        tester.getTopLeft(find.text(text)).dy,
    ];
    expect(tops, [...tops]..sort());
    expect(find.text('Copy c'), findsNothing);

    _Server.list = [_copy('a'), _copy('c')];
    await _tap(tester, find.text(localize.quranPrintsTryAgain));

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
    expect(find.text(localize.qurancopytitle), findsOneWidget);
    expect(find.text(localize.quranPrintsReadingNow), findsNothing);
    expect(find.text(localize.quranPrintsOnPhone), findsNothing);
    expect(find.text(localize.download), findsNWidgets(3));
  });

  testWidgets('the texts are the ones in the confirmed design', (tester) async {
    final ar = await IslamMobLocalizations.delegate.load(const Locale('ar'));
    final en = await IslamMobLocalizations.delegate.load(const Locale('en'));

    expect(en.quranPrintsReadingNow, 'You are reading this one');
    expect(ar.quranPrintsPlace('الكهف', 295), 'سورة الكهف · صفحة 295');
    expect(en.quranPrintsPlace('Al-Kahf', 295), 'Surah Al-Kahf · Page 295');
    expect(
      ar.quranPrintsServerError,
      'تعذّر عرض المصاحف الآن. حاول بعد قليل.',
    );
    expect(
      en.quranPrintsServerError,
      "We can't show the Mushafs now. Try again soon.",
    );
    expect(
      ar.quranPrintsDownloadFailed,
      'تعذّر التحميل. تحقق من الاتصال بالإنترنت.',
    );
    expect(
      en.quranPrintsDownloadFailed,
      'Download failed. Check your internet connection.',
    );
    expect(ar.quranPrintsOffline, 'لتحميل مصاحف أخرى اتصل بالإنترنت');
    expect(
      en.quranPrintsOffline,
      'Connect to the internet to download more Mushafs',
    );
    expect(ar.quranPrintsNoneYet, 'لتتمكن من القراءة حمّل مصحفًا');
    expect(en.quranPrintsNoneYet, 'Download a Mushaf to start reading');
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

    await _tap(tester, find.text(localize.quranPrintsTryAgain));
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

  testWidgets('a download that ends as Cancel is tapped keeps the screen', (
    tester,
  ) async {
    final localize = await open(tester);

    await _tap(tester, _button('Copy c', localize.download));
    await tester.tap(find.text(localize.cancel));
    // The window is still closing when the file arrives.
    await tester.pump();
    _Files.finish!();
    await _wait(tester);

    expect(find.text(localize.quranprints), findsOneWidget);
  });

  /// Puts the small sample picture at [url] in Flutter's image memory, so the
  /// test says when it arrives or fails, without a network.
  Future<Completer<ImageInfo>> sample(WidgetTester tester, String url) async {
    final picture = Completer<ImageInfo>();
    final key = await ResizeImage(
      CachedNetworkImageProvider(url),
      width: 240,
    ).obtainKey(ImageConfiguration.empty);
    imageCache.putIfAbsent(
      key,
      () => OneFrameImageStreamCompleter(picture.future),
    );
    addTearDown(imageCache.clear);
    return picture;
  }

  testWidgets('the sample page opens large and closes', (tester) async {
    const url = 'https://example.invalid/page.png';
    final picture = await sample(tester, url);
    _Server.list = [_copy('c', sample: url)];
    final localize = await open(tester);

    final image = await tester.runAsync(
      () => createTestImage(width: 9, height: 13),
    );
    picture.complete(ImageInfo(image: image!));
    await _wait(tester);

    await _tap(
      tester,
      find.bySemanticsLabel(localize.quranPrintsSample('Copy c')),
    );
    await _tap(tester, find.text(localize.close));

    expect(find.text(localize.close), findsNothing);
  });

  testWidgets('a sample picture that failed opens nothing', (tester) async {
    const url = 'https://example.invalid/missing.png';
    final picture = await sample(tester, url);
    _Server.list = [_copy('c', sample: url)];
    final localize = await open(tester);

    picture.completeError(Exception('no picture'));
    await _wait(tester);

    expect(
      find.bySemanticsLabel(localize.quranPrintsSample('Copy c')),
      findsNothing,
    );
    await _tap(tester, find.byIcon(Icons.menu_book_outlined));
    expect(find.text(localize.close), findsNothing);
  });

  testWidgets('only «متابعة القراءة» is filled, and the copy being read stands '
      'out', (tester) async {
    final localize = await open(tester, const Locale('ar'));

    expect(find.byType(FilledButton), findsOneWidget);
    expect(
      find.ancestor(
        of: find.text(localize.quranPrintsContinue),
        matching: find.byType(FilledButton),
      ),
      findsOneWidget,
    );
    for (final button in [
      _button('Copy b', localize.use),
      _button('Copy c', localize.download),
    ]) {
      final outlined = tester.widget<OutlinedButton>(
        find.ancestor(of: button, matching: find.byType(OutlinedButton)),
      );
      expect(
        outlined.style!.shape!.resolve({}),
        const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
        ),
      );
      expect(outlined.style!.side!.resolve({})!.color, const Color(0xff0B5C60));
    }

    // The label and the icon are inside the tinted panel of the copy.
    final panel = find.ancestor(
      of: find.text('Copy a'),
      matching: find.byType(QuranCopyCard),
    );
    for (final inside in [
      find.text(localize.quranPrintsReadingNow),
      find.byIcon(Icons.menu_book),
    ]) {
      expect(find.descendant(of: panel, matching: inside), findsOneWidget);
    }
    Card card(String name) => tester.widget<Card>(
      find.ancestor(of: find.text(name), matching: find.byType(Card)),
    );
    expect(card('Copy a').color, isNotNull);
    expect(card('Copy b').color, isNull);
    expect(tester.widget<Text>(find.text('Copy a')).style!.fontSize, 24);
    expect(tester.widget<Text>(find.text('Copy b')).style!.fontSize, isNot(24));
  });

  testWidgets('two quick taps on «استخدام» choose only once', (tester) async {
    _Server.saving = Completer<void>();
    addTearDown(() => _Server.saving = null);
    var done = 0;
    final localize = await IslamMobLocalizations.delegate.load(
      const Locale('en'),
    );
    await tester.pumpWidget(
      app(
        const Locale('en'),
        Scaffold(body: QuranCopyView(doneSelection: () => done++)),
      ),
    );
    await _wait(tester);

    await tester.ensureVisible(_button('Copy b', localize.use));
    await _wait(tester);
    await tester.tap(_button('Copy b', localize.use));
    await tester.tap(_button('Copy b', localize.use));
    _Server.saving!.complete();
    await _wait(tester);

    expect(done, 1);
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
    // Nothing is filled here: «متابعة القراءة» is not on this list.
    expect(find.byType(FilledButton), findsNothing);
    await _tap(tester, _button('Copy a', localize.use));

    expect(done, 1);
    expect(_page, '5');
  });
}
