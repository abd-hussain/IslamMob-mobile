import 'package:firebase_manager/firebase_manager.dart';
import 'package:internet_connection_checkup/internet_connection_checkup.dart';
import 'package:islam_app/domain/constants/language_constant.dart';
import 'package:islam_app/domain/model/quran_copy.dart';
import 'package:islam_app/domain/model/quran_prints.dart';
import 'package:islam_app/domain/usecase/setup_user_setting_usecase.dart';
import 'package:islam_app/my_app/locator.dart';
import 'package:logger_manager/logger_manager.dart';
import 'package:preferences/preferences.dart';

/// A use case class that handles loading and managing Quran print editions.
///
/// This class provides functionality to:
/// - Fetch Quran print editions from Firebase Firestore
/// - Filter out hidden print editions
/// - Map Firestore documents to [QuranPrints] models
/// - Resolve language names from language codes
/// - Handle errors gracefully with logging
class QuranPrintsUsecase {
  /// Where the details of the last list are kept, so the copies on the phone
  /// can be shown and used without internet.
  static const String savedPrintsKey = "quranKaremSavedPrints";

  /// Whether the server can be asked at all.
  Future<bool> isOnline() => NetworkUseCase.checkInternetConnection();

  /// Retrieves a list of available Quran print editions from Firestore.
  ///
  /// This method fetches all Quran print documents from the Firebase collection,
  /// filters out any hidden editions, and returns them as [QuranPrints] objects.
  /// Each print edition contains information about different Quran layouts,
  /// page numbering systems, and language variants.
  ///
  /// Returns a [Future<List<QuranPrints>>] containing all visible Quran print editions.
  /// Returns an empty list if an error occurs during fetching.
  ///
  /// The method handles the following data:
  /// - Print edition metadata (name, description, language)
  /// - Preview images and attachment locations
  /// - Page number mappings for Juz and Surah navigation
  /// - Visibility status (hidden/visible)
  ///
  /// Throws no exceptions - errors are logged and an empty list is returned.
  Future<List<QuranPrints>> getQuranPrints() async {
    try {
      if (!await FirebaseManagerBase.isFirebaseInitialized()) {
        await FirebaseManagerBase.initialize();
      }
      final documents = await FirebaseFirestoreRepository.getAllDocuments(
        collectionName: FirebaseCollectionConstants.quranPrints,
      );

      final listOfPrints = mapDocumentsToQuranPrints(documents);

      final filteredList = listOfPrints
          .where((element) => !element.hidden!)
          .toList();

      return filteredList;
    } catch (e) {
      LoggerManagerBase.logErrorMessage(
        error: e,
        message: 'Error fetching documents',
      );
      return [];
    }
  }

  /// Maps Firestore documents to `QuranPrints` objects
  static List<QuranPrints> mapDocumentsToQuranPrints(
    List<FirebaseDocumentSnapshot> documents,
  ) {
    return documents.map((doc) => _printFromData(doc.data)).toList();
  }

  static QuranPrints _printFromData(Map<String, dynamic> data) {
    return QuranPrints(
      nameReferance: (data["name_referance"] as String?) ?? "",
      description: (data["description"] as String?) ?? "",
      language: (data["language"] as String?) ?? "",
      previewImage: (data["previewImage"] as String?) ?? "",
      attachmentLocation: (data["attachmentLocation"] as String?) ?? "",
      addedPagesAttachmentLocation:
          (data["addedPagesAttachmentLocation"] as String?) ?? "",
      fieldName: (data["fieldName"] as String?) ?? "",
      juz2ToPageNumbers:
          (data["juz2ToPageNumbers"] as Map<String, dynamic>?) ?? {},
      sorahToPageNumbers:
          (data["sorahToPageNumbers"] as Map<String, dynamic>?) ?? {},
      hidden: (data["hidden"] as bool?) ?? false,
    );
  }

  /// Keeps the list on the phone, under the same field names as the server's.
  Future<void> savePrints(List<QuranPrints> prints) {
    return locator<IslamPreferences>().setValue(
      key: savedPrintsKey,
      value: [
        for (final print in prints)
          {
            "name_referance": print.nameReferance,
            "description": print.description,
            "language": print.language,
            "previewImage": print.previewImage,
            "attachmentLocation": print.attachmentLocation,
            "addedPagesAttachmentLocation": print.addedPagesAttachmentLocation,
            "fieldName": print.fieldName,
            "juz2ToPageNumbers": print.juz2ToPageNumbers,
            "sorahToPageNumbers": print.sorahToPageNumbers,
            "hidden": print.hidden,
          },
      ],
    );
  }

  /// The list saved by [savePrints], empty when there is none.
  List<QuranPrints> savedPrints() {
    try {
      final List<dynamic> saved = locator<IslamPreferences>().getValue(
        key: savedPrintsKey,
        defaultValue: <dynamic>[],
      );
      return [
        for (final data in saved) _printFromData(data as Map<String, dynamic>),
      ];
    } catch (error) {
      LoggerManagerBase.logErrorMessage(
        error: error,
        message: 'The saved Quran copies could not be read',
      );
      return [];
    }
  }

  /// The file name of the chosen copy, empty when none is chosen.
  String chosenCopy() {
    return locator<IslamPreferences>().getValue(
      key: DatabaseFieldQuranCopyConstant.quranKaremPrintNameToUse,
      defaultValue: "",
    );
  }

  /// The page the reader was on, 1 when nothing has been read.
  int savedPage() {
    final String page = locator<IslamPreferences>().getValue(
      key: DatabaseFieldQuranCopyConstant.quranKaremLastPageNumber,
      defaultValue: "1",
    );
    return int.tryParse(page) ?? 1;
  }

  /// Makes [print] the copy the reader opens. The saved page and the bookmarks
  /// stay.
  Future<void> use(QuranPrints print) {
    return SetupUserSettingUseCase.setQuranCopyInDB(
      QuranCopy(
        fileName: print.fieldName!,
        lastPageNumber: savedPage().toString(),
        juz2ToPageNumbers: print.juz2ToPageNumbers ?? {},
        sorahToPageNumbers: print.sorahToPageNumbers ?? {},
      ),
    );
  }

  /// Gets a language name by its code, empty for a code the app doesn't know.
  String getLanguageNameByCode(String languageCode) {
    for (final language in LanguageConstant.languages) {
      if (language.languageCode == languageCode) return language.name;
    }
    return "";
  }
}
