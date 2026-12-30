import 'package:flutter_test/flutter_test.dart';
import 'package:snoutbook/core/l10n/around.dart';
import 'package:snoutbook/core/l10n/l10n.dart';

void main() {
  test('a hole at the end, in the middle and at the start', () {
    expect(aroundHole((name) => l10n.scanItIs(name: name)), ('It’s ', '.'));
    expect(aroundHole((name) => 'यह $name है।'), ('यह ', ' है।'));
    expect(aroundHole((name) => '$name is in the book'), ('', ' is in the book'));
  });
}
