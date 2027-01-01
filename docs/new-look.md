# The new look: how a screen uses it

1. `import 'package:islam_app/shared_widgets/new_look/new_look.dart';` and make the screen a `LookPage(title:, body:, teal:, actions:, bottomBar:)`. `teal: true` is the teal header with a large title; without it the bar has the page's colour. A part without a page goes inside `LookScope`.
2. Colours come from `Theme.of(context).colorScheme` (`primary` for teal text and icons) and `LookShades.of(context)` (`teal` fill, `onTeal`, `tealSoft`), text from `textTheme`, spacing from `LookSpace`. Values live in `look_tokens.dart`. A screen whose drawing has its own value keeps it.
3. Text follows the phone up to 130%. Put dhikr and reading text, and nothing else, inside `LookScope.reading(child:)` for up to 200%. The interface uses the phone's own font. `LookType.scripture` (Uthman) is only for the dhikr of azkar after prayer and tasbeeh; Hisn al-Muslim and istikhara duas take `LookType.dua`; Hajj ayat and words to say take `LookType.ayah`. Never the names `'Uthman'` or `'Jameel'`: they are not in the app.
4. The app is light, whatever the phone says. Only dark Quran pages and the quiet tasbeeh pass `dark: true`.
5. Pieces: `LookButton` (full width; `expand: false` inside a `Row`), `LookCard`, `LookRowGroup` of `LookRow` / `LookSwitchRow`, `LookSectionTitle`, `LookAppBar`, `LookTabBar`.
6. States: `LookLoading`, `LookEmpty`, `LookNoInternet(onRetry:)`, `LookError(onRetry:)`.
7. Windows: `showLookDialog`, `showLookSheet`, `showLookProgress` (returns the way to close it; give `onCancel` for downloads), `showLookMessage` (may take an `icon`, and `actionLabel` with `onAction`).
8. Start and end, never left and right: `EdgeInsetsDirectional`, `AlignmentDirectional`. Scroll the body, so large text fits; inside today's four tabs, leave 80 at its end for the old tab bar.
9. See every piece: a debug build or the development app, Home, the last button "New look pieces (DEV)".
