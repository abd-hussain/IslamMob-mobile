# Invite links

The user shares their own link. When a friend installs the app from it, the friend's new app tells our server the code, and the inviter gets credit. Our server's side is `IslamMob-backend/docs/api.md`, section 4.

| Step | Code |
|---|---|
| The user's own link | `referral_usecase.dart`, `my_invite_link.dart` |
| Which link brought a new install (AppsFlyer OneLink) | `install_link_usecase.dart` |
| Telling our server | `referral_usecase.dart` |

## What AppsFlyer gets

- Only a **new install** starts AppsFlyer, in its first 7 days, until it has answered once. Someone who updates from 2.1.0 never starts it. Later starts of the app don't start it.
- The advertising ID is off, the phone network's name is not collected, and nothing is passed on to AppsFlyer's partners.
- It still sees what an install report holds, such as the IP address, the phone model and system, its own install number, and the friend's code in the link. The privacy page and both store privacy forms must say so.
- No contacts, name, location or worship data are given to it.

## What a build needs

Without these, the feature is off and nothing is sent.

| In GitHub | Kind | What it is |
|---|---|---|
| `APPSFLYER_KEY` | secret | The AppsFlyer account's "dev key" (their name for it; it is the same for both our apps) |
| `PROD_SERVER_URL` | variable | Our server for the app in the stores, `https` |
| `DEV_SERVER_URL` | variable | The development server, `https` |
| `DEV_IOS_APP_ID` | variable | The App Store number of "Islam Mob Dev" |

On a Mac, add `--dart-define=APPSFLYER_KEY=…` and `--dart-define=ISLAMMOB_SERVER_URL=…`. Never write the key in the repository.

## What the link must look like

The server's `ISLAMMOB_INVITE_URL` is the address of the OneLink template. The server adds `?c=` and the code. The app reads the code from `deep_link_value` or from `c` (AppsFlyer calls it the campaign).

**Not verified with a real account:** that `?c=` on a OneLink comes back to the app, and that the link opens the right store. Try it once with the real template before a release.

## Try it with a real account

1. Add the app in AppsFlyer (iPhone and Android), make a OneLink template, and set the server's address and the build values above.
2. Register the test phone in AppsFlyer, and delete the app from it.
3. Open a friend's link on that phone, install the app, and open it.
4. The admin panel's invitations (`GET /v1/admin/referrals`) show one more install for the friend.

On iPhone, without the advertising ID, AppsFlyer can only guess which install came from which tap, so some invites will not be counted.
