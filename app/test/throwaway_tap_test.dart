// THROWAWAY (sb51): Phone.tap on the real celebration page in an iPad's window.
import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image/image.dart' as img;
import 'package:pawid/core/theme/app_theme.dart';
import 'package:pawid/core/theme/notebook_type.dart';
import 'package:pawid/core/theme/snout_tokens.dart';
import 'package:pawid/data/auth/app_user.dart';
import 'package:pawid/data/auth/auth_repository.dart';
import 'package:pawid/data/board/board_repository.dart';
import 'package:pawid/data/board/pack_board.dart';
import 'package:pawid/features/register/presentation/celebration.dart';

import '../integration_test/sim/phone.dart';
import 'fakes/fake_board_repository.dart';

const _week = '2026-W47';
BoardRow _r(String uid, String name) => BoardRow(
    uid: uid, score: Score(points: 10, weekKey: _week, weekPoints: 10, name: name));
final _all = [_r('farah', 'Farah'), _r('me', 'Meera')];

/// The standings after [ms]; my points are in them from [mineAt] on.
class _Board extends FakeBoardRepository {
  _Board(this.ms, {this.mineAt = 0}) : super(rows: _all);
  final int ms, mineAt;
  bool counted = false;
  final score = StreamController<Score?>();

  @override
  Stream<Score?> watchScore(String uid) => score.stream;

  @override
  Future<List<BoardRow>> top(BoardPeriod period, BoardMetric metric, {required String week}) async {
    final now = [for (final r in _all) if (r.uid != 'me' || counted || mineAt == 0) r];
    await Future<void>.delayed(Duration(milliseconds: ms));
    return ms < 0 ? const [] : now;
  }
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    GoogleFonts.config.allowRuntimeFetching = false;
    notebookNote(buildLightTheme().extension<SnoutTokens>()!);
    await GoogleFonts.pendingFonts();
  });

  final open = find.byKey(const Key('celebration-open'));
  final rank = find.byKey(const Key('celebration-rank'), skipOffstage: false);

  Future<(Phone, List<String>)> show(WidgetTester tester, _Board board) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(375, 667)
      ..padding = const FakeViewPadding(top: 21, bottom: 26);
    addTearDown(tester.view.reset);
    final taps = <String>[];
    await tester.pumpWidget(ProviderScope(
      overrides: [
        authRepositoryProvider.overrideWithValue(
            FakeAuthRepository(initialUser: const AppUser(uid: 'me', displayName: 'Meera'))),
        boardRepositoryProvider.overrideWithValue(board),
      ],
      child: MaterialApp(
        theme: buildLightTheme(),
        home: CelebrationScreen(
          dogId: 'pepper1', dogName: 'Pepper',
          keyPhoto: Uint8List.fromList(img.encodeJpg(img.Image(width: 40, height: 30))),
          now: () => DateTime.utc(2026, 11, 21, 6, 30),
          onOpenDog: () => taps.add('open'), onAddAnother: () => taps.add('another'), onDone: () => taps.add('done'),
        ),
      ),
    ));
    await tester.pump();
    return (Phone(tester, const {}), taps);
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  }

  // 0 to 1.5 s in steps shorter than a look, and never (-1).
  final times = [-1, for (var ms = 0; ms <= 1500; ms += 50) ms];

  testWidgets('NEW: the button is tapped whenever the standings come', (tester) async {
    for (final ms in times) {
      final (p, taps) = await show(tester, _Board(ms));
      await p.tap(open, below: true, seconds: 5);
      expect(taps, ['open'], reason: '$ms ms');
      debugPrint('NEW $ms ms: ok, standings there: ${rank.evaluate().isNotEmpty}');
      await close(tester);
    }
  });

  testWidgets('MAIN: down, then tap', (tester) async {
    final red = <int>[];
    for (final ms in times) {
      final (p, taps) = await show(tester, _Board(ms));
      try {
        await p.down(open);
        await p.tap(open, seconds: 2);
        expect(taps, ['open']);
      } on TestFailure {
        red.add(ms);
      }
      await close(tester);
    }
    debugPrint('MAIN red at: $red ms');
    expect(red, isNotEmpty);
  });

  testWidgets('APP: the points are counted 1 s after the page opened', (tester) async {
    final board = _Board(100, mineAt: 1000);
    await show(tester, board);
    await tester.pump(const Duration(seconds: 1));
    board.counted = true;
    board.score.add(_all.last.score);
    for (var i = 0; i < 50; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    debugPrint('APP the page says 40 TO SNIFFER: ${find.text('40 TO SNIFFER', skipOffstage: false).evaluate().isNotEmpty}, standings there: ${rank.evaluate().isNotEmpty}');
    expect(rank, findsOneWidget);
    await close(tester);
  });
}
