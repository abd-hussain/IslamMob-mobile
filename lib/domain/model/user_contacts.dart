import 'package:freezed_annotation/freezed_annotation.dart';

part 'user_contacts.freezed.dart';

/// A contact shown on the invitation screen. It never leaves the phone.
@freezed
abstract class UserContacts with _$UserContacts {
  factory UserContacts({
    @Default('') String fullName,
    @Default('') String mobileNumber,
    @Default(false) bool selected,
  }) = _UserContacts;
}
