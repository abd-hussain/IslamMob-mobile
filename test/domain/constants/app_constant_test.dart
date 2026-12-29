import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:islam_app/domain/constants/app_constant.dart';

void main() {
  group('Invitation links', () {
    test('Google Play link opens this app', () {
      final Uri link = Uri.parse(AppConstant.androidInviteLink);

      expect(link.scheme, 'https');
      expect(link.host, 'play.google.com');
      expect(link.path, '/store/apps/details');
      expect(link.queryParameters['id'], AppConstant.androidAppId);
    });

    test('App Store link opens this app', () {
      final Uri link = Uri.parse(AppConstant.iOSInviteLink);

      expect(link.scheme, 'https');
      expect(link.host, 'apps.apple.com');
      expect(link.pathSegments, contains('id${AppConstant.iOSAppId}'));
    });

    test('are used by the two invitations and nowhere else', () {
      final Set<String> files = Directory('lib')
          .listSync(recursive: true)
          .whereType<File>()
          .where((file) => file.path.endsWith('.dart'))
          .where((file) => file.readAsStringSync().contains('InviteLink'))
          .map((file) => file.path)
          .toSet();

      expect(files, {
        'lib/domain/constants/app_constant.dart',
        'lib/presentation/contacts/contacts_screen.dart',
        'lib/shared_widgets/dialogs/share_app/share_app_widget.dart',
      });
    });
  });

  group('Plain store links', () {
    test('carry no campaign label', () {
      expect(Uri.parse(AppConstant.androidAppLink).queryParameters, {
        'id': AppConstant.androidAppId,
      });
      expect(Uri.parse(AppConstant.iOSAppLink).hasQuery, isFalse);
    });
  });
}
