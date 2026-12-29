import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islam_app/domain/model/report_request.dart';
import 'package:islam_app/domain/usecase/report_usecase.dart';

/// A problem report goes to one address only: no second recipient, no copy and
/// no hidden copy. The check reads what the app hands to the phone's mail app.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('flutter_email_sender');
  const onlyAddress = 'abd.alhaj.hussain@gmail.com';

  final calls = <MethodCall>[];

  setUp(() {
    calls.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call);
          return null;
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  Future<Map<Object?, Object?>> send(ReportRequest report) async {
    await ReportUseCase().addNewReportOrSuggestion(reportData: report);
    expect(calls.single.method, 'send');
    return calls.single.arguments as Map<Object?, Object?>;
  }

  void expectOneRecipient(Map<Object?, Object?> email) {
    expect(email['recipients'], [onlyAddress]);
    expect(email['cc'], anyOf(isNull, isEmpty));
    expect(email['bcc'], anyOf(isNull, isEmpty));
  }

  for (final entry in {
    'Arabic': 'مواقيت الصلاة غير صحيحة',
    'English': 'The prayer times are wrong',
  }.entries) {
    test('a report in ${entry.key} goes to one address only', () async {
      final email = await send(ReportRequest(content: entry.value));

      expectOneRecipient(email);
      expect(email['body'], entry.value);
    });
  }

  test('a report with pictures goes to one address only', () async {
    final email = await send(
      ReportRequest(
        content: 'With pictures',
        attach1: File('one.png'),
        attach2: File('two.png'),
        attach3: File('three.png'),
      ),
    );

    expectOneRecipient(email);
    expect(email['attachment_paths'], ['one.png', 'two.png', 'three.png']);
  });
}
