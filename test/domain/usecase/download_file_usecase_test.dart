import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islam_app/domain/usecase/download_file_usecase.dart';

/// Downloads from a server on this computer, so failures are real ones.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const paths = MethodChannel('plugins.flutter.io/path_provider');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const stall = Duration(milliseconds: 500);
  late Directory folder;
  late HttpServer server;

  setUp(() async {
    // Tests block real requests by default.
    HttpOverrides.global = null;
    folder = await Directory.systemTemp.createTemp('download');
    messenger.setMockMethodCallHandler(paths, (_) async => folder.path);
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) async {
      final response = request.response..bufferOutput = false;
      if (request.uri.path == '/missing') {
        response.statusCode = 404;
        await response.close();
        return;
      }
      response.contentLength = 4;
      response.add([1]);
      await response.flush();
      // Never sends the rest.
      if (request.uri.path == '/stalls') return;
      // Slow, but every part arrives in time.
      for (var i = 0; i < 3; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 250));
        response.add([1]);
        await response.flush();
      }
      await response.close();
    });
  });

  tearDown(() async {
    await server.close(force: true);
    messenger.setMockMethodCallHandler(paths, null);
    await folder.delete(recursive: true);
  });

  /// How the download of [path] ends.
  Future<String> download(String path, {CancelToken? token}) async {
    final ended = Completer<String>();
    final usecase = DownloadFileUsecase(stall: stall);
    await usecase.startDownloading(
      fileUrl: 'http://127.0.0.1:${server.port}/$path',
      fileNameWithExtension: 'copy.pdf',
      cancelToken: token ?? CancelToken(),
      progressCallback: (_, _) {},
      finishCallback: (_) => ended.complete('finished'),
      errorCallback: () => ended.complete('failed'),
    );
    return ended.isCompleted ? ended.future : 'silent';
  }

  test('a slow download may take longer than the waiting time', () async {
    expect(await download('slow'), 'finished');
    expect(await DownloadFileUsecase().fileSize('copy.pdf'), 4);
  });

  test('a download that stops arriving fails and leaves no file', () async {
    expect(await download('stalls'), 'failed');
    expect(await DownloadFileUsecase().fileSize('copy.pdf'), isNull);
  });

  test('a missing file fails', () async {
    expect(await download('missing'), 'failed');
    expect(await DownloadFileUsecase().fileSize('copy.pdf'), isNull);
  });

  test('cancelling is not a failure and leaves no file', () async {
    final token = CancelToken();
    Timer(const Duration(milliseconds: 100), token.cancel);

    expect(await download('stalls', token: token), 'silent');
    expect(await DownloadFileUsecase().fileSize('copy.pdf'), isNull);
  });
}
