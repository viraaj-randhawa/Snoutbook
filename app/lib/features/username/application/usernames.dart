import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/format/dates.dart';
import '../../../core/l10n/l10n.dart';
import '../../../data/users/username_repository.dart';
import '../../auth/application/auth_controller.dart';

/// Longest username, as `profiles_username_shape` allows.
const kMaxUsernameLength = 20;

/// The server's shape rules (username_problem() in migration
/// 20261215190000_usernames.sql), for an answer while typing. The server
/// decides; this only saves a round trip. Null when [raw] could be a username
/// (or nothing is typed yet).
String? usernameShapeHint(String raw) {
  final v = raw.trim();
  if (v.isEmpty) return null;
  if (v.runes.any((r) => r > 0x7f) || RegExp(r'[^A-Za-z0-9_.]').hasMatch(v)) {
    return l10n.usernameOnlyTheseCharacters;
  }
  if (!RegExp('^[A-Za-z]').hasMatch(v)) return l10n.usernameStartWithLetter;
  if (v.length < 3) return l10n.usernameTooShort;
  if (v.length > kMaxUsernameLength) return l10n.usernameTooLong(max: kMaxUsernameLength);
  if (v.contains('..')) return l10n.usernameTwoDots;
  if (v.endsWith('.')) return l10n.usernameEndsWithDot;
  return null;
}

/// A first guess at a username from someone's display name: lower case, a-z
/// and digits, spaces as "_". Empty when the name has too few of those (a
/// name in Gurmukhi or Devanagari, say). Never from the email: that would
/// put part of it in front of everyone.
String suggestUsername(String? displayName) {
  var s = (displayName ?? '')
      .trim()
      .toLowerCase()
      .replaceAll(RegExp(r'\s+'), '_')
      .replaceAll(RegExp('[^a-z0-9_.]'), '')
      .replaceAll(RegExp('[_.]{2,}'), '_')
      .replaceFirst(RegExp('^[^a-z]+'), '');
  if (s.length > kMaxUsernameLength) s = s.substring(0, kMaxUsernameLength);
  s = s.replaceFirst(RegExp(r'[_.]+$'), '');
  return s.length >= 3 && usernameShapeHint(s) == null ? s : '';
}

/// What to tell someone about a status from the server.
String usernameStatusText(UsernameStatus s, {DateTime? nextChange}) => switch (s) {
      UsernameStatus.available => l10n.usernameFree,
      UsernameStatus.yours || UsernameStatus.ok => l10n.usernameYours,
      UsernameStatus.taken => l10n.usernameTaken,
      UsernameStatus.invalid => l10n.usernameInvalid,
      UsernameStatus.reserved => l10n.usernameReserved,
      UsernameStatus.tooSoon => nextChange == null
          ? l10n.usernameTooSoon
          : l10n.usernameTooSoonUntil(date: shortDate(nextChange)),
      UsernameStatus.rateLimited => l10n.usernameRateLimited,
      UsernameStatus.unknown => l10n.usernameCheckFailed,
    };

/// The signed-in person's username. Null signed out, offline, or where
/// usernames don't exist (Firebase): then nothing about usernames shows.
final myUsernameProvider = FutureProvider.autoDispose<MyUsername?>((ref) async {
  final repo = ref.watch(usernameRepositoryProvider);
  final uid = ref.watch(currentUserProvider.select((u) => u?.uid));
  if (uid == null || !repo.supported) return null;
  try {
    return await repo.mine(uid);
  } on Object catch (e) {
    debugPrint('my username: $e');
    return null;
  }
});
