import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pawid/core/l10n/follow_language.dart';
import 'package:pawid/core/l10n/l10n.dart';
import 'package:pawid/l10n/gen/app_l10n_en.dart';

class _Hindi extends AppL10nEn {
  _Hindi() : super('hi');

  @override
  String get commonSave => 'सेव करें';
}

class _Texts extends LocalizationsDelegate<AppL10n> {
  const _Texts();

  @override
  bool isSupported(Locale locale) => true;

  @override
  Future<AppL10n> load(Locale locale) =>
      SynchronousFuture(locale.languageCode == 'hi' ? _Hindi() : AppL10nEn());

  @override
  bool shouldReload(_Texts old) => false;
}

/// Reads its text like the app's widgets do, and is `const`, so only a redraw
/// from outside can change it.
class _Screen extends StatelessWidget {
  const _Screen();

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Column(children: [
          Text(l10n.commonSave),
          const TextField(),
          LayoutBuilder(builder: (_, _) => Text('1 ${l10n.commonSave}')),
          TextButton(
            onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const _Screen())),
            child: const Icon(Icons.add),
          ),
        ]),
      );
}

void main() {
  testWidgets('an open screen follows the language and keeps what was typed',
      (tester) async {
    addTearDown(() => useL10n(AppL10nEn()));
    Future<void> show(String language) => tester.pumpWidget(MaterialApp(
          locale: Locale(language),
          supportedLocales: const [Locale('en'), Locale('hi')],
          localizationsDelegates: const [
            _Texts(),
            ...GlobalMaterialLocalizations.delegates,
          ],
          builder: (_, child) => FollowLanguage(child: child!),
          home: const _Screen(),
        ));

    await show('en');
    await tester.enterText(find.byType(TextField), 'Bruno');
    expect(find.text('Save'), findsOneWidget);

    await show('hi');
    await tester.pumpAndSettle();
    expect(find.text('सेव करें'), findsOneWidget);
    expect(find.text('1 सेव करें'), findsOneWidget);
    expect(find.text('Save'), findsNothing);
    expect(find.text('Bruno'), findsOneWidget);

    // The screen under another one follows too.
    await tester.tap(find.byType(TextButton));
    await tester.pumpAndSettle();
    await show('en');
    await tester.pumpAndSettle();
    expect(find.text('Save', skipOffstage: false), findsNWidgets(2));
    expect(find.text('1 Save', skipOffstage: false), findsNWidgets(2));
    expect(find.text('सेव करें', skipOffstage: false), findsNothing);
  });
}
