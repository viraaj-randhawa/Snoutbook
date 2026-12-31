# 2026-12-31 (001) — The app in Hindi, Bengali, Marathi, Telugu and Kannada (sb53, sb54, sb48)

The job (30 and 31 Dec, Vortex): the whole app in five more languages, for version 1.1. Everything is on `next/l10n` and `next/1.1`,
not on `main`: version 1.0 is with Apple. The Android release build of 1.1 went through on 31 Dec.

- **Texts (#359 to #369).** 930 texts moved out of the code into `.arb` files. English stayed word for word the same.
- **Languages (#371, #374 to #377).** Every text and the breed guide, translated back into English by a model that
  saw only the translation, and corrected where the meaning had drifted.
  The safety, legal, privacy and deletion texts were checked a second time. No human who speaks them has read them; that was
  decided ([decision log](../decision-log.md)).
- **Letters (#372, #380, #386).** Two faces for each script, a drawn one for headings and a plain one.
- **The switch (#378, #382).** The app follows the phone, and Settings has a Language row. The phone's own questions and the names of the
  notification groups are translated too.
- **The word list and rules were updated (#370, #381, #385).**
- **Long texts (#383)** wrap where they were cut, in English too.

How it works and how to add a language: [Localisation](../../04-engineering/localisation.md).

Worth remembering:

- **The text engine picks a font's rules by the page's language.** The heading font has rules of its own for Marathi that don't join
  letters. All our pictures looked right, because the tests showed Marathi words on a page in English. An Android emulator set to
  Marathi showed it. Test a language on a page in that language, with the real fonts.
- **Pull requests don't run the release-only steps.** The Android release tested something before `flutter pub get`, which now also makes
  the app's texts. Reading the workflow didn't find it; the first real run did. The tests in release mode (`STORE_BUILD=true`) run only
  there as well.
- **Test fonts hide what is cut.** Widths have to be measured with the real faces.
- **Apple names stations in the phone's language,** also for an app that is English only. We look for the English word "station".
- **The walk's stop at "Your name" is not our code.** The first text field of a launch makes Flutter ask iOS's clipboard service, and the
  app stands still until it answers. With the service frozen for 30 s, the field stood still for 30.6 s in 4 of 4 launches, on a plain
  test sheet too. Load alone did not do it in 63 openings of our sheet, at loads up to 590. That the red runs waited for the same thing
  is likely, not proven. Of 13 walks, 7 of 7 passed on a calm Mac and 4 of 6 on a busy one; the walk now waits for a calm one (#384).

Left, with the reason:

- Notifications and emails are still in English. How they can follow a person's language is designed, not built.
- Known weaknesses are in [Known limitations](../known-limitations.md) and [Localisation](../../04-engineering/localisation.md).

Not checked: a real phone, VoiceOver and TalkBack.
