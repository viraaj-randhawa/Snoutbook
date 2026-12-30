import 'package:flutter/widgets.dart';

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
    if (before != null) context.visitChildElements(_redraw);
  }

  void _redraw(Element element) {
    element.markNeedsBuild();
    element.visitChildren(_redraw);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
