import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pawid/core/l10n/app_language.dart';
import 'package:pawid/core/l10n/l10n.dart' show AppL10n;
import 'package:pawid/core/theme/app_theme.dart';
import 'package:pawid/features/settings/presentation/language_row.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('a phone in a language the app does not have gets English', () {
    expect(basicLocaleListResolution(const [Locale('fr', 'FR')], AppL10n.supportedLocales), const Locale('en'));
    final container = ProviderContainer();
    addTearDown(container.dispose);
    expect(container.read(languagesProvider).keys.first, 'en');
  });

  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<ProviderContainer> show(WidgetTester tester, Map<String, String> languages) async {
    final container = ProviderContainer(
        overrides: [languagesProvider.overrideWithValue(languages)]);
    addTearDown(container.dispose);
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: buildLightTheme(),
        home: const Scaffold(body: LanguageGroup()),
      ),
    ));
    return container;
  }

  testWidgets('one language: no row', (tester) async {
    await show(tester, const {'en': 'English'});
    expect(find.byKey(const Key('settings-language')), findsNothing);
  });

  testWidgets('a language is picked, kept, and given back to the phone', (tester) async {
    final app = await show(tester, const {'en': 'English', 'hi': 'हिन्दी'});
    expect(find.text('Same as your phone'), findsOneWidget);
    expect(app.read(appLocaleProvider), isNull);

    await tester.tap(find.byKey(const Key('settings-language')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('language-hi')));
    await tester.pumpAndSettle();
    expect(find.text('हिन्दी'), findsOneWidget);
    expect(app.read(appLocaleProvider), const Locale('hi'));
    expect(await readLanguageChoice(), 'hi');

    await tester.tap(find.byKey(const Key('settings-language')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('language-phone')));
    await tester.pumpAndSettle();
    expect(app.read(appLocaleProvider), isNull);
    expect(await readLanguageChoice(), isNull);
  });

  testWidgets("the phone's own setting counts when it is newer than the choice", (tester) async {
    final phone = tester.platformDispatcher;
    addTearDown(phone.clearLocalesTestValue);
    phone.localesTestValue = const [Locale('hi', 'IN')];
    final app = await show(tester, const {'en': 'English', 'hi': 'हिन्दी'});
    app.listen(phoneLanguageListenerProvider, (_, _) {});
    final choice = app.read(languageChoiceProvider.notifier);

    await choice.pick('en');
    expect(await readLanguageChoice(), 'en', reason: 'older setting on the phone');
    // Another region is not another language.
    phone.localesTestValue = const [Locale('hi')];
    await tester.pumpAndSettle();
    expect(app.read(appLocaleProvider), const Locale('en'));

    // Changed while the app runs.
    phone.localesTestValue = const [Locale('mr')];
    await tester.pumpAndSettle();
    expect(app.read(appLocaleProvider), isNull);

    // Changed while it does not run, and back again: the choice stays gone.
    SharedPreferences.setMockInitialValues({kLanguageKey: 'en', kLanguagePhoneKey: 'hi'});
    expect(await readLanguageChoice(), isNull);
    phone.localesTestValue = const [Locale('hi')];
    expect(await readLanguageChoice(), isNull);
  });

  test('a picked language this build does not have follows the phone', () {
    final app = ProviderContainer(overrides: [
      languagesProvider.overrideWithValue(const {'en': 'English'}),
      languageChoiceProvider.overrideWith(() => LanguageChoice('hi')),
    ]);
    addTearDown(app.dispose);
    expect(app.read(appLocaleProvider), isNull);
  });
}
