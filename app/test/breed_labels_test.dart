import 'package:flutter_test/flutter_test.dart';
import 'package:pawid/core/l10n/l10n.dart';
import 'package:pawid/data/breeds/breed_labels.dart';
import 'package:pawid/l10n/gen/app_l10n_en.dart';

/// The app in a language that calls a beagle something else.
class _Other extends AppL10nEn {
  @override
  String get breedBeagle => 'बीगल';
}

void main() {
  test('a breed is found by its name in the app’s language, and in English', () {
    useL10n(_Other());
    addTearDown(() => useL10n(AppL10nEn()));

    expect(breedDisplayName('beagle'), 'बीगल');
    expect(breedMatches('beagle', 'बीग'), isTrue);
    expect(breedMatches('beagle', ' BEAG '), isTrue);
    expect(breedMatches('beagle', 'pug'), isFalse);
    expect(breedMatches('beagle', ''), isTrue);
  });
}
