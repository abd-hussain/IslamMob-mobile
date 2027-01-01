/// Constants for database field names used in Hisn Al-Muslim (Fortress of the Muslim) features.
///
/// This class provides static constants for database field names related to
/// Hisn Al-Muslim, which is a collection of Islamic supplications and prayers.
/// These constants ensure consistency when accessing database fields across
/// the application.
class DatabaseFieldInHisnAlMuslimConstant {
  /// Database field name for storing the user's favorite supplications list.
  ///
  /// This field contains the list of Hisn Al-Muslim supplications that the user
  /// has marked as favorites for quick access and reference.
  static const String favoriteList = "favoriteList";

  /// Database field name remembering that a favourite saved before the rain
  /// chapter got its own number has been carried over.
  static const String rainChapterFavoriteMoved =
      "hisnRainChapterFavoriteMoved";
}
