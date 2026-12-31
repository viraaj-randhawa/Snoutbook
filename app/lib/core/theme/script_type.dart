import 'dart:math' as math;

import 'package:flutter/painting.dart';

import '../l10n/l10n.dart';

/// The letters of a script other than Latin: its two faces, and how they are
/// set (docs/04-engineering/localisation.md, "Letters").
///
/// Latin letters, digits and signs keep the app's own faces, so Snoutbook, an
/// email address and a dog called Biscuit look the same in every language.
/// The files are in assets/fonts, declared in pubspec.yaml under these names.
enum ScriptType {
  devanagari(
    head: 'Amita',
    text: 'IBM Plex Sans Devanagari',
    headScale: 0.92,
    leading: 1.18,
    headSpace: 0.14,
    reach: 1.46,
    headLocale: Locale('hi'),
  ),
  bengali(head: 'Atma', text: 'Hind Siliguri', headScale: 1, leading: 1.18, headSpace: 0.06, reach: 1.3),
  telugu(head: 'Suranna', text: 'Hind Guntur', headScale: 1.12, leading: 1.2, headSpace: 0.06, reach: 1.42),
  kannada(head: 'Benne', text: 'Noto Sans Kannada', headScale: 1.1, leading: 1.18, headSpace: 0.08, reach: 1.45);

  const ScriptType({
    required this.head,
    required this.text,
    required this.headScale,
    required this.leading,
    required this.headSpace,
    required this.reach,
    this.headLocale,
  });

  /// The drawn face, for headings, and the plain one, for everything else.
  final String head, text;

  /// A heading's size next to the Latin one: the faces fill their size
  /// differently.
  final double headScale;

  /// Line height next to the Latin one, for the signs above and below.
  final double leading;

  /// Added between the words of a heading, in parts of its size. The space
  /// itself comes from the Latin serif, whose words need less.
  final double headSpace;

  /// The least line height of a heading: from the lowest sign below to the
  /// highest above, so those of two lines don't touch.
  final double reach;

  /// The language whose rules the drawn face is set by, where the app's own
  /// won't do: Amita has rules for Marathi that leave out how letters join, and
  /// the text engine follows the page's language.
  final Locale? headLocale;

  /// A heading's line height, where the Latin one has [latin].
  double headHeight(double latin) => math.max(latin * leading, reach);

  static const _languages = {
    'hi': devanagari,
    'mr': devanagari,
    'bn': bengali,
    'te': telugu,
    'kn': kannada,
  };

  /// Null for a language in Latin letters.
  static ScriptType? of(String language) => _languages[language];
}

/// The script the app is shown in, or null for Latin letters.
ScriptType? get scriptType => ScriptType.of(l10n.localeName);

/// [latin] as letter-spacing, and none in the other scripts, where it would
/// pull a word apart.
double tracking(double latin) => scriptType == null ? latin : 0;

/// Italic for Latin letters only: the other scripts have none, and a slanted
/// copy of the upright looks broken.
FontStyle get slanted => scriptType == null ? FontStyle.italic : FontStyle.normal;

/// How large the words of a button in a bar of 56 may get. A taller script
/// fills it sooner; English fits at the phone's largest text.
double get barScale => scriptType == null ? double.infinity : 2.5;

/// Sizes and line heights of a screen's own, written as they are for Latin
/// letters; the other scripts keep their proportions.
extension ScriptStyle on TextStyle {
  /// This heading at another size.
  TextStyle headAt(double size, {double? height}) {
    final script = scriptType;
    if (script == null) return copyWith(fontSize: size, height: height);
    final own = size * script.headScale;
    return copyWith(
      fontSize: own,
      height: height == null ? null : script.headHeight(height),
      wordSpacing: own * script.headSpace,
    );
  }

  /// This text with another line height.
  TextStyle lines(double height) => copyWith(height: height * (scriptType?.leading ?? 1));
}
