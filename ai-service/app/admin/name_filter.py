"""The app's comment word filter (app/lib/features/comments/application/
comment_filter.dart), for text the service itself sends to people: a dog's name
in a push notification.

The app checks comments before posting, but a dog's name reaches strangers'
lock screens through "New dog nearby" with no check at all, and anything that
signs in can write a dog document straight through the Firestore API. So the
service checks the name it is about to send. The word lists are the Dart file's
own; ``tests/test_name_filter.py`` fails when the two drift apart, and runs the cases
all three copies share (``tools/fixtures/word_filter_cases.json``).

Standalone (no ``app`` imports), like ``push.py``, so the tests in
``deploy/modal`` can load it from this folder.
"""

from __future__ import annotations

import re

# fmt: off
_WORDS = (
    "cunt", "cunts", "bitch", "bitches", "whore", "whores", "slut", "sluts",
    "fag", "fags", "faggot", "faggots", "retard", "retards", "retarded",
    "kike", "kikes", "spic", "spics", "tranny", "trannies",
    "paki", "pakis", "asshole", "assholes", "bastard", "bastards", "dickhead",
    "twat", "twats", "wanker", "wankers", "kys", "fuk", "fuking", "fck",
    "fcking", "fking",
    "gandu", "gaandu", "randi", "randwa", "lund", "lauda", "lavda", "loda",
    "lodu", "harami", "haramzada", "haramzade", "haramkhor", "chamar",
    "bhangi", "katua", "chinki", "bsdk",
    "गांडू", "गान्डू", "रंडी", "लंड", "लौड़ा", "लोडू", "हरामी",
    "चमार", "भंगी", "कटुआ",
    "banchod", "banchot", "bainchod", "bainchot", "bokachod", "khankir", "haramjada", "haramjadi",
    "haramjade", "haramzadi", "aighalya", "aaighalya", "ayghalya", "aayghalya", "aizavadya",
    "ayzavadya", "zavadya", "zhavadya", "yedzava", "yedzavya", "lavdya", "lavdyachya", "bhadvya",
    "bhadvyano", "bhadkhau", "chutya", "chutyano", "sulemaga", "sulemagane", "bolimaga",
    "bolimagane", "bolimagne", "lanjakodaka", "lanjakoduku", "lanjodaka", "erripuku", "erripooku",
    "madarchot", "madarchut",
    "गांडु", "गांडुओं", "गांड", "गांडीत", "रंडियां", "रंडियों", "रंडीबाज़", "लंडों", "लौड़े",
    "लौड़ों", "हरामियों", "कटुए", "झवाड्या", "झवाड्यांनो", "झवाडा", "झवाझवी", "झवा", "झवतो",
    "झवला", "झवली", "झवून", "झवायला", "लवडा", "लवडे", "लवड्या", "लवड्याच्या", "भड़वा", "भड़वे",
    "भडव्या", "भडव्यांनो", "भाडखाऊ", "भाडखाव", "रांडेच्या", "रांडेचा", "रांडेच्यांनो", "छिनाल",
    "छिनाळ", "चुत्या", "चुत्यांनो",
    "মাগী", "মাগীর", "মাগীরা", "মাগীটা", "মাগীদের", "খানকি", "খানকির", "খানকী", "খানকীর",
    "খানকিমাগী", "ভোদা", "ভোদার", "ভোদায়", "গুদ", "গুদে", "গুদের", "গান্ডু", "গাণ্ডু", "গাঁড়",
    "গাঁড়ে", "গাঁড়ের", "লেওড়া", "ল্যাওড়া", "ছিনাল", "মালাউন", "মালাউনের", "হারামি", "হারামির",
    "হারামিরা", "হারামী", "হারামীর", "হারামখোর", "বেজন্মা", "চুদি", "চুদির", "চুদা", "চুদে",
    "চুদতে", "চুদবো", "চোদা", "চোদার", "চোদন",
    "లంజ", "లంజా", "లంజలు", "పూకు", "పూకులో", "మొడ్డ", "మొడ్డని", "గుద్ద", "గుద్దలో", "కొజ్జా",
    "దెంగు", "దెంగెయ్", "దెంగేయ్", "దెంగి", "దెంగే", "దెంగిన", "దెంగడం", "దెంగాలి",
    "ಸೂಳೆ", "ತುಲ್ಲು", "ತುಣ್ಣೆ", "ಗಾಂಡು", "ಚಿನಾಲಿ", "ಛಿನಾಲಿ",
    "lawda", "lawde", "haraami", "haraamkhor", "haraamzada", "haraamzade", "haraamzadi",
    "haramiyo", "haramiyon", "haramkhoro", "haramkhoron", "haramkhoor", "chutiyo", "chutye",
    "chutyo", "chutyapa", "chutyape", "randwe", "randiyo", "randiyon", "bhadwe", "bhadwo",
    "katue", "bsdka", "bsdke", "bsdwale", "bosdk", "bosdike", "bosdiwala", "bosdiwale",
    "bosdiwalo", "betichod", "madarjaat", "madarchood", "bhenchood", "bhosrike", "bhosrika",
    "bhosriwala", "bhosriwale", "bhosda", "bhosde", "bhosdk", "madharchod", "maadharchod",
    "madrchod", "madherchod", "maadherchod", "maadarchod", "motherchod", "behnchod", "bahnchod",
)

