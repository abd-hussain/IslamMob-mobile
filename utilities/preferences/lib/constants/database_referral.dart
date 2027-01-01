/// Field names of what invitations keep on the phone.
class DatabaseFieldReferralConstant {
  /// The random number that stands for this install. It is sent to the two
  /// invitation routes of our server and nowhere else.
  static const String installKey = "referralInstallKey";

  /// This install's own invite code, as the server last gave it.
  static const String ownCode = "referralCode";

  /// The link to share for that code. Absent while the server has none.
  static const String ownLink = "referralLink";

  /// Written once, at the first start of a version with invitations: false for
  /// an update from an earlier version.
  static const String isNewInstall = "referralIsNewInstall";

  /// When that first start was, in milliseconds.
  static const String firstStart = "referralFirstStart";

  /// A friend's code that still has to be sent.
  static const String friendCode = "referralFriendCode";

  /// When that code arrived, in milliseconds.
  static const String friendCodeSince = "referralFriendCodeSince";

  /// Set once no friend's code may be taken any more.
  static const String closed = "referralClosed";
}
