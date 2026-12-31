import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pawid/core/l10n/app_language.dart';

// The phone shows some texts and lists of languages by itself. They must say
// the same as the app's own list (docs/04-engineering/localisation.md).

String _read(String path) => File(path).readAsStringSync();

Set<String> _all(RegExp pattern, String source) => {for (final m in pattern.allMatches(source)) m[1]!};

void main() {
  final container = ProviderContainer();
  final released = container.read(languagesProvider).keys.toSet();
  container.dispose();
  final others = released.difference({'en'});
  final plist = _read('ios/Runner/Info.plist');

  test('both phones list the released languages', () {
    final ios = RegExp(r'<key>CFBundleLocalizations</key>\s*<array>(.*?)</array>', dotAll: true).firstMatch(plist);
    expect(_all(RegExp('<string>(.*?)</string>'), ios![1]!), released);
    expect(_all(RegExp('android:name="(.*?)"'), _read('android/app/src/main/res/xml/locales_config.xml')), released);
    expect(_read('android/app/src/main/AndroidManifest.xml'), contains('android:localeConfig="@xml/locales_config"'));
  });

  test('every permission text is there in every released language', () {
    final dictionary = RegExp(r'<key>NSLocationTemporaryUsageDescriptionDictionary</key>\s*<dict>(.*?)</dict>', dotAll: true);
    final wanted = {
      ..._all(RegExp(r'<key>(\w+UsageDescription)</key>'), plist),
      // A reason for precise location is looked up under its own name.
      ..._all(RegExp('<key>(.*?)</key>'), dictionary.firstMatch(plist)![1]!),
    };
    expect(wanted, hasLength(4));
    final project = _read('ios/Runner.xcodeproj/project.pbxproj');
    for (final code in others) {
      final strings = _read('ios/Runner/$code.lproj/InfoPlist.strings');
      expect(_all(RegExp(r'^"(\w+)" = ".+";$', multiLine: true), strings), wanted, reason: code);
      expect(project, contains('path = $code.lproj/InfoPlist.strings;'), reason: 'not in the Xcode project');
    }
  });

  test('every Android text is there in every released language', () {
    final names = RegExp('<string name="(.*?)">.+</string>');
    final wanted = _all(names, _read('android/app/src/main/res/values/strings.xml'));
    expect(wanted, isNotEmpty);
    for (final code in others) {
      expect(_all(names, _read('android/app/src/main/res/values-$code/strings.xml')), wanted, reason: code);
    }
  });

  // Marathi and Hindi share their letters, so for these two it can't tell
  // whose words are missing.
  test('the comment filter has words in the letters of every released language', () {
    const letters = {
      'hi': r'\p{Script=Devanagari}',
      'mr': r'\p{Script=Devanagari}',
      'bn': r'\p{Script=Bengali}',
      'te': r'\p{Script=Telugu}',
      'kn': r'\p{Script=Kannada}',
    };
    // comment_filter_test.dart checks that the filter blocks each of these.
    final cases = jsonDecode(_read('../tools/fixtures/word_filter_cases.json')) as Map<String, dynamic>;
    final blocked = (cases['blocked'] as List).cast<String>();
    expect(letters.keys.toSet(), containsAll(others), reason: 'a new language needs its words, then its letters here');
    for (final code in others) {
      final own = RegExp(letters[code]!, unicode: true);
      expect(blocked.where(own.hasMatch).length, greaterThanOrEqualTo(5), reason: code);
    }
  });
}
