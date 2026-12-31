/// A small client-side check for slurs and obvious abuse in comments (F-016).
///
/// This is a speed bump, not moderation. It stops the most obvious words
/// before they are posted; reports, blocks and the maintainer's review do the
/// real work. Someone determined to get around it will. What it must not do is
/// stop ordinary comments, so it matches whole words, not substrings, except
/// for a short list of strings that are never part of an innocent word.
///
/// Words that also mean something ordinary in a dog app are left out on
/// purpose: "kutta"/"kutti" (dog), "dick" (a name), "bc" (because),
/// "chink" ("a chink in the armour").
///
/// Covers English, Hindi, Bengali, Marathi, Telugu and Kannada, in their own
/// script and in Latin letters.
///
/// The service (`ai-service/app/admin/name_filter.py`) and the database
/// (`name_blocked`) hold the same lists and rules. A change is made in all
/// three; `tools/fixtures/word_filter_cases.json` is run against each.
library;

/// Shown when a comment is blocked. Plain, and does not repeat the word.
const kFilteredCommentMessage =
    'Your comment has words we don’t allow. Please change them and try again.';

/// Whole words. A comment is blocked if any word in it is one of these.
const _words = <String>[
  // English
  'cunt', 'cunts', 'bitch', 'bitches', 'whore', 'whores', 'slut', 'sluts',
  'fag', 'fags', 'faggot', 'faggots', 'retard', 'retards', 'retarded',
  'kike', 'kikes', 'spic', 'spics', 'tranny', 'trannies',
  'paki', 'pakis', 'asshole', 'assholes', 'bastard', 'bastards', 'dickhead',
  'twat', 'twats', 'wanker', 'wankers', 'kys', 'fuk', 'fuking', 'fck',
  'fcking', 'fking',
  // Hindi in Latin letters
  'gandu', 'gaandu', 'randi', 'randwa', 'lund', 'lauda', 'lavda', 'loda',
  'lodu', 'harami', 'haramzada', 'haramzade', 'haramkhor', 'chamar',
  // Not "katwa": a town in West Bengal (L13). "randi" stays: here the slur
  // is far the commoner reading than the name.
  'bhangi', 'katua', 'chinki', 'bsdk',
  // Hindi
  'गांडू', 'गान्डू', 'रंडी', 'लंड', 'लौड़ा', 'लोडू', 'हरामी',
  'चमार', 'भंगी', 'कटुआ',
  // Bengali, Marathi, Telugu and Kannada in Latin letters
  'banchod', 'banchot', 'bainchod', 'bainchot', 'bokachod', 'khankir',
  'haramjada', 'haramjadi', 'haramjade', 'haramzadi', 'aighalya', 'aaighalya',
  'ayghalya', 'aayghalya', 'aizavadya', 'ayzavadya', 'zavadya', 'zhavadya',
  'yedzava', 'yedzavya', 'lavdya', 'lavdyachya', 'bhadvya', 'bhadvyano',
  'bhadkhau', 'chutya', 'chutyano', 'sulemaga', 'sulemagane', 'bolimaga',
  'bolimagane', 'bolimagne', 'lanjakodaka', 'lanjakoduku', 'lanjodaka',
  'erripuku', 'erripooku', 'madarchot', 'madarchut',
  // Hindi and Marathi
  'गांडु', 'गांडुओं', 'गांड', 'गांडीत', 'रंडियां', 'रंडियों', 'रंडीबाज़',
  'लंडों', 'लौड़े', 'लौड़ों', 'हरामियों', 'कटुए', 'झवाड्या', 'झवाड्यांनो',
  'झवाडा', 'झवाझवी', 'झवा', 'झवतो', 'झवला', 'झवली', 'झवून', 'झवायला', 'लवडा',
  'लवडे', 'लवड्या', 'लवड्याच्या', 'भड़वा', 'भड़वे', 'भडव्या', 'भडव्यांनो',
  'भाडखाऊ', 'भाडखाव', 'रांडेच्या', 'रांडेचा', 'रांडेच्यांनो', 'छिनाल', 'छिनाळ',
  'चुत्या', 'चुत्यांनो',
  // Bengali
  'মাগী', 'মাগীর', 'মাগীরা', 'মাগীটা', 'মাগীদের', 'খানকি', 'খানকির', 'খানকী',
  'খানকীর', 'খানকিমাগী', 'ভোদা', 'ভোদার', 'ভোদায়', 'গুদ', 'গুদে', 'গুদের',
  'গান্ডু', 'গাণ্ডু', 'গাঁড়', 'গাঁড়ে', 'গাঁড়ের', 'লেওড়া', 'ল্যাওড়া',
  'ছিনাল', 'মালাউন', 'মালাউনের', 'হারামি', 'হারামির', 'হারামিরা', 'হারামী',
  'হারামীর', 'হারামখোর', 'বেজন্মা', 'চুদি', 'চুদির', 'চুদা', 'চুদে', 'চুদতে',
  'চুদবো', 'চোদা', 'চোদার', 'চোদন',
  // Telugu
  'లంజ', 'లంజా', 'లంజలు', 'పూకు', 'పూకులో', 'మొడ్డ', 'మొడ్డని', 'గుద్ద',
  'గుద్దలో', 'కొజ్జా', 'దెంగు', 'దెంగెయ్', 'దెంగేయ్', 'దెంగి', 'దెంగే',
  'దెంగిన', 'దెంగడం', 'దెంగాలి',
  // Kannada
  'ಸೂಳೆ', 'ತುಲ್ಲು', 'ತುಣ್ಣೆ', 'ಗಾಂಡು', 'ಚಿನಾಲಿ', 'ಛಿನಾಲಿ',
  // More spellings of the Hindi words
  'lawda', 'lawde', 'haraami', 'haraamkhor', 'haraamzada', 'haraamzade',
  'haraamzadi', 'haramiyo', 'haramiyon', 'haramkhoro', 'haramkhoron',
  'haramkhoor', 'chutiyo', 'chutye', 'chutyo', 'chutyapa', 'chutyape', 'randwe',
  'randiyo', 'randiyon', 'bhadwe', 'bhadwo', 'katue', 'bsdka', 'bsdke',
  'bsdwale', 'bosdk', 'bosdike', 'bosdiwala', 'bosdiwale', 'bosdiwalo',
  'betichod', 'madarjaat', 'madarchood', 'bhenchood', 'bhosrike', 'bhosrika',
  'bhosriwala', 'bhosriwale', 'bhosda', 'bhosde', 'bhosdk', 'madharchod',
  'maadharchod', 'madrchod', 'madherchod', 'maadherchod', 'maadarchod',
  'motherchod', 'behnchod', 'bahnchod',
];

