import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../core/l10n/l10n.dart';
import '../ai_client/ai_client.dart' show PhotoNotAllowedException;

/// A write the server refused on purpose, in words for the person (H3).
///
/// One map from Postgres error code to message for every screen that writes:
/// Add dog, Edit, photos, and pick and scan. A screen shows [message]; when
/// [refusalOf] gives null the failure was not a refusal (no connection, a
/// timeout, a server error) and the screen keeps its own "check your
/// connection" line, with the same tap as the retry.
@immutable
class Refusal {
  const Refusal(this.message, {this.retry = false});

  final String message;

  /// Whether the same tap, unchanged, can work later. False for a limit, a
  /// rule or a detail that has to change first.
  final bool retry;
}

/// A word the filter refuses, in what the person wrote about a dog.
String get kDogWordsMessage => l10n.refusedWords;

/// What [error] means to the person, or null if it is no refusal.
Refusal? refusalOf(Object error) {
  if (error is PhotoNotAllowedException) return Refusal(error.message);
  if (error is! sb.PostgrestException) return null;
  final m = error.message;
  switch (error.code) {
    case '42501':
      if (m.contains('sign in')) return _signedOut;
      // submit_pick: the scan's receipt expired or has no area.
      if (m.contains('no open scan')) {
        return Refusal(l10n.refusedScanGone);
      }
      return Refusal(l10n.refusedAccount);
    case 'PGRST301' || 'PGRST303':
      return _signedOut;
    case 'P0429':
      if (m.contains('too many photos')) {
        return Refusal(l10n.refusedPhotosFull);
      }
      if (m.contains('daily limit reached for dogs')) {
        return Refusal(l10n.refusedDogsDay);
      }
      return Refusal(l10n.refusedDay);
    case '23514':
      // tg_dog_words: the app checks the name and notes itself, not the place.
      if (m.contains('words not allowed')) return Refusal(kDogWordsMessage);
      // A check constraint: a name, note or place too long, or a dog no
      // longer active.
      return Refusal(l10n.refusedTooLong);
    case '23505':
      if (m.contains('dog exists')) {
        return Refusal(l10n.refusedDogExists);
      }
      return null;
    case '23503':
      if (m.contains('was not uploaded')) {
        return Refusal(l10n.refusedPhotoMissing, retry: true);
      }
      if (m.contains('no such dog')) {
        return Refusal(l10n.refusedDogGone);
      }
      return null;
  }
  return null;
}

Refusal get _signedOut => Refusal(l10n.refusedSignedOut);
