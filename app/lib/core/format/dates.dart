import 'package:intl/intl.dart';

import '../l10n/l10n.dart';

/// "3 Mar", in the app's language.
String shortDate(DateTime d) => _format('d MMM').format(d);

/// "3 Mar 2025", in the app's language.
String dateWithYear(DateTime d) => _format('d MMM y').format(d);

/// "6 DEC 2026", as a stamp shows it.
String stampDate(DateTime d) => _format('d MMM y').format(d).toUpperCase();

/// "DEC 2026": the month and year of an entry.
String stampMonth(DateTime d) => _format('MMM y').format(d).toUpperCase();

/// English is part of intl. The words of the other languages come with
/// Flutter's own texts, which load before the app draws anything.
DateFormat _format(String pattern) =>
    DateFormat(pattern, l10n.localeName == 'en' ? 'en_US' : l10n.localeName);