/// Strings blocked anywhere inside a word. Only ones that never occur inside
/// an innocent word belong here.
const _fragments = <String>[
  'fuck', 'nigger', 'nigga', 'motherfuck',
  'madarchod', 'maderchod', 'behenchod', 'bhenchod', 'benchod',
  'behanchod', 'bahenchod', 'bahanchod',
  'bhosdi', 'bhosad', 'chutiya', 'chutiye', 'chutia',
  'मादरचोद', 'बहनचोद', 'भेनचोद', 'भोसड़', 'भोसडी',
  // Bengali, Marathi, Telugu and Kannada in Latin letters
  'bokachoda', 'chutmarani', 'chudmarani', 'bhikarchot',
  // Hindi and Marathi
  'हरामज़ाद', 'हरामखोर', 'भैनचोद', 'बहिनचोद', 'चूतिय', 'चूतिए', 'चुतिय',
  'चुतिए', 'आईघाल्य', 'आयघाल्य', 'आईझव', 'आयझव', 'येडझव', 'चुतमार', 'भिकारचोट',
  // Bengali
  'বোকাচোদ', 'চুদাচুদ', 'চোদাচুদ', 'চুদমার', 'চুতমার', 'বানচোদ', 'বানচোত',
  'বাঞ্চোদ', 'বাঞ্চোত', 'বাইনচোদ', 'বাইনচোত', 'মাদারচোদ', 'মাদারচোত',
  'হারামজাদ',
  // Telugu
  'లంజకొడ', 'లంజాకొడ', 'లంజోడ', 'లంజముండ', 'ఎర్రిపూక', 'దెంగుతా', 'దెంగించ',
  'మాదర్చోద',
  // Kannada
  'ಸೂಳೆಮಗ', 'ಸೂಳೇಮಗ', 'ಸೂಳೆಮುಂಡ', 'ಬೋಳಿಮಗ', 'ಮಾದರ್ಚೋದ',
  // More spellings of the Hindi words
  'मादर्चोद',
];

/// Phrases, matched on whole words.
const _phrases = <String>[
  'kill yourself', 'kill urself', 'hope you die',
  'madar chod', 'मादर चोद', 'बहन चोद',
  'lanja kodaka', 'lanja koduku', 'sule magane', 'boli magane', 'ಬೋಳಿ ಮಗ',
  'ಬೋಳಿ ಮಗನೆ', 'ಬೋಳಿ ಮಗನೇ',
  // Single words, matched as written: without the double letter they are
  // ordinary words or names.
  'gaand', 'gandoo', 'gaandoo', 'chootiya', 'chootiye',
];

/// Leetspeak and symbol stand-ins for letters.
const _leet = <String, String>{
  '0': 'o', '1': 'i', '3': 'e', '4': 'a', '5': 's', '7': 't',
  '@': 'a', r'$': 's', '!': 'i', '*': 'u',
};

/// Signs that don't change the word: zero-width joiners, visarga, avagraha.
final _silent = RegExp('[\u200C\u200D\u0903\u093D]');

