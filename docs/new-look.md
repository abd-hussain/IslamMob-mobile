# The new look: how a screen uses it

1. `import 'package:islam_app/shared_widgets/new_look/new_look.dart';` and make the screen a `LookPage(title:, body:, actions:, bottomBar:)`. A part without it goes inside `LookScope`.
2. Read colours and text from `Theme.of(context)`, spacing from `LookSpace`. No colour or size is written in a screen; values live in `look_tokens.dart`.
3. Text follows the phone up to 130%. Put dhikr and reading text, and nothing else, inside `LookScope.reading(child:)` for up to 200%. Arabic religious text takes `LookType.scripture`, never the name `'Uthman'`, which is not in the app.
4. The app is light, whatever the phone says. Only dark Quran pages and the quiet tasbeeh pass `dark: true`.
5. Pieces: `LookButton`, `LookCard`, `LookRowGroup` of `LookRow` / `LookSwitchRow`, `LookSectionTitle`, `LookAppBar`, `LookTabBar`.
6. States: `LookLoading`, `LookEmpty`, `LookNoInternet(onRetry:)`, `LookError(onRetry:)`.
7. Windows: `showLookDialog`, `showLookSheet`, `showLookProgress` (returns the way to close it; give `onCancel` for downloads), `showLookMessage`.
8. Start and end, never left and right: `EdgeInsetsDirectional`, `AlignmentDirectional`. Scroll the body, so large text fits; inside today's four tabs, leave 80 at its end for the old tab bar.
9. See every piece: development app, Home, the last button "New look pieces (DEV)".
10. Colours are the website's "Quiet Teal". Dark colours and sizes are not yet compared with the confirmed drawings.
