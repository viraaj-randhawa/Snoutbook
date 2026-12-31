# Localisation

> **Purpose:** How the app's texts are kept, so it can speak more than English. Read it before you write a text people see.
> **Class:** Stable · **Status:** Active
> **Up:** [Index](../INDEX.md) · **Related:** [Coding Standards](coding-standards.md) · [Testing Strategy](testing-strategy.md) · [Dependencies](dependencies.md)

The app is in English, Hindi, Bengali, Marathi, Telugu and Kannada.

## Adding or changing a text

1. Put it in `app/lib/l10n/app_en.arb`: a key named after its feature (`usernameTaken`; `common…` for words many screens share), the text, and a **description** for a translator who can't see the screen: where it stands, what "it" is, what a word means when it could mean two things. A message without a description fails the build.
2. Use it as `l10n.usernameTaken`, or `l10n.usernameTooLong(max: 20)` with a hole. `l10n` (`app/lib/core/l10n/l10n.dart`) works everywhere, also in controllers and exceptions; no `BuildContext` needed.
3. `flutter pub get` writes the Dart classes to `app/lib/l10n/gen/`. They are not committed.

## Rules

- **Never build a sentence from pieces.** Word order differs per language: a whole message per case, with ICU `plural` or `select` where the words depend on a value.
- **Capitals are part of the text**, not `toUpperCase()`: Indic scripts have none.
- **Dates** go through `intl` (`app/lib/core/format/dates.dart`).
- **A text that is also data stays as it is.** Stored and sent values (`puppy`, `keeps-distance`, `german-shepherd`, `a neighbor`) are English forever; only what is shown is translated.
- **What people write is never translated**: names, notes, comments, places.
- The Privacy Policy and the Terms are in English only.

## Languages

The app follows the phone. Once a second language is released, Settings has a row to pick another (`app/lib/core/l10n/app_language.dart`). Both phones have a setting for one app's language too; the newer choice counts: when the phone's language changes after a pick, the app follows the phone again. The app doesn't notice when somebody picks, in the phone's setting, the language the phone already has: a pick made in Snoutbook then stays until it is changed there.

A language is `app/lib/l10n/app_<code>.arb` and `app/assets/breeds/breed_knowledge_<code>.json`. People get it when its code is in `_released`. Before that: every text and the breed guide are there, all of it was translated back into English by a reader who didn't see the original, the safety, legal, privacy and deletion texts were checked a second time, every screen was looked at, and the comment filter has its words. A build with `--dart-define=ALL_LANGUAGES=true` shows every language there is a file for.

Together with `_released`, and not before, because the phone shows these to everyone: the permission texts (`ios/Runner/<code>.lproj/InfoPlist.strings`, also in the Xcode project), the names of the Android notification channels (`res/values-<code>/strings.xml`), and the lists of languages both phones read (`CFBundleLocalizations` in `Info.plist`, `res/xml/locales_config.xml`). `released_test.dart` fails when one of them is missing, or when the comment filter has no words in the language's letters.

Digits are 0-9 in every language.

## Letters

Latin letters, digits and signs keep the app's faces in every language. The other scripts bring two of their own, in `app/assets/fonts/` (SIL OFL, files unchanged, licences in `app/assets/licenses/`):

| Script | Headings | Everything else |
|---|---|---|
| Devanagari (Hindi, Marathi) | Amita | IBM Plex Sans Devanagari |
| Bengali | Atma | Hind Siliguri |
| Telugu | Suranna | Hind Guntur |
| Kannada | Benne | Noto Sans Kannada |

`app/lib/core/theme/script_type.dart` holds their size, line height and word space, and `ScriptTheme` puts them into the theme. These scripts have no capitals, no mono face and no italic, and letter-spacing pulls their words apart. So take styles from the theme or `notebook_type.dart`, and write `letterSpacing: tracking(1.5)`, which is 0 for them.

A new script is one line in `ScriptType`, its fonts in `pubspec.yaml` and its licences. A font can have rules of its own for one language, and the text engine picks them by the page's language: Amita's rules for Marathi don't join letters, so its headings are set by the Hindi ones (`headLocale`). `script_joins_test.dart` checks with the real fonts that letters join in every language.

## The checks (`app/test/l10n/`)

`l10n_test.dart` runs with the other tests. It fails when a text people see is written in the Dart code, when a message is unused, or when a language misses a message or one of its holes. It can't see one lower-case word given to your own widget or function (`Pill('seen')`): it looks the same as a stored value. `not_for_people.txt` lists the texts in the code that nobody sees. `breed_guides_test.dart` fails when a language's breed guide misses a breed, a tip or a source.
