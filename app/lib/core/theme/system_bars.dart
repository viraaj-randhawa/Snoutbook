import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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
  @override
  void initState() {
    super.initState();
    if (_android) unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));
  }

  @override
  Widget build(BuildContext context) => _android
      ? AnnotatedRegion<SystemUiOverlayStyle>(
          value: systemBars(Theme.of(context).brightness), child: widget.child)
      : widget.child;
}
