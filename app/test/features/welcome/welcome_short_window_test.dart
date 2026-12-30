import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pawid/core/l10n/l10n.dart';
import 'package:pawid/core/theme/app_theme.dart';
import 'package:pawid/core/theme/notebook_type.dart';
import 'package:pawid/core/theme/script_theme.dart';
import 'package:pawid/core/theme/script_type.dart';
import 'package:pawid/core/theme/snout_tokens.dart';
import 'package:pawid/data/push/push_repository.dart';
import 'package:pawid/features/welcome/presentation/welcome_screen.dart';
import 'package:pawid/l10n/gen/app_l10n.dart' show lookupAppL10n;

class _Push extends Fake implements PushRepository {}

void main() {
  // The real faces: how many lines the words take decides what fits.
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    GoogleFonts.config.allowRuntimeFetching = false;
    notebookNote(buildLightTheme().extension<SnoutTokens>()!);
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

  Future<void> pumpIntro(WidgetTester tester, Size size, double top, double bottom, double text) async {
    tester.platformDispatcher.textScaleFactorTestValue = text;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = size
      ..padding = FakeViewPadding(top: top, bottom: bottom);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(
      overrides: [pushRepositoryProvider.overrideWithValue(_Push())],
      child: MaterialApp(theme: buildLightTheme(), home: const ScriptTheme(child: WelcomeScreen())),
    ));
    await tester.pumpAndSettle();
  }

  /// How much of the page in sight lies below its edge.
  double hidden(WidgetTester tester) => tester
      .state<ScrollableState>(find.descendant(
          of: find.byType(ListView), matching: find.byType(Scrollable)))
      .position
      .maxScrollExtent;

  // Also with the phone's text made smaller: the room around it isn't.
  for (final (name, top, bottom, text) in [
    ('an iPhone SE', 20.0, 0.0, 1.0),
    ('an iPhone SE', 20.0, 0.0, 0.88),
    ('the window an iPad gives an iPhone app', 21.0, 26.0, 1.0),
    ('the window an iPad gives an iPhone app', 21.0, 26.0, 0.82),
  ]) {
    testWidgets('$name, text x $text: no page of the intro is cut off', (tester) async {
      await pumpIntro(tester, const Size(375, 667), top, bottom, text);
      for (final page in kIntroPages) {
        expect(find.text(page.title), findsOneWidget);
        expect(hidden(tester), 0, reason: page.title);
        if (page == kIntroPages.last) break;
        await tester.tap(find.byKey(const Key('intro-next')));
        await tester.pumpAndSettle();
      }
      expect(find.text('New dog on 12th Main'), findsOneWidget);
    });
  }

  // The lines of other scripts are taller, so the picture gives way.
  for (final locale in AppL10n.supportedLocales.where((l) => ScriptType.of(l.languageCode) != null)) {
    testWidgets('an iPhone SE in ${locale.languageCode}: no page of the intro is cut off', (tester) async {
      useL10n(lookupAppL10n(locale));
      await pumpIntro(tester, const Size(375, 667), 20, 0, 1);
      for (final page in kIntroPages) {
        expect(hidden(tester), 0, reason: page.title);
        if (page == kIntroPages.last) break;
        await tester.tap(find.byKey(const Key('intro-next')));
        await tester.pumpAndSettle();
      }
    });
  }

  for (final text in [1.0, 1.12]) {
    testWidgets('a taller iPhone, text x $text, shows all three examples', (tester) async {
      await pumpIntro(tester, const Size(393, 852), 59, 34, text);
      for (var i = 1; i < kIntroPages.length; i++) {
        await tester.tap(find.byKey(const Key('intro-next')));
        await tester.pumpAndSettle();
      }
      expect(find.text('New dog on 12th Main'), findsOneWidget);
      expect(find.text('Update on Kalu'), findsOneWidget);
      expect(find.text('Weekly pack recap'), findsOneWidget);
      expect(hidden(tester), 0);
    });
  }
}
