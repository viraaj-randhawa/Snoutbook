import 'package:intl/intl.dart';

import '../l10n/l10n.dart';

/// "3 Mar", in the app's language.
String shortDate(DateTime d) => DateFormat('d MMM', l10n.localeName).format(d);
