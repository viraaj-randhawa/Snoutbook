/// The breed display-label vocabulary — the app's mirror of the AI service's
/// `LABEL_SPACE` (`ai-service/app/pipeline/breed_labels.py`).
///
/// Two rules make this file worth having rather than free text:
///
///  1. **A breed is a joinable id, not a sentence.** The label is what the
///     knowledge content is keyed on, and what a scan's soft re-rank compares
///     against ([ADR-0008]). Free text would break both silently — "Indie",
///     "indie dog" and "desi" would be three different breeds to the machine
///     and one to a person.
///  2. **No raw model label may reach a user** (F-009 AC5). Everything here is
///     a curated slug; the classifier's ImageNet synsets never leave the
///     service.
///
/// The list is deliberately coarse where honesty demands it: family buckets
/// (`hound`, `terrier`, `spitz`, …) exist because a street dog is far more
/// often "some kind of hound" than any particular one, and `indie` / `mixed`
/// are first-class rather than a leftover "other".
library;

import 'dart:ui' show Locale;

import '../../core/l10n/l10n.dart';
import '../../l10n/gen/app_l10n.dart' show lookupAppL10n;

/// Slug → the name a person reads. Order here is the order the picker shows,
/// and it is not alphabetical on purpose: the two labels that describe most of
/// the dogs this app is for come first ([Principle 4] — Indies are first-class).
Map<String, String> get kBreedDisplayNames => _breedNames(l10n);

/// The names in the language of [l10n], which is not always the app's.
Map<String, String> _breedNames(AppL10n l10n) => {
      'indie': l10n.breedIndie,
      'mixed': l10n.breedMixed,
      'labrador-retriever': l10n.breedLabradorRetriever,
      'golden-retriever': l10n.breedGoldenRetriever,
      'retriever': l10n.breedRetriever,
      'german-shepherd': l10n.breedGermanShepherd,
      'pomeranian': l10n.breedPomeranian,
      'spitz': l10n.breedSpitz,
      'siberian-husky': l10n.breedSiberianHusky,
      'rottweiler': l10n.breedRottweiler,
      'doberman': l10n.breedDoberman,
      'boxer': l10n.breedBoxer,
      'great-dane': l10n.breedGreatDane,
      'saint-bernard': l10n.breedSaintBernard,
      'mastiff': l10n.breedMastiff,
      'guardian-dog': l10n.breedGuardianDog,
      'mountain-dog': l10n.breedMountainDog,
      'dalmatian': l10n.breedDalmatian,
      'beagle': l10n.breedBeagle,
      'basset-hound': l10n.breedBassetHound,
      'afghan-hound': l10n.breedAfghanHound,
      'rhodesian-ridgeback': l10n.breedRhodesianRidgeback,
      'sighthound': l10n.breedSighthound,
      'hound': l10n.breedHound,
      'pit-bull': l10n.breedPitBull,
      'terrier': l10n.breedTerrier,
      'schnauzer': l10n.breedSchnauzer,
      'yorkshire-terrier': l10n.breedYorkshireTerrier,
      'boston-terrier': l10n.breedBostonTerrier,
      'cocker-spaniel': l10n.breedCockerSpaniel,
      'spaniel': l10n.breedSpaniel,
      'pointer-setter': l10n.breedPointerSetter,
      'collie': l10n.breedCollie,
      'sheepdog': l10n.breedSheepdog,
      'corgi': l10n.breedCorgi,
      'poodle': l10n.breedPoodle,
      'pug': l10n.breedPug,
      'shih-tzu': l10n.breedShihTzu,
      'pekingese': l10n.breedPekingese,
      'maltese': l10n.breedMaltese,
      'papillon': l10n.breedPapillon,
      'chihuahua': l10n.breedChihuahua,
      'french-bulldog': l10n.breedFrenchBulldog,
      'toy-companion': l10n.breedToyCompanion,
    };

/// The English names, which people also know and type in another language.
final _englishNames = _breedNames(lookupAppL10n(const Locale('en')));

/// Whether [typed], in the search field of the picker, finds the breed [label]:
/// by its name in the app's language, or by its English one.
bool breedMatches(String label, String typed) {
  final needle = typed.trim().toLowerCase();
  return [breedDisplayName(label), _englishNames[label] ?? '']
      .any((name) => name.toLowerCase().contains(needle));
}

/// The fallback every unknown label resolves to — never an empty breed, never
/// a raw slug shown to a person (breed-knowledge-base.md § fallback rule).
const String kMixedBreedLabel = 'mixed';

/// True when [label] is one this build knows. A dog registered by a newer app
/// version, or by a future label-space revision, must not crash an older one.
bool isKnownBreedLabel(String? label) =>
    label != null && kBreedDisplayNames.containsKey(label);

/// A breed nobody has confirmed, in the estimate voice. "Mixed / unsure" is not
/// a breed a dog can look mostly like.
String breedGuessText(String? label) =>
    label == kMixedBreedLabel || !isKnownBreedLabel(label)
        ? l10n.breedUnsure
        : l10n.breedLooksMostly(breed: breedDisplayName(label));

/// The human-readable name for [label], falling back to the `mixed` entry.
String breedDisplayName(String? label) =>
    kBreedDisplayNames[label] ?? kBreedDisplayNames[kMixedBreedLabel]!;
