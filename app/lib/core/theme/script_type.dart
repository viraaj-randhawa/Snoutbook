import '../l10n/l10n.dart';

/// The letters of a script other than Latin: its two faces, and how they are
/// set (docs/04-engineering/localisation.md, "Letters").
///
/// Latin letters, digits and signs keep the app's own faces, so Snoutbook, an
/// email address and a dog called Biscuit look the same in every language.
/// The files are in assets/fonts, declared in pubspec.yaml under these names.
enum ScriptType {
  devanagari(head: 'Amita', text: 'IBM Plex Sans Devanagari', headScale: 0.92, leading: 1.18, headSpace: 0.14),
  bengali(head: 'Atma', text: 'Hind Siliguri', headScale: 1, leading: 1.18, headSpace: 0.06),
  telugu(head: 'Suranna', text: 'Hind Guntur', headScale: 1.12, leading: 1.2, headSpace: 0.06),
  kannada(head: 'Benne', text: 'Noto Sans Kannada', headScale: 1.1, leading: 1.18, headSpace: 0.08);

  const ScriptType({
    required this.head,
    required this.text,
    required this.headScale,
    required this.leading,
    required this.headSpace,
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
