# Android 16 (API 36)

Google Play takes only apps that target API 36 or higher. `targetSdk` is 36
since commit `fe8eff1d` (29 December 2026). `main`, the 2.1.0 code, has 35.

## What the higher target changes for this app

| Change | Effect here |
|---|---|
| Content is drawn behind the system bars, with no way out | None expected: the app already does this |
| Back gesture with preview is on by default | None expected: the app already turns it on |
| Tablets and unfolded phones ignore the portrait lock | Would show sideways screens nobody designed. The manifest opts out |

The opt-out works only up to target 36. Before targeting Android 17, the screens
must work sideways and on wide screens.

## Check on Android 16. Not done yet

Use the testers' app, on a phone and on a tablet (or emulators with API 36).

- [ ] The app installs and starts.
- [ ] Home, Prayer times, Quran and Settings, in Arabic and in English: nothing
      hidden under the clock or the bottom buttons, on gesture and on
      three-button navigation.
- [ ] Back, by gesture and by button, on a screen opened from Home and from
      Settings, on an open window, and on each tab.
- [ ] Tablet: turn it sideways on Home and on Quran. The app stays upright.
- [ ] Wait for a planned adhan with the app closed, and again after restarting
      the phone.
