# Version 2.1.0: facts the website may use

Read from the code of commit `fb507ffd` ("last build for 2.1.0"). Not tried on a
real phone or with the store build.

## 1. Tasbeeh sound and vibration: yes

> The tasbeeh screen has buttons to turn the counting sound and vibration on or off.

- Where: the speaker and vibration buttons on the tasbeeh counter, above the
  large counting button. Yellow means on.
- They work in the code. The choice is not saved: both are on again each time
  the screen is opened.
- Proof: `lib/shared_widgets/electric_counter/widgets/electric_main_view.dart`,
  `lib/presentation/tasbeeh/bloc/tasbeeh_bloc.dart`, `tasbeeh_state.dart`.

## 2. Crash reports: included; sending is not certain

> The app includes Google's Firebase Crashlytics, which may send crash reports,
> and the app has no setting to turn it off.

- iPhone: by the code and Crashlytics' default, native crashes are reported in
  release builds once Firebase has started (at launch, only when online).
- Android: not certain. The Crashlytics Gradle plugin is missing.
- The app's code never calls Crashlytics: it adds no user ID, messages or keys,
  and handled Dart errors are not sent. The code does not show what Google's
  library sends by itself.
- Proof: `utilities/firebase_manager/pubspec.yaml`,
  `utilities/firebase_manager/lib/src/firebase_crashlytics.dart` (never called),
  `lib/my_app/my_app_bloc.dart`, `android/app/build.gradle`.

## 3. Azkar after prayer: a list

> Azkar after prayer appear as a list. Tap each one to count it.

- Each dhikr shows a counter such as 0/33 and turns grey when complete.
- At the end a card covers the list, with a finish message, «ٱللَّهُمَّ تَقَبَّلْ»
  and a restart button. The supplication is removed on the development version
  only, so the website should not describe this card.
- In 2.1.0 the card can also flash before the list loads.
- Proof: `lib/presentation/azkar_after_salah/azkar_after_salah_screen.dart`,
  `widget/zeker_view.dart`, `widget/finish_view.dart`.
