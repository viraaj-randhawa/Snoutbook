import 'package:flutter/widgets.dart';

import '../../l10n/gen/app_l10n.dart';

export '../../l10n/gen/app_l10n.dart' show AppL10n;

AppL10n _current = lookupAppL10n(const Locale('en'));

/// The app's texts in the language it shows now: `l10n.commonSave`.
///
/// One way to read them everywhere, with no `BuildContext`: a third of them
/// belong to controllers, exceptions and enums. They come from
/// `lib/l10n/app_en.arb` (docs/04-engineering/localisation.md).
AppL10n get l10n => _current;

/// Called by the app's root whenever the language is known or changes.
void useL10n(AppL10n texts) => _current = texts;
