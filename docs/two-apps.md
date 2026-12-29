# Two apps: development and production

| | Islam Mob Dev | Islam Mob |
|---|---|---|
| For | The founder and invited testers only | Everybody |
| ID | `com.islammob.app.dev` | `com.islammob.app` |
| Comes from | the newest `dev`, at most twice a day: the office sets a tag `testers-<number>` | a push to `main`, which only the founder makes |
| iPhone | TestFlight | TestFlight, then the founder releases it |
| Android | Google Play, internal testing | Google Play, as a draft the founder releases |
| Icon | with an orange DEV band | the normal one |
| Ads | Google's test ads | our own |
| Firebase | same project, settings of its own app | as before |

Both can be on one phone. **They share the Firebase data**: what is changed there by hand reaches both apps.

## Run and build

```bash
fvm flutter run --flavor dev              # the development app, iPhone or Android
fvm flutter run --flavor prod             # the app in the stores, Android
fvm flutter run                           # the app in the stores, iPhone
make build-android FLAVOR=dev
```

On iPhone the app in the stores has no flavor: its scheme is still `Runner`. In the code, `appFlavor == 'dev'` tells the development app apart.

## Once, by the founder

**Apple**
1. developer.apple.com, Identifiers, +, App IDs: `com.islammob.app.dev`, with Push Notifications and Sign In with Apple.
2. App Store Connect, Apps, +: name "Islam Mob Dev", that ID. Then TestFlight, Internal Testing: a group with automatic distribution, and the testers (they must be users in App Store Connect; up to 100).
3. GitHub, repository, Settings, Secrets and variables, Actions, Variables: `DEV_IOS_READY` = `true`. The signing profile is made by itself at the next build.

**Google**
1. Play Console, Create app: "Islam Mob Dev", free.
2. GitHub, Actions, the newest run of a `testers-` tag: download `islam-mob-dev-android`. Upload the `.aab` in it to Testing, Internal testing. Google takes only the very first file by hand.
3. Add the testers' email addresses there, and open the invitation link on the phone.
4. Users and permissions: the service account that uploads "Islam Mob" also needs access to this app.
5. The same page on GitHub as above: `DEV_ANDROID_READY` = `true`.

Until a variable is `true`, that app is built and checked, but not sent. A push to `dev` alone only runs the tests.

## Rules

- Never point the `dev` branch at `com.islammob.app`. The pipeline checks the built Android file and stops when it is the wrong app.
- Never put real ad units in the development app.
