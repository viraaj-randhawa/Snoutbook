import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pawid/core/theme/app_theme.dart';
import 'package:pawid/data/dogs/dog.dart';
import 'package:pawid/features/my_dogs/application/home_fixup.dart';
import 'package:pawid/features/my_dogs/presentation/check_home.dart';

import '../../fakes/small_phone.dart';

class _Listed extends HomeFixup {
  @override
  Set<String> build() => {'a'};
}

const _dog = Dog(
  id: 'a',
  name: 'Biscuit',
  status: 'active',
  sex: 'unknown',
  ageBand: 'unknown',
  earNotch: 'unsure',
  collar: 'unsure',
  temperamentTags: [],
  registeredBy: 'me',
  approxGeohash: 'tdr1v',
);

Widget _app() => ProviderScope(
      overrides: [homeFixupProvider.overrideWith(_Listed.new)],
      child: MaterialApp(
        theme: buildLightTheme(),
        home: const Scaffold(
          body: SingleChildScrollView(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: CheckHomeList(dogs: [_dog]),
          ),
        ),
      ),
    );

void main() {
  testWidgets('large text on a small phone: the buttons go under the name',
      (tester) async {
    smallPhoneLargestText(tester);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    await tester.pumpWidget(_app());
    expect(tester.takeException(), isNull);
    for (final words in ['Biscuit', 'Set it', 'It’s right']) {
      expectWhole(tester, words);
    }
    expect(tester.getRect(find.text('Set it')).top,
        greaterThanOrEqualTo(tester.getRect(find.text('Biscuit')).bottom));
  });

  testWidgets('at the usual size the name and its buttons share a line',
      (tester) async {
    await tester.pumpWidget(_app());
    final name = tester.getRect(find.text('Biscuit'));
    for (final words in ['Set it', 'It’s right']) {
      expect(tester.getCenter(find.text(words)).dy, closeTo(name.center.dy, 1));
    }
    expect(tester.getRect(find.byType(TextButton).last).right,
        closeTo(tester.getRect(find.byType(CheckHomeList)).right, 1));
  });
}
