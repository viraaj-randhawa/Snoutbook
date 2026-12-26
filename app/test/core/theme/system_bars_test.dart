import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pawid/core/theme/app_theme.dart';
import 'package:pawid/core/theme/snout_tokens.dart';
import 'package:pawid/core/theme/system_bars.dart';

void main() {
  final modes = <Object?>[];

  setUp(() {
    modes.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'SystemChrome.setEnabledSystemUIMode') modes.add(call.arguments);
      return null;
    });
  });

  Future<void> pump(WidgetTester tester, ThemeData theme, {required bool bar}) async {
    await tester.pumpWidget(MaterialApp(
      theme: theme,
      builder: (context, child) => AndroidSystemBars(child: child!),
      home: Scaffold(appBar: bar ? AppBar() : null),
    ));
    await tester.pumpAndSettle();
  }

  // With an app bar and without one (sign-in): the bar's own style must not
  // bring the bands back.
  for (final bar in [true, false]) {
    testWidgets('Android: no band behind either bar, icons that show (app bar: $bar)',
        variant: TargetPlatformVariant.only(TargetPlatform.android), (tester) async {
      await pump(tester, buildLightTheme(), bar: bar);
      expect(modes, ['SystemUiMode.edgeToEdge']);
      var style = SystemChrome.latestStyle!;
      expect(style.statusBarColor, Colors.transparent);
      expect(style.systemNavigationBarColor, Colors.transparent);
      expect(style.statusBarIconBrightness, Brightness.dark);
      expect(style.systemNavigationBarIconBrightness, Brightness.dark);

      await pump(tester, buildDarkTheme(), bar: bar);
      style = SystemChrome.latestStyle!;
      expect(style.statusBarColor, Colors.transparent);
      expect(style.systemNavigationBarColor, Colors.transparent);
      expect(style.statusBarIconBrightness, Brightness.light);
      expect(style.systemNavigationBarIconBrightness, Brightness.light);
    });
  }

  testWidgets('Android: the app ends above three buttons, on paper, and runs on behind the gesture bar',
      variant: TargetPlatformVariant.only(TargetPlatform.android), (tester) async {
    addTearDown(tester.view.reset);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(400, 800);
    final page = find.byType(Scaffold);
    MediaQueryData media() => MediaQuery.of(tester.element(page));
    void bar(FakeViewPadding edges) => tester.view
      ..padding = edges
      ..viewPadding = edges;

    bar(const FakeViewPadding(top: 30, bottom: 24));
    await pump(tester, buildLightTheme(), bar: true);
    expect(tester.getRect(page), const Rect.fromLTWH(0, 0, 400, 800));
    expect(media().padding, const EdgeInsets.only(top: 30, bottom: 24));
    expect(SystemChrome.latestStyle!.systemNavigationBarContrastEnforced, isFalse);

    // Same page, not a new one: what somebody typed stays.
    final state = tester.state(page);
    bar(const FakeViewPadding(top: 30, bottom: 48));
    for (final (theme, tokens) in [
      (buildLightTheme(), SnoutTokens.light),
      (buildDarkTheme(), SnoutTokens.dark),
    ]) {
      await pump(tester, theme, bar: true);
      expect(tester.getRect(page), const Rect.fromLTWH(0, 0, 400, 752));
      expect(media().size, const Size(400, 752));
      expect(media().padding, const EdgeInsets.only(top: 30));
      final paper = find.descendant(
          of: find.byType(AndroidSystemBars), matching: find.byType(ColoredBox));
      expect(tester.widget<ColoredBox>(paper.first).color, tokens.paper);
    }
    expect(tester.state(page), same(state));

    // The keyboard, 300 high from the bottom of the screen, buttons included.
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await tester.pump();
    expect(media().viewInsets.bottom, 252);
    tester.view.viewInsets = FakeViewPadding.zero;

    // Landscape: the buttons are at the side.
    tester.view.physicalSize = const Size(800, 400);
    bar(const FakeViewPadding(top: 30, right: 48));
    await tester.pumpAndSettle();
    expect(tester.getRect(page), const Rect.fromLTWH(0, 0, 752, 400));
  });

  testWidgets('iPhone: nothing changes',
      variant: TargetPlatformVariant.only(TargetPlatform.iOS), (tester) async {
    expect(systemBars(Brightness.light), same(SystemUiOverlayStyle.dark));
    expect(systemBars(Brightness.dark), same(SystemUiOverlayStyle.light));
    await pump(tester, buildLightTheme(), bar: false);
    expect(find.byType(AnnotatedRegion<SystemUiOverlayStyle>), findsNothing);
    expect(tester.widget<AndroidSystemBars>(find.byType(AndroidSystemBars)).child,
        same(tester.firstWidget(find.descendant(
            of: find.byType(AndroidSystemBars), matching: find.byWidgetPredicate((_) => true)))));
    expect(modes, isEmpty);
    await pump(tester, buildLightTheme(), bar: true);
    expect(SystemChrome.latestStyle!.statusBarBrightness, Brightness.light);
    expect(SystemChrome.latestStyle!.statusBarColor, isNull);
  });
}
