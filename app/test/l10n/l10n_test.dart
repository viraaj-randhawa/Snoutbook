import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'visible_texts.dart';

// Keeps every text people see in lib/l10n/*.arb, where it can be translated
// (docs/04-engineering/localisation.md).

/// Lines of a list in this folder; `#` starts a comment.
List<String> _list(String name) => [
      for (final line in File('test/l10n/$name').readAsLinesSync())
        if (line.trim().isNotEmpty && !line.startsWith('#')) line,
    ];

Map<String, dynamic> _arb(File f) => jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;

Set<String> _keys(Map<String, dynamic> arb) => {...arb.keys.where((k) => !k.startsWith('@'))};

void main() {
  final sources = <String, String>{};
  for (final f in Directory('lib').listSync(recursive: true).whereType<File>()) {
    final path = f.path.replaceAll(r'\', '/'); // Windows
    if (path.endsWith('.dart') && !path.startsWith('lib/l10n/')) {
      sources[path] = f.readAsStringSync();
    }
  }
  final english = _arb(File('lib/l10n/app_en.arb'));

  test('every text people see comes from the .arb files', () {
    final notForPeople = _list('not_for_people.txt').toSet();
    final found = <String>[];
    final used = <String>{};
    sources.forEach((path, source) {
      for (final text in visibleTexts(source)) {
        final line = '$path | ${text.replaceAll('\n', r'\n')}';
        if (notForPeople.contains(line)) {
          used.add(line);
        } else if (notForPeople.contains('$path | *')) {
          used.add('$path | *');
        } else {
          found.add(line);
        }
      }
    });
    String list(String what, Iterable<String> lines) =>
        lines.isEmpty ? '' : '$what\n${lines.join('\n')}\n\n';
    final wrong = list(
            'Put these in lib/l10n/app_en.arb and use l10n.<key>. A text that people never '
            'see goes in test/l10n/not_for_people.txt.',
            found) +
        list('No longer in the code: take these out of not_for_people.txt.',
            notForPeople.difference(used));
    if (wrong.isNotEmpty) fail(wrong);
  });

  test('the check finds a text outside the .arb files', () {
    expect(
        visibleTexts(r'''
          import 'package:a/Some thing.dart';
          class A {
            String get a => ok ? 'Two words' : "It’s $count o’clock";
            final b = Text('or', key: const Key('Not this one'));
            final c = const Row(tooltip: 'close', seed: 'not this seed');
            final d = switch (x) { 'Not that' => 'Sent', _ => 'raw-value' };
            final e = Menu(labels: const {1: 'yes', 2: '?'}, on: m['Not me either']);
            final f = '$one $two';
            final g = 'नमस्ते';
            final h = Text('Hello ${known ? 'dear friend' : ''}');
            final i = who == 'A stranger';
            final j = Pill('CHECK', 'Food-loving', 'Add 2 photos', '24 hours');
            final k = Dog(name: 'A dog');
            final l = Text('$n ${n == 1 ? 'puppy' : 'puppies'}');
            final m = Menu(labels: [if (ok) 'open']);
            final o = 'dog_id, name, seen_at2';
            void log() => debugPrint('not in a log');
            @override
            String toString() => 'Not for logs $a';
          }'''),
        {
          'Two words', 'It’s {} o’clock', 'or', 'close', 'Sent', 'yes', 'नमस्ते',
          'Hello {}', 'dear friend', 'CHECK', 'Food-loving', 'Add 2 photos', '24 hours',
          'A dog', 'puppy', 'puppies', 'open',
        });
  });

  test('no variable keeps a text when the language changes', () {
    expect(frozenTexts(r'''
          final a = l10n.commonSave;
          final b = () => l10n.commonSave;
          String get c => l10n.commonSave;
          class D {
            static final e = [l10n.commonSave];
            late final f = l10n.commonNext;
            void g() { final h = l10n.commonSave; }
          }'''), {'a', 'e', 'f'});
    sources.forEach((path, source) {
      expect(frozenTexts(source), isEmpty, reason: '$path: use a getter');
    });
  });

  test('every message in app_en.arb is used, and every one used is there', () {
    final used = {
      for (final source in sources.values)
        for (final m in RegExp(r'\bl10n\.([a-z]\w*)').allMatches(source)) m[1]!,
    }..removeAll({'localeName', 'dart'});
    expect(_keys(english).difference(used), isEmpty, reason: 'not used');
    expect(used.difference(_keys(english)), isEmpty, reason: 'missing');
  });

  for (final f in Directory('lib/l10n').listSync().whereType<File>()) {
    if (!f.path.endsWith('.arb')) continue;
    test('${f.uri.pathSegments.last} has every message, with its holes', () {
      final arb = _arb(f);
      expect(_keys(english).difference(_keys(arb)), isEmpty, reason: 'missing');
      expect(_keys(arb).difference(_keys(english)), isEmpty, reason: 'not in English');
      for (final key in _keys(english)) {
        final text = arb[key] as String;
        expect(text.trim(), isNotEmpty, reason: key);
        // `{count` of `{count, plural, one{…}}`, but not `one{`.
        final holes = {
          for (final m in RegExp(r'(?<!\w)\{\s*(\w+)\s*[,}]').allMatches(text)) m[1]!,
        };
        final about = english['@$key'] as Map<String, dynamic>;
        final declared = (about['placeholders'] as Map<String, dynamic>? ?? const {}).keys.toSet();
        expect(holes, declared, reason: '$key: $text');
      }
      if (arb['@@locale'] == 'en') return;
      // These open pages that are only in English.
      for (final key in ['commonPrivacyPolicy', 'commonTermsOfService', 'policyRead']) {
        expect(arb[key], endsWith(')'), reason: '$key must say "(in English)" in its language');
      }
    });
  }
}
