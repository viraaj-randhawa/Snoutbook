import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pawid/core/theme/app_theme.dart';
import 'package:pawid/data/push/push_repository.dart';
import 'package:pawid/features/welcome/presentation/welcome_screen.dart';

class _Push extends Fake implements PushRepository {}

void main() {
  // The real faces: how many lines the words take decides what fits.
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    GoogleFonts.config.allowRuntimeFetching = false;
    buildLightTheme();
    await GoogleFonts.pendingFonts();
  });

  Future<void> pumpIntro(WidgetTester tester, Size size, double top, double bottom) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = size
      ..padding = FakeViewPadding(top: top, bottom: bottom);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(
      overrides: [pushRepositoryProvider.overrideWithValue(_Push())],
      child: MaterialApp(theme: buildLightTheme(), home: const WelcomeScreen()),
    ));
    await tester.pumpAndSettle();
  }

  /// How much of the page in sight lies below its edge.
  double hidden(WidgetTester tester) => tester
      .state<ScrollableState>(find.descendant(
          of: find.byType(ListView), matching: find.byType(Scrollable)))
      .position
      .maxScrollExtent;

  for (final (name, top, bottom) in [
    ('an iPhone SE', 20.0, 0.0),
    ('the window an iPad gives an iPhone app', 21.0, 26.0),
  ]) {
    testWidgets('$name: no page of the intro is cut off', (tester) async {
      await pumpIntro(tester, const Size(375, 667), top, bottom);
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

  testWidgets('a taller iPhone shows all three examples', (tester) async {
    await pumpIntro(tester, const Size(393, 852), 59, 34);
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
