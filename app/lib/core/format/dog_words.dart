/// A temperament tag's words (spec §3.4). The tag itself is stored; one this
/// build doesn't know is shown as it is written there.
import '../l10n/l10n.dart';

String tagLabel(String tag) => switch (tag) {
      'friendly' => l10n.tagFriendly,
      'shy' => l10n.tagShy,
      'playful' => l10n.tagPlayful,
      'food-loving' => l10n.tagFoodLoving,
      'keeps-distance' => l10n.tagKeepsDistance,
      'avoid' => l10n.tagAvoid,
      _ => '${tag[0].toUpperCase()}${tag.substring(1)}',
    };
