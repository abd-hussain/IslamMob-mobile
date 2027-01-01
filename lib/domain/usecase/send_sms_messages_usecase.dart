import 'package:url_launcher/url_launcher.dart';

/// Writes a message in the phone's own SMS app. The user presses send.
class SendSmsMessagesUsecase {
  /// Opens the SMS app with [message] written to [mobileNumbers].
  ///
  /// Returns `false` when no SMS app could be opened.
  static Future<bool> sendBulkSMS({
    required List<String> mobileNumbers,
    required String message,
  }) async {
    // Join multiple numbers with a comma
    final String numbers = mobileNumbers.join(',');

    try {
      // No canLaunchUrl first: Android 11 and newer answers "no" for SMS
      // unless the manifest asks about it, though opening works.
      return await launchUrl(
        // Encode the message to handle special characters.
        Uri.parse('sms:$numbers?body=${Uri.encodeComponent(message)}'),
      );
    } on Exception {
      return false;
    }
  }
}
