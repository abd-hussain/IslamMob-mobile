# Version 2.1.0: what the contacts upload sends

Commit `fb507ffde38a48cf25ca327ca231b5fd9079bf4d` ("last build for 2.1.0", on `main`). Read, not run.

## What happens

- **When:** as soon as the invite screen lists a contact. No tick or Share tap needed.
- **What:** per contact with a number: name, first number, first email (may be empty), time. Numbers with `/` are skipped.
- **Where:** Firestore `user_contacts`, named by the number; a later upload overwrites it.
- **Before it:** only the phone's permission question. No upload notice.
- **Repeats:** none after a run finishes, even if writes failed or after Factory Reset.
- **Sender:** no sender field or ID; no 2.1.0 screen signs in. Close times could group one phone's records. The screen also logs `ContactsScreen` to Analytics.

## The website's contacts text

| Point | Result |
|---|---|
| Names, numbers, emails go to Google's Firebase, even unselected people | **Confirmed** (if they have a number) |
| Only after opening the screen and allowing access | **Confirmed** |
| Turning permission off stops new uploads | **Confirmed** (see exception) |
| It doesn't withdraw earlier uploads | **Confirmed**: no code deletes them |
| Not marked with the sending phone | **Confirmed** for the record itself |
| Write to us with the number | Findable by number; your reply **not verifiable** |
| English "invite friends screen" | **Confirmed** |
| Arabic «شاشة دعوة الأصدقاء» | **Wrong**: titled «اضافة الاصدقاء»; reached by «مشاركة التطبيق», «مشاركة جهات الاتصال» |
| "In version 2.1.0" | **Confirmed** (code there since 1.2.0, `26a5bb27`) |

**Exception** (usual Firestore behaviour, not tried): if the connection drops, a record already waiting may be sent later, even with permission off.

**Removals:** numbers keep each phone's format (spaces removed), so search every form. Another phone can upload them again.

**Not verifiable:** that the store build matches this commit, database access rules, server logs, how long records stay.

## The lines

```dart
// lib/shared_widgets/dialogs/share_app/share_app_widget.dart:69-71 (the only way to the screen)
                        await Navigator.of(
                          context,
                        ).pushNamed(RoutesConstants.contactsScreen);

// lib/presentation/contacts/contacts_screen.dart:48
    FirebaseAnalyticsRepository.logEvent(name: "ContactsScreen");

// lib/presentation/contacts/bloc/contacts_bloc.dart:43 (asked when the screen opens)
    final bool station = await FetchUserContactsUsecase.requestPermission();

// lib/presentation/contacts/contacts_screen.dart:132-133 (list not empty)
        } else {
          SinkUserContactsUsecase.startBackgroundContactSync();

// lib/domain/usecase/sink_user_contacts_usecase.dart:43-45
    if (alreadySinkDataBefore == false) {
      Future.microtask(() async {
        await _syncContactsToFirestore();

// same file:51-52
    final hasPermission = await FetchUserContactsUsecase.requestPermission();
    if (!hasPermission) return;

// same file:57-67
      for (final contact in contacts) {
        if (contact.mobileNumber.isNotEmpty &&
            !contact.mobileNumber.contains('/')) {
          final String docPath = contact.mobileNumber.replaceAll('.', '_');

          final Map<String, dynamic> contactData = {
            "fullName": contact.fullName,
            "mobileNumber": contact.mobileNumber,
            "email": contact.email,
            "syncedAt": DateTime.now(),
          };

// same file:70-76
            await FirebaseFirestoreRepository.setData(
              options: FireStoreOptions<dynamic>(
                collectionName: FirebaseCollectionConstants.user_contacts,
                docName: docPath,
                fromModel: contactData,
              ),
            );

// same file:82-85
      await locator<IslamPreferences>().setValue(
        key: DatabaseFieldConstant.sinkedUserContacts,
        value: true,
      );

// lib/domain/usecase/fetch_user_contacts_usecase.dart:97-109
      final String contactName = item.displayName != ""
          ? item.displayName
          : "${item.name.first} ${item.name.last}";
      final String phoneNumber = item.phones.isNotEmpty
          ? item.phones.first.number
          : "";
      final String email = item.emails.isNotEmpty ? item.emails[0].address : "";

      if (phoneNumber.isNotEmpty) {
        listOfContacts.add(
          UserContacts(
            fullName: contactName,
            mobileNumber: phoneNumber.replaceAll(" ", ""),

// utilities/firebase_manager/lib/src/firebase_firestore.dart:130
      await collection.doc(options.docName).set(options.fromModel!);

// utilities/firebase_manager/lib/constants/firebase_constants.dart:23
  static const user_contacts = 'user_contacts';

// lib/presentation/pray_calculation_setting/pray_calculation_setting_screen.dart:131-136 (Factory Reset)
                await locator<IslamPreferences>().saveMultiValue(
                  data: {
                    DatabaseFieldInBoardingStageConstant.finishInBoarding: null,
                    DatabaseFieldInBoardingStageConstant.inBoardingStage: 0,
                  },
                );
```

```xml
<!-- ios/Runner/Info.plist:70-71 -->
	<key>NSContactsUsageDescription</key>
	<string>We need to access your contact list to allow you invite your friends</string>

<!-- android/app/src/main/AndroidManifest.xml:15 -->
  <uses-permission android:name="android.permission.READ_CONTACTS"/>
```
