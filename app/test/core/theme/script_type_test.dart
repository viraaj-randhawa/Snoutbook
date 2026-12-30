import 'dart:convert';
import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pawid/core/l10n/follow_language.dart';
import 'package:pawid/core/l10n/l10n.dart';
import 'package:pawid/core/theme/app_theme.dart';
import 'package:pawid/core/theme/notebook_type.dart';
import 'package:pawid/core/theme/script_theme.dart';
import 'package:pawid/core/theme/script_type.dart';
import 'package:pawid/core/theme/snout_tokens.dart';
import 'package:pawid/l10n/gen/app_l10n.dart' show lookupAppL10n;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => useL10n(lookupAppL10n(const Locale('en'))));
  tearDown(() => useL10n(lookupAppL10n(const Locale('en'))));

  test('every language in another script has its letters', () {
    for (final locale in AppL10n.supportedLocales) {
      final latin = RegExp(r'^[ -ɏ]+$').hasMatch(lookupAppL10n(locale).languageName);
      expect(ScriptType.of(locale.languageCode), latin ? isNull : isNotNull,
          reason: 'add ${locale.languageCode} to ScriptType');
    }
  });

  test('both faces of every script are bundled, with a licence', () async {
    final families = {
      for (final f in jsonDecode(await rootBundle.loadString('FontManifest.json')) as List)
        (f as Map)['family'] as String: [for (final a in f['fonts'] as List) (a as Map)['asset'] as String],
    };
    for (final script in ScriptType.values) {
      for (final family in [script.head, script.text]) {
        expect(families, contains(family));
        for (final asset in families[family]!) {
          expect(File(asset).existsSync(), isTrue, reason: asset);
        }
        final licence = File('assets/licenses/OFL-${family.replaceAll(' ', '')}.txt');
        expect(licence.readAsStringSync(), contains('SIL OPEN FONT LICENSE'));
        expect(File('lib/core/theme/font_licenses.dart').readAsStringSync(), contains(licence.path));
      }
    }
  });

  test('labels and headings in Hindi: no tracking, its own letters', () {
    final hindi = notebookTextTheme(SnoutTokens.light, ScriptType.devanagari);
    final latin = notebookTextTheme(SnoutTokens.light);
    expect(latin.labelSmall!.letterSpacing, 0.72);
    expect(hindi.labelSmall!.letterSpacing ?? 0, 0);
    expect(hindi.labelSmall!.fontFamily, contains('Sans'));
    expect(hindi.labelSmall!.fontFamilyFallback, ['IBM Plex Sans Devanagari']);
    expect(hindi.headlineLarge!.fontFamily, latin.headlineLarge!.fontFamily);
    expect(hindi.headlineLarge!.fontFamilyFallback, ['Amita']);
    expect(hindi.headlineLarge!.wordSpacing, greaterThan(0));
    expect(hindi.bodyLarge!.height, greaterThan(latin.bodyLarge!.height!));

    expect(tracking(1.5), 1.5);
    useL10n(lookupAppL10n(const Locale('hi')));
    expect(tracking(1.5), 0);
    expect(notebookNote(SnoutTokens.light).fontStyle, FontStyle.normal);
  });

  testWidgets('the theme follows the language, there and back', (tester) async {
    late ThemeData theme;
    late CupertinoThemeData bars;
    late BuildContext above;
    var made = 0;
    Future<void> show(String language) async {
      await tester.pumpWidget(MaterialApp(
        theme: buildLightTheme(),
        locale: Locale(language),
        supportedLocales: AppL10n.supportedLocales,
        localizationsDelegates: AppL10n.localizationsDelegates,
        builder: (context, child) {
          above = context;
          return FollowLanguage(child: ScriptTheme(child: child!));
        },
        home: _Counts(
          onMade: () => made++,
          child: Builder(builder: (context) {
            theme = Theme.of(context);
            bars = CupertinoTheme.of(context);
            return const SizedBox();
          }),
        ),
      ));
      await tester.pumpAndSettle();
    }

    void expectUntouched() {
      expect(theme.textTheme, Theme.of(above).textTheme);
      expect(bars.textTheme.navTitleTextStyle, CupertinoTheme.of(above).textTheme.navTitleTextStyle);
      expect(bars.textTheme.navTitleTextStyle.fontFamilyFallback, isNot(contains('Amita')));
    }

    await show('en');
    expectUntouched();

    await show('hi');
    expect(theme.textTheme.bodyLarge!.fontFamilyFallback, ['IBM Plex Sans Devanagari']);
    expect(theme.appBarTheme.titleTextStyle!.fontFamilyFallback, ['Amita']);
    expect(bars.textTheme.navTitleTextStyle.fontFamilyFallback, ['Amita']);
    expect(theme.extension<SnoutTokens>(), SnoutTokens.light);

    await show('en');
    expectUntouched();
    expect(made, 1, reason: 'a change of language must not start the screens again');
  });

  test('letter-spacing goes through tracking()', () {
    final bare = RegExp(r'letterSpacing:\s*(?!0[,)\s])[\d.]');
    for (final file in Directory('lib').listSync(recursive: true).whereType<File>()) {
      if (!file.path.endsWith('.dart') || file.path.endsWith('notebook_type.dart')) continue;
      expect(bare.hasMatch(file.readAsStringSync()), isFalse,
          reason: '${file.path}: write letterSpacing: tracking(1.5); it pulls Hindi words apart');
    }
  });
}

class _Counts extends StatefulWidget {
  const _Counts({required this.onMade, required this.child});

  final VoidCallback onMade;
  final Widget child;

  @override
  State<_Counts> createState() => _CountsState();
}

class _CountsState extends State<_Counts> {
  @override
  void initState() {
    super.initState();
    widget.onMade();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
