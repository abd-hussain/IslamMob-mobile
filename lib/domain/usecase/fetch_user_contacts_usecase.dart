import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:islam_app/domain/model/user_contacts.dart';

/// Reads the phone's contacts for the invitation screen.
///
/// The list stays in memory on the phone. It is never stored or uploaded.
class FetchUserContactsUsecase {
  /// Asks for read-only access to the contacts.
  static Future<bool> requestPermission() =>
      FlutterContacts.requestPermission(readonly: true);

  /// The contacts that have a phone number.
  ///
  /// Only the name and the first number are kept: the screen needs no more.
  static Future<List<UserContacts>> call() async {
    // The plugin reads phone numbers only together with the other properties.
    final List<Contact> contacts = await FlutterContacts.getContacts(
      withProperties: true,
    );

    return [
      for (final Contact item in contacts)
        if (item.phones.isNotEmpty && item.phones.first.number.isNotEmpty)
          UserContacts(
            fullName: item.displayName != ""
                ? item.displayName
                : "${item.name.first} ${item.name.last}",
            mobileNumber: item.phones.first.number.replaceAll(" ", ""),
          ),
    ];
  }
}
