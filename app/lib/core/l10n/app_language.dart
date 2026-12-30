import 'dart:ui' show Locale;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../l10n/gen/app_l10n.dart' show lookupAppL10n;
import 'l10n.dart';

/// The languages people can have. When one may join, and what else on the phone
/// has to list it: docs/04-engineering/localisation.md.
const _released = {'en', 'hi'};

/// A test build shows every language that has an .arb file.
const _all = bool.fromEnvironment('ALL_LANGUAGES');

/// The languages this build offers: code → its own name for itself.
final languagesProvider = Provider<Map<String, String>>((ref) => {
      for (final locale in AppL10n.supportedLocales)
        if (_all || _released.contains(locale.languageCode))
          locale.languageCode: _ownName(lookupAppL10n(locale)),
    });

/// In [l10n]'s own language, which is not always the app's.
String _ownName(AppL10n l10n) => l10n.languageName;

/// Where the phone remembers the language picked in Settings.
const kLanguageKey = 'language';

/// The language picked in Settings, or null to follow the phone. main() reads
/// it before the first frame, so the app never opens in another one.
class LanguageChoice extends Notifier<String?> {
  LanguageChoice([this._initial]);

  final String? _initial;

  @override
  String? build() => _initial;

  /// A failed write still changes it for this run.
  Future<void> pick(String? code) async {
    state = code;
    try {
      final prefs = await SharedPreferences.getInstance();
      await (code == null ? prefs.remove(kLanguageKey) : prefs.setString(kLanguageKey, code));
    } on Object {
      return;
    }
  }
}

final languageChoiceProvider = NotifierProvider<LanguageChoice, String?>(LanguageChoice.new);

/// The stored choice, or null: none, or a store that can't be read.
Future<String?> readLanguageChoice() async {
  try {
    return (await SharedPreferences.getInstance()).getString(kLanguageKey);
  } on Object {
    return null;
  }
}

/// What the app asks Flutter for: the choice, unless this build does not offer
/// it (any more). Null follows the phone, and falls back to English.
final appLocaleProvider = Provider<Locale?>((ref) {
  final code = ref.watch(languageChoiceProvider);
  return ref.watch(languagesProvider).containsKey(code) ? Locale(code!) : null;
});
