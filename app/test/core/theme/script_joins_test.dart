import 'dart:convert';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pawid/core/l10n/follow_language.dart';
import 'package:pawid/core/l10n/l10n.dart';
import 'package:pawid/core/theme/app_theme.dart';
import 'package:pawid/core/theme/notebook_type.dart';
import 'package:pawid/core/theme/script_theme.dart';
import 'package:pawid/core/theme/script_type.dart';
import 'package:pawid/core/theme/snout_tokens.dart';
import 'package:pawid/l10n/gen/app_l10n.dart' show lookupAppL10n;

// A font may have rules of its own for one language. Amita's for Marathi leave
// out how letters join, and only the real font on a page in Marathi shows it.

/// "Biscuit", with an s and a k that join.
const _words = {
  'hi': 'बिस्किट',
  'mr': 'बिस्किट',
  'bn': 'বিস্কুট',
  'te': 'బిస్కెట్',
  'kn': 'ಬಿಸ್ಕತ್ತು',
};

/// The sign that takes a letter's vowel away, in each script.
final _sign = RegExp('[\u094D\u09CD\u0C4D\u0CCD]');

/// A page of the app in the language [code].
Widget _page(String code, WidgetBuilder page) => MaterialApp(
      key: ValueKey(code),
      theme: buildLightTheme(),
      locale: Locale(code),
      supportedLocales: AppL10n.supportedLocales,
      localizationsDelegates: AppL10n.localizationsDelegates,
      builder: (context, child) => FollowLanguage(child: ScriptTheme(child: child!)),
      home: Builder(builder: page),
    );

/// [word] kept apart by a zero-width non-joiner: what a font without the rule
/// draws.
String _apart(String word) => word.replaceFirstMapped(_sign, (m) => '${m[0]}\u200C');

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    GoogleFonts.config.allowRuntimeFetching = false;
    buildLightTheme();
    await GoogleFonts.pendingFonts();
    for (final font in jsonDecode(await rootBundle.loadString('FontManifest.json')) as List) {
      final family = (font as Map)['family'] as String;
      if (!ScriptType.values.any((s) => s.head == family || s.text == family)) continue;
      final loader = FontLoader(family);
      for (final file in font['fonts'] as List) {
        loader.addFont(rootBundle.load((file as Map)['asset'] as String));
      }
      await loader.load();
    }
  });
  tearDown(() => useL10n(lookupAppL10n(const Locale('en'))));

  testWidgets('letters join in every style of every language', (tester) async {
    final others = [
      for (final l in AppL10n.supportedLocales)
        if (ScriptType.of(l.languageCode) != null) l.languageCode,
    ];
    expect(_words.keys, unorderedEquals(others), reason: 'a new language needs its word here');

    for (final MapEntry(key: code, value: word) in _words.entries) {
      final apart = _apart(word);
      expect(apart, isNot(word));
      late Map<String, TextStyle> styles;
      await tester.pumpWidget(_page(code, (context) {
        final theme = Theme.of(context), t = theme.textTheme;
        final bars = CupertinoTheme.of(context).textTheme;
        styles = {
          'displayLarge': t.displayLarge!,
          'displayMedium': t.displayMedium!,
          'displaySmall': t.displaySmall!,
          'headlineLarge': t.headlineLarge!,
          'headlineMedium': t.headlineMedium!,
          'headlineSmall': t.headlineSmall!,
          'headAt': t.headlineSmall!.headAt(22, height: 1.2),
          'note': notebookNote(SnoutTokens.light),
          'title of a bar': theme.appBarTheme.titleTextStyle!,
          'title of an iOS bar': bars.navTitleTextStyle,
          'large title of an iOS bar': bars.navLargeTitleTextStyle,
          'titleLarge': t.titleLarge!,
          'bodyLarge': t.bodyLarge!,
          'bodySmall': t.bodySmall!,
          'labelLarge': t.labelLarge!,
          'labelSmall': t.labelSmall!,
          'data': notebookData(SnoutTokens.light),
        };
        return SingleChildScrollView(child: Column(children: [
          for (final MapEntry(key: name, value: style) in styles.entries)
            Row(key: ValueKey(name), children: [Text(word, style: style), Text(apart, style: style)]),
        ]));
      }));
      await tester.pumpAndSettle();
      expect(l10n.localeName, code);
      for (final name in styles.keys) {
        final [joined, loose] = [
          for (final p in tester.renderObjectList<RenderParagraph>(
              find.descendant(of: find.byKey(ValueKey(name)), matching: find.byType(RichText))))
            p.getMaxIntrinsicWidth(double.infinity),
        ];
        // Without the rule the two are drawn alike. Telugu's are wider joined.
        expect((joined - loose).abs(), greaterThan(1), reason: '$code, $name: the letters stand apart');
      }
    }
  });

  testWidgets('letters join in a name somebody types, and in a part of a heading', (tester) async {
    for (final MapEntry(key: code, value: word) in _words.entries) {
      await tester.pumpWidget(_page(code, (context) {
        final heading = Theme.of(context).textTheme.headlineSmall!;
        return Scaffold(
          body: Column(children: [
            for (final name in [word, _apart(word)]) ...[
              TextFormField(initialValue: name, style: heading),
              Text.rich(
                TextSpan(children: [TextSpan(text: name, style: const TextStyle(color: Color(0xFFB00020)))]),
                key: ValueKey(name),
                style: heading,
              ),
            ],
          ]),
        );
      }));
      await tester.pumpAndSettle();
      final [typed, typedLoose] = [
        for (final e in tester.stateList<EditableTextState>(find.byType(EditableText)))
          e.renderEditable.getMaxIntrinsicWidth(double.infinity),
      ];
      expect((typed - typedLoose).abs(), greaterThan(1), reason: '$code: the letters stand apart in the field');
      final [part, partLoose] = [
        for (final name in [word, _apart(word)])
          tester
              .renderObject<RenderParagraph>(find.descendant(of: find.byKey(ValueKey(name)), matching: find.byType(RichText)))
              .getMaxIntrinsicWidth(double.infinity),
      ];
      expect((part - partLoose).abs(), greaterThan(1), reason: '$code: the letters stand apart in the heading');
    }
  });
}