_FRAGMENTS = (
    "fuck", "nigger", "nigga", "motherfuck",
    "madarchod", "maderchod", "behenchod", "bhenchod", "benchod",
    "behanchod", "bahenchod", "bahanchod",
    "bhosdi", "bhosad", "chutiya", "chutiye", "chutia",
    "मादरचोद", "बहनचोद", "भेनचोद", "भोसड़", "भोसडी",
    "bokachoda", "chutmarani", "chudmarani", "bhikarchot",
    "हरामज़ाद", "हरामखोर", "भैनचोद", "बहिनचोद", "चूतिय", "चूतिए", "चुतिय", "चुतिए", "आईघाल्य",
    "आयघाल्य", "आईझव", "आयझव", "येडझव", "चुतमार", "भिकारचोट",
    "বোকাচোদ", "চুদাচুদ", "চোদাচুদ", "চুদমার", "চুতমার", "বানচোদ", "বানচোত", "বাঞ্চোদ", "বাঞ্চোত",
    "বাইনচোদ", "বাইনচোত", "মাদারচোদ", "মাদারচোত", "হারামজাদ",
    "లంజకొడ", "లంజాకొడ", "లంజోడ", "లంజముండ", "ఎర్రిపూక", "దెంగుతా", "దెంగించ", "మాదర్చోద",
    "ಸೂಳೆಮಗ", "ಸೂಳೇಮಗ", "ಸೂಳೆಮುಂಡ", "ಬೋಳಿಮಗ", "ಮಾದರ್ಚೋದ",
    "मादर्चोद",
)

_PHRASES = (
    "kill yourself", "kill urself", "hope you die",
    "madar chod", "मादर चोद", "बहन चोद",
    "lanja kodaka", "lanja koduku", "sule magane", "boli magane", "ಬೋಳಿ ಮಗ", "ಬೋಳಿ ಮಗನೆ",
    "ಬೋಳಿ ಮಗನೇ",
    # Single words, matched as written: without the double letter they are ordinary.
    "gaand", "gandoo", "gaandoo", "chootiya", "chootiye",
)
# fmt: on

_LEET = {
    "0": "o",
    "1": "i",
    "3": "e",
    "4": "a",
    "5": "s",
    "7": "t",
    "@": "a",
    "$": "s",
    "!": "i",
    "*": "u",
}

