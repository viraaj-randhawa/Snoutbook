import '../l10n/l10n.dart';

/// A temperament tag's words (spec §3.4). The tag itself is stored; one this
/// build doesn't know is shown as it is written there.
String tagLabel(String tag) => switch (tag) {
      'friendly' => l10n.tagFriendly,
      'shy' => l10n.tagShy,
      'playful' => l10n.tagPlayful,
      'food-loving' => l10n.tagFoodLoving,
      'keeps-distance' => l10n.tagKeepsDistance,
      'avoid' => l10n.tagAvoid,
      _ => _asStored(tag),
    };

/// Male, Female, Unknown.
String sexLabel(String sex) => switch (sex) {
      'male' => l10n.dogMale,
      'female' => l10n.dogFemale,
      'unknown' => l10n.dogUnknown,
      _ => _asStored(sex),
    };

/// Puppy, Adult, Senior, Unknown.
String ageLabel(String age) => switch (age) {
      'puppy' => l10n.dogPuppy,
      'adult' => l10n.dogAdult,
      'senior' => l10n.dogSenior,
      'unknown' => l10n.dogUnknown,
      _ => _asStored(age),
    };

/// Yes, No, Unsure: the answer about an ear notch or a collar.
String answerLabel(String answer) => switch (answer) {
      'yes' => l10n.commonYes,
      'no' => l10n.commonNo,
      'unsure' => l10n.dogUnsure,
      _ => _asStored(answer),
    };

String _asStored(String s) => s.isEmpty ? s : '${s[0].toUpperCase()}${s.substring(1)}';
