import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../l10n/gen/app_l10n.dart' show lookupAppL10n;
import 'l10n.dart';

/// The languages people can have. When one may join, and what else on the phone
/// has to list it: docs/04-engineering/localisation.md.
const _released = {'en', 'hi', 'bn', 'mr', 'te', 'kn'};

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

/// Where it keeps the phone's own language at that moment. Both phones have a
/// setting for this app's language too: when that changes later, it is the
/// newer choice, and the one in Settings is dropped.
const kLanguagePhoneKey = 'language_phone';

/// The phone's language for this app, or null when it has not said yet.
String? _phoneLanguage() =>
    WidgetsBinding.instance.platformDispatcher.locales.firstOrNull?.languageCode;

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
      final phone = _phoneLanguage();
      await (phone == null ? prefs.remove(kLanguagePhoneKey) : prefs.setString(kLanguagePhoneKey, phone));
      await (code == null ? prefs.remove(kLanguageKey) : prefs.setString(kLanguageKey, code));
    } on Object {
      return;
    }
  }
}

final languageChoiceProvider = NotifierProvider<LanguageChoice, String?>(LanguageChoice.new);

/// The stored choice, or null: none, the phone's language changed since, or a
/// store that can't be read.
Future<String?> readLanguageChoice() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final then = prefs.getString(kLanguagePhoneKey), now = _phoneLanguage();
    if (then != null && now != null && then != now) await prefs.remove(kLanguageKey);
    return prefs.getString(kLanguageKey);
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

/// Drops the choice when the phone's language changes while the app runs.
/// Alive as long as the root widget watches it.
final phoneLanguageListenerProvider = Provider<void>((ref) {
  var before = _phoneLanguage();
  final observer = _LocaleObserver(() {
    final now = _phoneLanguage();
    if (now == before) return;
    final known = before != null;
    before = now;
    if (known) unawaited(ref.read(languageChoiceProvider.notifier).pick(null));
  });
  WidgetsBinding.instance.addObserver(observer);
  ref.onDispose(() => WidgetsBinding.instance.removeObserver(observer));
});

class _LocaleObserver with WidgetsBindingObserver {
  _LocaleObserver(this.onChange);

  final VoidCallback onChange;

  @override
  void didChangeLocales(List<Locale>? locales) => onChange();
}
