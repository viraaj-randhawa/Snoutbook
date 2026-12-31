import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pawid/features/comments/application/comment_filter.dart';
import 'package:pawid/features/map/presentation/place_words_sheet.dart';

// F-016 word filter. The second group matters as much as the first: a filter
// that stops ordinary comments is worse than none.
void main() {
  group('blocks', () {
    for (final text in [
      'fuck off',
      'F U C K',
      'f.u.c.k this',
      'fuuuuuck',
      'motherfucker',
      'b1tch',
      'you bitch!',
      'what a retard',
      'faggggot',
      'kill yourself',
      'KYS',
      'Madarchod',
      'saala bhenchod',
      'chutiya hai ye',
      'gandu',
      'मादरचोद',
      'भोसड़ीके',
      'चूतिया',
    ]) {
      test(text, () => expect(commentIsBlocked(text), isTrue));
    }
  });

  group('allows', () {
    for (final text in [
      'Saw him near the tea stall this morning.',
      'Pakki baat, he was vaccinated last week.',
      'Nigam feeds her every evening.',
      'His family moved from Niger.',
      'Chhod do, he is fine.',
      'Bahut pyaara kutta hai.',
      'Fire retardant paint on the gate.',
      'A chink in the fence lets him through.',
      'Scunthorpe has dogs too.',
      'Classic assessment of a shy dog.',
      'He is 5 years old and loves biscuits!!!',
      'यह कुत्ता बहुत प्यारा है',
      '',
    ]) {
      test(text.isEmpty ? '(empty)' : text,
          () => expect(commentIsBlocked(text), isFalse));
    }
  });

  // The same cases run against the service's copy and the database's.
  group('shared cases', () {
    final cases = jsonDecode(
            File('../tools/fixtures/word_filter_cases.json').readAsStringSync())
        as Map<String, dynamic>;
    List<String> texts(String key) => (cases[key] as List).cast<String>();

    test('blocked', () {
      final all = [...texts('blocked'), ...texts('database_allows')];
      expect(all.where((t) => !commentIsBlocked(t)), isEmpty);
    });
    test('allowed', () {
      expect(texts('allowed').where(commentIsBlocked), isEmpty);
    });
    test('places', () {
      expect(texts('places_blocked').where((t) => !placeIsBlocked(t)), isEmpty);
      expect(texts('places_allowed').where(placeIsBlocked), isEmpty);
    });
  });

  test('the message does not repeat the word', () {
    expect(kFilteredCommentMessage, 'Your comment has words we don’t allow. '
        'Please change them and try again.');
  });
}
