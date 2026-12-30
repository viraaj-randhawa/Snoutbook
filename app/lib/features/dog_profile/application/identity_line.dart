import '../../../core/format/dog_words.dart';
import '../../../core/l10n/l10n.dart';
import '../../../data/dogs/dog.dart';

/// Composes S-08's one-line identity summary — e.g. "Female · Adult ·
/// Ear-notched · Collared". Graceful with missing/unknown fields: an
/// 'unknown' never renders as the word "unknown" on a profile (F006-T2).
///
/// Breed joins the line when M2 starts writing `breedEstimate`; until then the
/// line is built from what a human recorded.
String identityLine(Dog dog) {
  final parts = <String>[
    if (dog.sex != 'unknown') sexLabel(dog.sex),
    if (dog.ageBand != 'unknown') ageLabel(dog.ageBand),
    if (dog.earNotch == 'yes') l10n.dogEarNotched,
    if (dog.collar == 'yes') l10n.dogCollared,
  ];
  return parts.join(' · ');
}
