import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islam_app/domain/usecase/download_file_usecase.dart';

/// Stands for a Mushaf: the app looks at how a PDF begins and ends.
final List<int> _pdf = ascii.encode('%PDF-1.7\npages\n%%EOF\n');

/// Downloads from a server on this computer, so failures are real ones.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const paths = MethodChannel('plugins.flutter.io/path_provider');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const stall = Duration(milliseconds: 500);
  late Directory folder;
  late HttpServer server;

  /// Whether the PDF engine opens the downloaded file. It needs a phone.
  late bool opens;

  setUp(() async {
    // Tests block real requests by default.
    HttpOverrides.global = null;
    opens = true;
    folder = await Directory.systemTemp.createTemp('download');
    messenger.setMockMethodCallHandler(paths, (_) async => folder.path);
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) async {
      final response = request.response..bufferOutput = false;
      switch (request.uri.path) {
        case '/missing':
          response.statusCode = 404;
        case '/page':
          // What a hotel's sign-in page looks like to the app.
          response.write('<html>Sign in first</html>');
        case '/half':
          // The server itself has only half a file and says no length.
          response.add(_pdf.sublist(0, _pdf.length ~/ 2));
        case '/closes':
          // The line drops before the promised length has arrived.
          final socket = await response.detachSocket(writeHeaders: false);
          socket
            ..write('HTTP/1.1 200 OK\r\nContent-Length: 100\r\n\r\n')
            ..add(_pdf);
          await socket.flush();
          socket.destroy();
          return;
        default:
          response.contentLength = _pdf.length;
          response.add(_pdf.sublist(0, 4));
          await response.flush();
          // Never sends the rest.
          if (request.uri.path == '/stalls') return;
          // Slow, but every part arrives in time.
          for (final part in [_pdf.sublist(4, 8), _pdf.sublist(8)]) {
            await Future<void>.delayed(const Duration(milliseconds: 300));
            response.add(part);
            await response.flush();
          }
      }
      await response.close();
    });
  });

  tearDown(() async {
    await server.close(force: true);
    messenger.setMockMethodCallHandler(paths, null);
    await folder.delete(recursive: true);
  });

  DownloadFileUsecase usecase() =>
      DownloadFileUsecase(stall: stall, opens: (_) async => opens);

  /// How the download of [path] ends.
  Future<String> download(
    String path, {
    CancelToken? token,
    int? sizeBytes,
  }) async {
    final ended = Completer<String>();
    await usecase().startDownloading(
      fileUrl: 'http://127.0.0.1:${server.port}/$path',
      fileNameWithExtension: 'copy.pdf',
      cancelToken: token ?? CancelToken(),
      progressCallback: (_, _) {},
      finishCallback: (_) => ended.complete('finished'),
      errorCallback: () => ended.complete('failed'),
      sizeBytes: sizeBytes,
    );
    return ended.isCompleted ? ended.future : 'silent';
  }

  Future<int?> size() => usecase().fileSize('copy.pdf');

  /// The names of the files left on the phone.
  List<String> files() => [
    for (final file in folder.listSync()) file.uri.pathSegments.last,
  ];

  test('a slow download may take longer than the waiting time', () async {
    expect(await download('slow'), 'finished');
    expect(await size(), _pdf.length);
    expect(files(), ['copy.pdf']);
  });

  for (final path in ['stalls', 'closes', 'half', 'page', 'missing']) {
    test('"$path" fails and leaves no file', () async {
      expect(await download(path), 'failed');
      expect(await size(), isNull);
      expect(files(), isEmpty);
    });
  }

  test('cancelling is not a failure and leaves no file', () async {
    final token = CancelToken();
    Timer(const Duration(milliseconds: 100), token.cancel);

    expect(await download('stalls', token: token), 'silent');
    expect(files(), isEmpty);
  });

  test('a file of another size than listed is not kept', () async {
    expect(await download('slow', sizeBytes: _pdf.length + 1), 'failed');
    expect(files(), isEmpty);
    expect(await download('slow', sizeBytes: _pdf.length), 'finished');
  });

  test('a file the PDF reader cannot open is not kept', () async {
    opens = false;

    expect(await download('slow'), 'failed');
    expect(files(), isEmpty);
  });

  test('a failed try keeps the older copy', () async {
    await File('${folder.path}/copy.pdf').writeAsBytes(_pdf);

    expect(await download('half'), 'failed');
    expect(await size(), _pdf.length);
  });

  test('what a closed app left behind does not count', () async {
    // Whole or not, it has not passed yet.
    await File('${folder.path}/copy.pdf.part').writeAsBytes(_pdf);
    expect(await size(), isNull);

    expect(await download('slow'), 'finished');
    expect(files(), ['copy.pdf']);
  });
}