/// Devanagari and Bengali letters with a nukta, typed as one letter or as
/// letter + nukta, are read as the bare letter.
const _nukta = <String, String>{
  '\u0958': '\u0915', '\u0959': '\u0916', '\u095A': '\u0917',
  '\u095B': '\u091C', '\u095C': '\u0921', '\u095D': '\u0922',
  '\u095E': '\u092B', '\u095F': '\u092F', '\u09DC': '\u09A1',
  '\u09DD': '\u09A2', '\u09DF': '\u09AF', '\u093C': '', '\u09BC': '',
};

/// Vowel signs typed in two parts (Bengali, Telugu, Kannada) and the one sign
/// they are. In this order: the last is made from the fourth.
const _vowels = <String, String>{
  '\u09C7\u09BE': '\u09CB', '\u09C7\u09D7': '\u09CC',
  '\u0C46\u0C56': '\u0C48', '\u0CC6\u0CC2': '\u0CCA',
  '\u0CBF\u0CD5': '\u0CC0', '\u0CC6\u0CD5': '\u0CC7',
  '\u0CCA\u0CD5': '\u0CCB',
};

/// One nasal sound, three spellings: half n or half retroflex n before "da",
/// and chandrabindu after a vowel sign, are read as anusvara.
final _halfNasal = RegExp('[\u0923\u0928]\u094D(?=\u0921)');
final _chandrabindu = RegExp('([\u093E-\u094C])\u0901');

/// A word is letters of one kind: Latin, or an Indian script (Devanagari to
/// Malayalam) without its digits and full stops.
final _word = RegExp(
    '[a-z]+|[\u0900-\u0963\u0971-\u09E5\u09F0-\u0A65\u0A70-\u0AE5'
    '\u0AF0-\u0B65\u0B70-\u0BE5\u0BF0-\u0C65\u0C70-\u0CE5\u0CF0-\u0D65'
    '\u0D70-\u0D7F]+');

final _wordSet = {for (final w in _words) ..._forms(w)};
// Fragments are not collapsed: "nigger" would become "niger", inside
// "Nigeria".
final _fragmentList = [for (final f in _fragments) _normalise(f)];
final _phraseList = [for (final p in _phrases) ' ${_normalise(p)} '];

/// True when [text] contains a blocked word, fragment or phrase.
bool commentIsBlocked(String text) {
  // Read twice: once with symbols as letters ("b1tch"), once with symbols as
  // spaces ("bitch!"), because either reading alone misses the other case.
  for (final words in [
    _tokenise(text, leet: true),
    _tokenise(text, leet: false),
  ]) {
    final joined = ' ${words.join(' ')} ';
    final calm = ' ${words.map(_squeeze).join(' ')} ';
    if (_phraseList.any((p) => joined.contains(p) || calm.contains(p))) {
      return true;
    }
    for (final w in words) {
      final squeezed = _squeeze(w);
      if (_wordSet.contains(w) || _wordSet.contains(squeezed)) return true;
      if (_fragmentList.any((f) => w.contains(f) || squeezed.contains(f))) {
        return true;
      }
    }
  }
  return false;
}

/// A list entry as written and with every doubled letter collapsed, so a
/// typed word with stretched letters ("faggggot" → "fagot") still matches.
Iterable<String> _forms(String s) {
  final n = _normalise(s);
  return {n, _collapse(n)};
}

String _normalise(String s) => _tokenise(s, leet: false).join(' ');

/// Splits [text] into lower-case words of letters ([_word]).
/// Runs of single letters are joined, so "f u c k" and "f.u.c.k" are read as
/// one word (one per kind of letter).
List<String> _tokenise(String text, {required bool leet}) {
  var s = text.toLowerCase().replaceAll(_silent, '');
  _vowels.forEach((parts, sign) => s = s.replaceAll(parts, sign));
  if (leet) s = s.split('').map((c) => _leet[c] ?? c).join();
  s = s
      .split('')
      .map((c) => _nukta[c] ?? c)
      .join()
      .replaceAll(_halfNasal, '\u0902')
      .replaceAllMapped(_chandrabindu, (m) => '${m[1]}\u0902');
  Iterable<String> wordsIn(String t) => _word.allMatches(t).map((m) => m[0]!);
  final out = <String>[];
  final run = StringBuffer();
  for (final w in wordsIn(s)) {
    if (w.length == 1) {
      run.write(w);
      continue;
    }
    if (run.isNotEmpty) {
      out.addAll(wordsIn(run.toString()));
      run.clear();
    }
    out.add(w);
  }
  if (run.isNotEmpty) out.addAll(wordsIn(run.toString()));
  return out;
}

/// Collapses runs of three or more of the same letter ("fuuuck" → "fuck",
/// "bitchhh" → "bitch"). Runs of two are kept: plenty of ordinary words have
/// them ("pakki" is not "paki").
String _squeeze(String w) => w.replaceAllMapped(
      RegExp(r'(.)\1{2,}'),
      (m) => m.group(1)!,
    );

/// Collapses every run of the same letter to one.
String _collapse(String w) {
  final b = StringBuffer();
  String? prev;
  for (final c in w.split('')) {
    if (c != prev) b.write(c);
    prev = c;
  }
  return b.toString();
}