# Signs that don't change the word: zero-width joiners, visarga, avagraha.
_SILENT = re.compile("[\u200c\u200d\u0903\u093d]")
# Devanagari and Bengali letters with a nukta, typed as one letter or as letter + nukta,
# are read as the bare letter.
_NUKTA = str.maketrans(
    "\u0958\u0959\u095a\u095b\u095c\u095d\u095e\u095f\u09dc\u09dd\u09df",
    "\u0915\u0916\u0917\u091c\u0921\u0922\u092b\u092f\u09a1\u09a2\u09af",
    "\u093c\u09bc",
)
# Vowel signs typed in two parts (Bengali, Telugu, Kannada) and the one sign they are. In
# this order: the last is made from the fourth.
_VOWELS = {
    "\u09c7\u09be": "\u09cb",
    "\u09c7\u09d7": "\u09cc",
    "\u0c46\u0c56": "\u0c48",
    "\u0cc6\u0cc2": "\u0cca",
    "\u0cbf\u0cd5": "\u0cc0",
    "\u0cc6\u0cd5": "\u0cc7",
    "\u0cca\u0cd5": "\u0ccb",
}
# One nasal sound, three spellings: half n or half retroflex n before "da", and
# chandrabindu after a vowel sign, are read as anusvara.
_HALF_NASAL = re.compile("[\u0923\u0928]\u094d(?=\u0921)")
_CHANDRABINDU = re.compile("([\u093e-\u094c])\u0901")
# A word is letters of one kind: Latin, or an Indian script (Devanagari to Malayalam)
# without its digits and full stops.
_WORD = re.compile(
    "[a-z]+|[\u0900-\u0963\u0971-\u09e5\u09f0-\u0a65\u0a70-\u0ae5\u0af0-\u0b65\u0b70-\u0be5"
    "\u0bf0-\u0c65\u0c70-\u0ce5\u0cf0-\u0d65\u0d70-\u0d7f]+"
)
_RUN = re.compile(r"(.)\1{2,}")


def _tokenise(text: str, *, leet: bool) -> list[str]:
    s = _SILENT.sub("", text.lower())
    for parts, sign in _VOWELS.items():
        s = s.replace(parts, sign)
    if leet:
        s = "".join(_LEET.get(c, c) for c in s)
    s = _HALF_NASAL.sub("\u0902", s.translate(_NUKTA))
    s = _CHANDRABINDU.sub("\\1\u0902", s)
    out: list[str] = []
    run = ""
    for w in _WORD.findall(s):
        # "f u c k": single letters in a row join into one word per kind of letter.
        if len(w) == 1:
            run += w
            continue
        if run:
            out.extend(_WORD.findall(run))
            run = ""
        out.append(w)
    if run:
        out.extend(_WORD.findall(run))
    return out


def _normalise(s: str) -> str:
    return " ".join(_tokenise(s, leet=False))


def _collapse(w: str) -> str:
    return re.sub(r"(.)\1+", r"\1", w)


def _squeeze(w: str) -> str:
    return _RUN.sub(r"\1", w)


_WORD_SET = frozenset(f for w in _WORDS for f in (_normalise(w), _collapse(_normalise(w))))
_FRAGMENT_LIST = tuple(_normalise(f) for f in _FRAGMENTS)
_PHRASE_LIST = tuple(f" {_normalise(p)} " for p in _PHRASES)


def is_blocked(text: str) -> bool:
    """True when [text] holds a word the app would refuse in a comment."""
    for words in (_tokenise(text, leet=True), _tokenise(text, leet=False)):
        joined = f" {' '.join(words)} "
        calm = f" {' '.join(map(_squeeze, words))} "
        if any(p in joined or p in calm for p in _PHRASE_LIST):
            return True
        for w in words:
            squeezed = _squeeze(w)
            if w in _WORD_SET or squeezed in _WORD_SET:
                return True
            if any(f in w or f in squeezed for f in _FRAGMENT_LIST):
                return True
    return False
