# Version 2.1.0: facts the website may use

Read from the code of the released version (commit `fb507ffd`, "last build for
2.1.0"). Not tried with the store app on a real phone.

**You don't have to do anything for the website to use the three sentences
below.** The steps are there if you want to check them yourself.

## 1. Tasbeeh sound and vibration: yes

> The tasbeeh screen has buttons to turn the counting sound and vibration on or off.

**What it means:** both are on when the screen opens. Your choice is forgotten
when you leave.

**What you can do:** in the store app, open «تسبيح» (tasbeeh) on Home. Above the
big round button are a speaker and a vibration button: yellow means on. Tap one
so it turns dark, then count. Your phone's own sound and vibration settings can
also silence it.

Proof: `lib/shared_widgets/electric_counter/widgets/electric_main_view.dart`,
`lib/presentation/tasbeeh/bloc/tasbeeh_bloc.dart`, `tasbeeh_state.dart`.

## 2. Crash reports: included, but sending is not certain

> The app includes Google's Firebase Crashlytics, which may send crash reports,
> and the app has no setting to turn it off.

**What it means:** when the app closes by itself, Google's tool may send a
report about it. The app adds no name, user ID or messages of its own. The code
does not show everything Google's tool collects.

- iPhone: the code is set up to send them in the released app. It does not
  upload the files that make a report readable.
- Android: not certain. A required build part (the Crashlytics Gradle plugin) is
  missing.

**What you can do:** sign in at console.firebase.google.com, open the IslamMob
project, then Crashlytics. Choose the store app (not Islam Mob Dev), first
iPhone, then Android, and version 2.1.0.

- Crashes listed, or a warning about missing "dSYM" files: reports are arriving.
- Nothing listed: still not certain. There may have been no crash.

Version 2.1.0 can't be changed. Turning reports off needs a new update.

Proof: `utilities/firebase_manager/pubspec.yaml`,
`utilities/firebase_manager/lib/src/firebase_crashlytics.dart` (never called),
`lib/my_app/my_app_bloc.dart`, `android/app/build.gradle`,
`ios/Runner.xcodeproj/project.pbxproj`.

## 3. Azkar after prayer: a list with counters

> Azkar after prayer appear as a list. Tap each one to count it.

**What it means:** all are on one scrolling page. Each shows a count such as
0/33 and turns grey when done. At the end a card covers the list, with «لقد
انتهيت من الأذكار», «ٱللَّهُمَّ تَقَبَّلْ» and a restart button.

**What you can do:** in the store app, open «الأذكار بعد الصلاة» on Home and tap
a dhikr until it turns grey.

The website should not describe the end card: the development version no longer
shows «ٱللَّهُمَّ تَقَبَّلْ».

Proof: `lib/presentation/azkar_after_salah/azkar_after_salah_screen.dart`,
`widget/zeker_view.dart`, `widget/finish_view.dart`.
