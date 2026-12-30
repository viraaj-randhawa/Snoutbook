import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'app_theme.dart';
import 'script_type.dart';
import 'snout_tokens.dart';

/// The app's theme with the type of the language it is shown in.
///
/// Goes right under `FollowLanguage`, which knows the language and draws this
/// again when it changes; MaterialApp builds its own theme before that. In
/// English it hands on the theme it finds.
class ScriptTheme extends StatefulWidget {
  const ScriptTheme({required this.child, super.key});

  final Widget child;

  @override
  State<ScriptTheme> createState() => _ScriptThemeState();
}

class _ScriptThemeState extends State<ScriptTheme> {
  // Kept, because every widget that reads the theme is drawn again for a new one.
  ({SnoutTokens tokens, ScriptType script, ThemeData theme})? _built;

  ThemeData _themeFor(SnoutTokens tokens, ScriptType script) {
    var built = _built;
    if (built == null || built.tokens != tokens || built.script != script) {
      built = _built = (tokens: tokens, script: script, theme: buildScriptTheme(tokens, script));
    }
    return built.theme;
  }

  @override
  Widget build(BuildContext context) {
    final script = scriptType;
    final theme = script == null ? Theme.of(context) : _themeFor(context.snout, script);
    return Theme(
      data: theme,
      // A Theme below another one keeps the outer one's iOS styles, which the
      // bars' titles use. The same widgets in every language, so that nothing
      // below loses its state on a change.
      child: CupertinoTheme(
        data: script == null
            ? CupertinoTheme.of(context)
            : MaterialBasedCupertinoThemeData(materialTheme: theme),
        child: widget.child,
      ),
    );
  }
}
