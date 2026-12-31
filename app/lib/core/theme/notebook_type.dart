import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'script_type.dart';
import 'snout_tokens.dart';

/// The field-notebook type scale (DESIGN-notebook.md, "Type"): one display serif,
/// one sans for running text, one mono for labels and data.
///
/// The faces are bundled under assets/google_fonts/ and resolved by google_fonts
/// with runtime fetching switched off, so the app never needs the network to
/// draw text. Serif never goes below 20 pt; mono is for labels and data, never
/// sentences. Round 8 (spec §6) moves to iOS sizes: body 17, callout 15, large
/// title 34, label 12.
///
/// [script]: the letters of a language that isn't written in Latin ones.
TextTheme notebookTextTheme(SnoutTokens t, [ScriptType? script]) {
  TextStyle serif(double size, {double height = 1.0, FontStyle? style}) =>
      _head(
        GoogleFonts.instrumentSerif(
          fontSize: size,
          height: height,
          color: t.ink,
          fontStyle: style,
        ),
        script,
      );

  TextStyle sans(double size, FontWeight weight, {double height = 1.45}) =>
      _text(
        GoogleFonts.ibmPlexSans(
          fontSize: size,
          fontWeight: weight,
          height: height,
          color: t.ink,
        ),
        script,
      );

  // The other scripts have no mono face and no capitals: their labels are the
  // sans, one point larger, without tracking.
  TextStyle mono(double size, FontWeight weight,
          {double? letterSpacing, double height = 1.3}) =>
      script != null
          ? sans(size + 1, weight, height: height)
          : GoogleFonts.ibmPlexMono(
              fontSize: size,
              fontWeight: weight,
              height: height,
              letterSpacing: letterSpacing,
              color: t.ink,
            );

  return TextTheme(
    // dog name hero: the profile and the scan reveal.
    displayLarge: serif(44, height: 46 / 44),
    // display: dog names in sheets and cards.
    displayMedium: serif(34, height: 38 / 34),
    displaySmall: serif(34, height: 38 / 34),
    // large title: the screen's title in its content (My dogs, You, New dog).
    headlineLarge: serif(34, height: 38 / 34),
    headlineMedium: serif(34, height: 38 / 34),
    headlineSmall: serif(28, height: 32 / 28),
    // headline: row names and emphasis.
    titleLarge: sans(17, FontWeight.w600, height: 22 / 17),
    titleMedium: sans(17, FontWeight.w600, height: 22 / 17),
    titleSmall: sans(17, FontWeight.w600, height: 22 / 17),
    // body: all running text and comments.
    bodyLarge: sans(17, FontWeight.w400, height: 24 / 17),
    bodyMedium: sans(17, FontWeight.w400, height: 24 / 17),
    // callout: secondary lines under a row name.
    bodySmall: sans(15, FontWeight.w400, height: 20 / 15),
    // button: buttons.
    labelLarge: sans(15, FontWeight.w600, height: 1.2),
    // label: ledger labels, section heads, entry line (the caller upper-cases
    // the text; the style only tracks it, +6 %).
    labelMedium: mono(12, FontWeight.w500, letterSpacing: 0.72, height: 16 / 12),
    labelSmall: mono(12, FontWeight.w500, letterSpacing: 0.72, height: 16 / 12),
  ).apply(bodyColor: t.ink, displayColor: t.ink);
}

/// A heading's style with the drawn letters of [script].
TextStyle _head(TextStyle latin, ScriptType? script) {
  if (script == null) return latin;
  final size = latin.fontSize! * script.headScale;
  return latin.copyWith(
    fontFamilyFallback: [script.head],
    locale: script.headLocale,
    fontSize: size,
    height: script.headHeight(latin.height ?? 1.3),
    // None of the drawn faces has an italic, and a slanted copy looks broken.
    fontStyle: FontStyle.normal,
    wordSpacing: size * script.headSpace,
    // Said, not left out: Theme.of fills a gap with Material's own spacing.
    letterSpacing: 0,
  );
}

/// Any other style with the plain letters of [script].
TextStyle _text(TextStyle latin, ScriptType? script) => script == null
    ? latin
    : latin.copyWith(
        fontFamilyFallback: [script.text],
        height: (latin.height ?? 1.3) * script.leading,
        letterSpacing: 0,
      );

/// The note style: Instrument Serif Italic 20, empty states only.
TextStyle notebookNote(SnoutTokens t) => _head(
      GoogleFonts.instrumentSerif(
        fontSize: 20,
        fontStyle: FontStyle.italic,
        color: t.inkMuted,
      ),
      scriptType,
    );

/// The inline navigation-bar title: Instrument Serif 20/24, centred in the bar
/// once the large title has scrolled away.
TextStyle notebookNavTitle(SnoutTokens t) => navTitleIn(t, scriptType);

/// [notebookNavTitle] for the theme, which is told its script.
TextStyle navTitleIn(SnoutTokens t, ScriptType? script) => _head(
      GoogleFonts.instrumentSerif(
        fontSize: 20,
        height: 24 / 20,
        color: t.ink,
      ),
      script,
    );

/// The large title of a pushed screen. Its bar has 44 pt for it and cuts off
/// the rest, so the taller scripts are set smaller there than in a page.
TextStyle largeTitleIn(TextStyle headline, ScriptType? script) {
  if (script == null) return headline;
  final size = math.min(headline.fontSize!, 32.0);
  return headline.copyWith(
    fontSize: size,
    height: math.min(headline.height!, 44 / size),
    wordSpacing: size * script.headSpace,
  );
}

/// The data style: IBM Plex Mono 12–14 for dog IDs, dates, counts, coordinates.
TextStyle notebookData(SnoutTokens t, {double size = 13}) {
  final script = scriptType;
  return script == null
      ? GoogleFonts.ibmPlexMono(
          fontSize: size,
          fontWeight: FontWeight.w400,
          color: t.ink,
        )
      : _text(
          GoogleFonts.ibmPlexSans(
            fontSize: size + 1,
            fontWeight: FontWeight.w400,
            color: t.ink,
          ),
          script,
        );
}
