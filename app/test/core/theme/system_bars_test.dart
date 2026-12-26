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

  testWidgets('Android: paper behind three buttons, in the mode of now, and none behind the gesture bar',
      variant: TargetPlatformVariant.only(TargetPlatform.android), (tester) async {
    addTearDown(tester.view.reset);
    final paper = find.byKey(const Key('navigation-buttons-paper'));
    void bar(double height) => tester.view.viewPadding =
        FakeViewPadding(bottom: height * tester.view.devicePixelRatio);

    bar(24);
    await pump(tester, buildLightTheme(), bar: true);
    expect(paper, findsNothing);
    expect(SystemChrome.latestStyle!.systemNavigationBarContrastEnforced, isFalse);

    bar(48);
    for (final (theme, tokens) in [
      (buildLightTheme(), SnoutTokens.light),
      (buildDarkTheme(), SnoutTokens.dark),
    ]) {
      await pump(tester, theme, bar: true);
      expect(tester.getSize(paper).height, 48);
      expect(tester.widget<ColoredBox>(paper).color, tokens.paper.withValues(alpha: 0.9));
    }
  });

  testWidgets('iPhone: nothing changes',
      variant: TargetPlatformVariant.only(TargetPlatform.iOS), (tester) async {
    expect(systemBars(Brightness.light), same(SystemUiOverlayStyle.dark));
    expect(systemBars(Brightness.dark), same(SystemUiOverlayStyle.light));
    await pump(tester, buildLightTheme(), bar: false);
    expect(find.byType(AnnotatedRegion<SystemUiOverlayStyle>), findsNothing);
    expect(find.byKey(const Key('navigation-buttons-paper')), findsNothing);
    expect(modes, isEmpty);
    await pump(tester, buildLightTheme(), bar: true);
    expect(SystemChrome.latestStyle!.statusBarBrightness, Brightness.light);
    expect(SystemChrome.latestStyle!.statusBarColor, isNull);
  });
}
