import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pawid/data/breeds/breed_knowledge.dart';

/// What two guides must share: the breeds, how many tips each has, and the
/// links. The words differ, and so may the other names of a breed.
Object? _shape(Object? value, [String key = '']) => switch (value) {
      Map<String, dynamic>() => {
          for (final e in value.entries)
            if (e.key != 'aliases') e.key: _shape(e.value, e.key),
        },
      List<dynamic>() => [for (final v in value) _shape(v, key)],
      String() when const {'url', 'version'}.contains(key) => value,
      String() => value.trim().isEmpty ? 'empty' : 'text',
      _ => value,
    };

Object? _guide(String language) =>
    jsonDecode(File(breedGuideAsset(language)).readAsStringSync());

void main() {
  final languages = [
    for (final f in Directory('lib/l10n').listSync())
      ?RegExp(r'app_(\w+)\.arb$').firstMatch(f.path)?[1],
  ];

  // A tip that is missing in one language could be the one about a bite.
  for (final language in languages) {
    test('the breed guide in $language has every breed, tip and source', () {
      expect(_shape(_guide(language)), _shape(_guide('en')));
    });
  }

  test('the check sees a missing tip and a changed link', () {
    const whole = {'a': ['x', 'y'], 'url': 'https://a'};
    expect(_shape({'a': ['क', 'ख'], 'url': 'https://a'}), _shape(whole));
    expect(_shape({'a': ['क'], 'url': 'https://a'}), isNot(_shape(whole)));
    expect(_shape({'a': ['क', 'ख'], 'url': 'https://b'}), isNot(_shape(whole)));
    expect(_shape({'a': ['क', ' '], 'url': 'https://a'}), isNot(_shape(whole)));
  });
}
