import 'package:flutter/services.dart' show PlatformException;

import '../l10n/l10n.dart';

/// Why the camera or the photo library gave no photo, in words for the
/// person. Every place that opens either one says this rather than nothing.
String pickFailedText(Object error) => switch (error) {
      PlatformException(code: 'camera_access_denied') =>
        l10n.pickNoCamera,
      PlatformException(code: 'photo_access_denied') =>
        l10n.pickNoPhotos,
      _ => l10n.pickFailed,
    };
