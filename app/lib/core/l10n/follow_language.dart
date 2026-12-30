import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart' show DateFormat;

import 'l10n.dart';

/// Sets [l10n] to the language the app is shown in, and draws everything below
/// again when that changes.
///
/// A widget that reads [l10n] does not depend on the locale, so a screen that
/// is open while the person changes the phone's language would keep the old
/// one. Only what is drawn changes: scroll positions, typed text and the other
/// state stay.
class FollowLanguage extends StatefulWidget {
  const FollowLanguage({required this.child, super.key});

  final Widget child;

  @override
  State<FollowLanguage> createState() => _FollowLanguageState();
}

class _FollowLanguageState extends State<FollowLanguage> {
  AppL10n? _texts;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final before = _texts;
    final now = _texts = AppL10n.of(context);
    if (before?.localeName == now.localeName) return;
    useL10n(now);
    // 0-9 in every language, also in Flutter's own date picker, which would
    // write a Marathi or Bengali date in other digits than the rest.
    DateFormat.useNativeDigitsByDefaultFor(now.localeName, false);
    // Not visitChildElements, which refuses to run during a build. Marking what
    // is below this widget is allowed then: it is drawn after it, in this frame.
    if (before != null) (context as Element).visitChildren(_redraw);
  }

  void _redraw(Element element) {
    element.markNeedsBuild();
    element.visitChildren(_redraw);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
