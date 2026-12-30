import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'snout_tokens.dart';

bool get _android => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

/// How the phone's status and navigation bars look over our [paper].
///
/// Android 14 and older put a grey band behind the status bar and a black one
/// behind the navigation bar unless the app says otherwise. Android 15 draws
/// apps behind both by itself. Everywhere else: Flutter's own style, unchanged.
SystemUiOverlayStyle systemBars(Brightness paper) {
  final light = paper == Brightness.light;
  final style = light ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light;
  if (!_android) return style;
  return style.copyWith(
    statusBarColor: Colors.transparent,
    systemNavigationBarColor: Colors.transparent,
    systemNavigationBarIconBrightness: light ? Brightness.dark : Brightness.light,
  );
}

/// Draws the app behind Android's bars, on every screen. Adds nothing on
/// other platforms.
class AndroidSystemBars extends StatefulWidget {
  const AndroidSystemBars({super.key, required this.child});

  final Widget child;

  @override
  State<AndroidSystemBars> createState() => _AndroidSystemBarsState();
}

class _AndroidSystemBarsState extends State<AndroidSystemBars> {
  // Asked once: a test that plays iPhone halfway must not rebuild every page.
  final bool _on = _android;

  @override
  void initState() {
    super.initState();
    if (_on) unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));
  }

  @override
  Widget build(BuildContext context) {
    if (!_on) return widget.child;
    // Three navigation buttons take 48 at the bottom, or at a side in
    // landscape. The app ends there and paper lies behind them, so no screen
    // has to keep its last row clear. The gesture bar is lower: the app runs on
    // behind it. Android's own strip is off: it keeps the colour of the mode
    // the app was started in, so after a change to dark its buttons vanish.
    final media = MediaQuery.of(context);
    double buttons(double edge) => edge > 40 ? edge : 0;
    final bars = EdgeInsets.fromLTRB(buttons(media.viewPadding.left), 0,
        buttons(media.viewPadding.right), buttons(media.viewPadding.bottom));
    EdgeInsets less(EdgeInsets e) =>
        (e - bars).clamp(EdgeInsets.zero, EdgeInsetsGeometry.infinity) as EdgeInsets;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: systemBars(Theme.of(context).brightness)
          .copyWith(systemNavigationBarContrastEnforced: false),
      child: ColoredBox(
        color: context.snout.paper,
        child: Padding(
          padding: bars,
          // As if the screen were that much smaller; the keyboard's height
          // counts from the bottom of the real one.
          child: MediaQuery(
            data: media.copyWith(
              size: bars.deflateSize(media.size),
              padding: less(media.padding),
              viewPadding: less(media.viewPadding),
              viewInsets: less(media.viewInsets),
            ),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}
