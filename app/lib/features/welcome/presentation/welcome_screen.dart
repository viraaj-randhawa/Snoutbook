import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/icons/phosphor_icons.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/notebook_type.dart';
import '../../../core/theme/script_type.dart';
import '../../../core/theme/snout_tokens.dart';
import '../../../core/widgets/notebook/pencil.dart';
import '../../../data/push/push_repository.dart';
import '../application/intro_seen.dart';

/// One page of the intro.
typedef IntroPage = ({String stamp, String title, String body, String? meta});

/// The 4-page onboarding flow (M1 Option B, 2026-12-19).
/// The last page only shows where push works ([introPages]).
List<IntroPage> get kIntroPages => [
  (
    stamp: l10n.introNotebookStamp,
    title: l10n.introNotebookTitle,
    body: l10n.introNotebookBody,
    meta: null,
  ),
  (
    stamp: l10n.introScanStamp,
    title: l10n.introScanTitle,
    body: l10n.introScanBody,
    meta: null,
  ),
  (
    stamp: l10n.introExploreStamp,
    title: l10n.introExploreTitle,
    body: l10n.introExploreBody,
    meta: l10n.introExploreAge,
  ),
  (
    stamp: l10n.introUpdatesStamp,
    title: l10n.introUpdatesTitle,
    body: l10n.introUpdatesBody,
    meta: l10n.introUpdatesMeta,
  ),
];

/// The pages this phone gets. Android has no push yet (ADR-0049 § 6), so the
/// page that offers notifications is left out there.
List<IntroPage> introPages({required bool push}) =>
    push ? kIntroPages : kIntroPages.sublist(0, kIntroPages.length - 1);

/// The first-run intro (M1 Option B): 4 notebook pages shown once per install
/// at a signed-out launch. Notification permission is asked only here, when
/// tapping "Turn on notifications" on page 4 (never on Skip / Not now, and
/// nowhere else in the app).
class WelcomeScreen extends ConsumerStatefulWidget {
  const WelcomeScreen({super.key});

  @override
  ConsumerState<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends ConsumerState<WelcomeScreen> {
  final _pages = PageController();
  var _at = 0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  Future<void> _done({required bool askNotifications}) async {
    if (askNotifications) {
      try {
        final repo = ref.read(pushRepositoryProvider);
        if (repo != null && await repo.canAsk()) {
          await repo.requestPermission();
        }
      } on Object {
        // Best-effort: never block finishing onboarding.
      }
    }
    await ref.read(introSeenProvider.notifier).done();
    if (mounted) context.go('/');
  }

  Future<void> _next() async {
    final push = ref.read(pushRepositoryProvider) != null;
    if (_at == introPages(push: push).length - 1) {
      return _done(askNotifications: push);
    }
    if (MediaQuery.disableAnimationsOf(context)) {
      _pages.jumpToPage(_at + 1);
    } else {
      await _pages.nextPage(
          duration: const Duration(milliseconds: 280), curve: Curves.easeOut);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final t = context.snout;
    final push = ref.watch(pushRepositoryProvider) != null;
    final pages = introPages(push: push);
    final last = _at == pages.length - 1;
    final page = pages[_at];
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 8, 0),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${page.stamp} · ${_at + 1} / ${pages.length}',
                          style: theme.textTheme.labelSmall
                              ?.copyWith(color: t.inkMuted),
                        ),
                      ),
                      Visibility(
                        visible: !last,
                        maintainSize: true,
                        maintainAnimation: true,
                        maintainState: true,
                        child: TextButton(
                          key: const Key('intro-skip'),
                          onPressed: () => _done(askNotifications: false),
                          child: Text(l10n.introSkip),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: PageView(
                    controller: _pages,
                    onPageChanged: (i) => setState(() => _at = i),
                    children: [
                      for (var i = 0; i < pages.length; i++)
                        _IntroSlide(index: i, page: pages[i]),
                    ],
                  ),
                ),
                Semantics(
                  label: l10n.introPageSpoken(page: _at + 1, pages: pages.length),
                  excludeSemantics: true,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = 0; i < pages.length; i++)
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          width: i == _at ? 22 : 8,
                          height: 8,
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(999),
                            color: i == _at
                                ? t.ink
                                : t.inkMuted.withValues(alpha: 0.35),
                          ),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                      24, AppSpace.m, 24, last && push ? AppSpace.s : AppSpace.l),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      FilledButton(
                        key: const Key('intro-next'),
                        onPressed: _next,
                        style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(52)),
                        child: Text(!last
                            ? l10n.commonNext
                            : push
                                ? l10n.introTurnOn
                                : l10n.introLookAround),
                      ),
                      if (last && push)
                        TextButton(
                          key: const Key('intro-not-now'),
                          onPressed: () => _done(askNotifications: false),
                          style: TextButton.styleFrom(
                              minimumSize: const Size.fromHeight(44)),
                          child: Text(l10n.commonNotNow),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _IntroSlide extends StatelessWidget {
  const _IntroSlide({required this.index, required this.page});

  final int index;
  final IntroPage page;

  /// What the highest page, the last, needs with all its examples: the words,
  /// which grow with the phone's text size, and the room around them.
  static const _words = 304.0, _around = 216.0;

  /// The same for the words alone in another script, whose lines are taller
  /// and more: the picture gets smaller, so the title stays in sight.
  static const _scriptWords = 196.0, _scriptAround = 72.0, _least = 180.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final t = context.snout;
    final grown = MediaQuery.textScalerOf(context).scale(15) / 15;
    final whole = _around + _words * grown;
    Widget picture(double height) {
      final drawing = _Illustration(index: index, short: height < whole);
      if (scriptType == null) return drawing;
      return ConstrainedBox(
        constraints: BoxConstraints(
            maxHeight: math.max(_least, height - _scriptAround - _scriptWords * grown)),
        child: FittedBox(fit: BoxFit.scaleDown, child: drawing),
      );
    }

    return LayoutBuilder(builder: (context, box) => ListView(
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: AppSpace.m),
      children: [
        const SizedBox(height: AppSpace.s),
        Center(child: picture(box.maxHeight)),
        const SizedBox(height: AppSpace.l),
        Semantics(
          header: true,
          child: Text(page.title,
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineMedium),
        ),
        const SizedBox(height: AppSpace.s),
        Text(page.body,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(color: t.inkMuted)),
        if (page.meta != null) ...[
          const SizedBox(height: AppSpace.s),
          Text(
            page.meta!,
            textAlign: TextAlign.center,
            style: theme.textTheme.labelSmall?.copyWith(color: t.inkMuted),
          ),
        ],
      ],
    ));
  }
}

class _Illustration extends StatelessWidget {
  const _Illustration({required this.index, required this.short});

  final int index;

  /// The page is too short for the whole picture: an iPhone SE, or the window
  /// an iPad gives an iPhone app.
  final bool short;

  @override
  Widget build(BuildContext context) => switch (index) {
        // Drawings of a card: past 200 % their words no longer fit it.
        0 => MediaQuery.withClampedTextScaling(
            maxScaleFactor: 2, child: const _DogCardPreview()),
        1 => MediaQuery.withClampedTextScaling(
            maxScaleFactor: 2, child: const _ScanPreview()),
        2 => const _MapPreview(),
        _ => _DogUpdatesPreview(short: short),
      };
}

class _DogCardPreview extends StatelessWidget {
  const _DogCardPreview();

  @override
  Widget build(BuildContext context) {
    final t = context.snout;
    final text = Theme.of(context).textTheme;
    return Transform.rotate(
      angle: -0.025,
      child: PencilBorder(
        seed: 'intro-dog-card',
        shape: PencilShape.rect,
        color: t.ink,
        radius: 4,
        fill: t.raised,
        padding: const EdgeInsets.all(14),
        child: SizedBox(
          width: 264,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                height: 150,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: t.mount,
                  border: Border.all(color: t.rule),
                ),
                child: Stack(
                  children: [
                    Center(
                      child: Icon(PhosphorIcons.dog(),
                          size: 64, color: t.inkMuted),
                    ),
                    Positioned(
                      top: 8,
                      left: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 7, vertical: 2),
                        color: t.highlighter,
                        child: Text(l10n.introKey,
                            style: text.labelSmall
                                ?.copyWith(color: t.onHighlighter)),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(l10n.introDogBiscuit, style: text.headlineMedium),
                  Flexible(
                    child: Text(l10n.introEntryNumber,
                        style: text.labelSmall?.copyWith(color: t.inkMuted)),
                  ),
                ],
              ),
              Text(l10n.introPlace,
                  style: text.labelSmall?.copyWith(color: t.inkMuted)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  _MiniTag(l10n.introTagFriendly, color: t.mint),
                  _MiniTag(l10n.introTagEarNotch, color: t.paper),
                ],
              ),
              const SizedBox(height: 8),
              Text(l10n.introNote,
                  style: notebookNote(t)),
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniTag extends StatelessWidget {
  const _MiniTag(this.label, {required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final t = context.snout;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color,
        border: Border.all(color: t.ink),
        borderRadius: BorderRadius.circular(2),
      ),
      child: Text(label.toUpperCase(),
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
              fontSize: 10,
              // Dark ink on the colours, the page's own ink on paper.
              color: color == t.paper ? t.ink : t.onHighlighter)),
    );
  }
}

class _ScanPreview extends StatelessWidget {
  const _ScanPreview();

  @override
  Widget build(BuildContext context) {
    final t = context.snout;
    final text = Theme.of(context).textTheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 280,
          height: 230,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFF171B24),
            border: Border.all(color: t.ink, width: 1.5),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  decoration:
                      BoxDecoration(border: Border.all(color: t.camInk)),
                  child: Text(l10n.introNewEntry,
                      style: text.labelSmall
                          ?.copyWith(fontSize: 10, color: t.camInk)),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  border: Border.all(color: t.camInk),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration:
                          BoxDecoration(shape: BoxShape.circle, color: t.mint),
                    ),
                    const SizedBox(width: 6),
                    Text(l10n.introDogInFrame,
                        style: text.labelSmall
                            ?.copyWith(fontSize: 10, color: t.camInk)),
                  ],
                ),
              ),
              Icon(PhosphorIcons.dog(), size: 54, color: t.camInk),
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: t.camInk, width: 2.5),
                ),
              ),
            ],
          ),
        ),
        Transform.rotate(
          angle: 0.02,
          child: Container(
            width: 260,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: t.raised,
              border: Border.all(color: t.ink, width: 1.5),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l10n.introDogBiscuit, style: text.titleLarge),
                      Text(l10n.introAway,
                          style: text.labelSmall
                              ?.copyWith(fontSize: 10, color: t.inkMuted)),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: t.highlighter,
                    border: Border.all(color: t.ink),
                  ),
                  child: Text(l10n.introPick,
                      style: text.labelSmall
                          ?.copyWith(fontSize: 10, color: t.onHighlighter)),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _MapPreview extends StatelessWidget {
  const _MapPreview();

  @override
  Widget build(BuildContext context) {
    final t = context.snout;
    final text = Theme.of(context).textTheme;
    Widget pin(String name, {bool active = false}) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 38,
              height: 38,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: active ? t.highlighter : t.mount,
                border: Border.all(color: t.ink, width: 1.5),
                borderRadius: BorderRadius.circular(4),
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(name.characters.first,
                    style: text.headlineSmall
                        ?.copyWith(color: active ? t.onHighlighter : t.ink)),
              ),
            ),
            const SizedBox(height: 2),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
              decoration: BoxDecoration(
                color: t.raised,
                border: Border.all(color: t.ink),
              ),
              child: Text(name.toUpperCase(),
                  style: text.labelSmall?.copyWith(fontSize: 9)),
            ),
          ],
        );

    return PencilBorder(
      seed: 'intro-map',
      shape: PencilShape.rect,
      color: t.ink,
      radius: 4,
      fill: t.grid,
      child: SizedBox(
        width: 300,
        height: 220,
        child: Stack(
          children: [
            Positioned(
                left: 52, top: 64, child: pin(l10n.introDogBiscuit, active: true)),
            Positioned(right: 54, top: 38, child: pin(l10n.introDogMilo)),
            Positioned(left: 140, bottom: 28, child: pin(l10n.introDogKalu)),
          ],
        ),
      ),
    );
  }
}

class _DogUpdatesPreview extends StatelessWidget {
  const _DogUpdatesPreview({required this.short});

  /// Leaves out an example, so the words under the picture aren't cut off.
  final bool short;

  @override
  Widget build(BuildContext context) {
    final t = context.snout;
    final text = Theme.of(context).textTheme;
    Widget row(Color dot, String title, String body, String time) => Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: t.paper,
            border: Border.all(color: t.rule),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 5, right: 10),
                child: Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: dot,
                    border: Border.all(color: t.ink),
                  ),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: text.labelLarge),
                    const SizedBox(height: 2),
                    Text(body,
                        style: text.bodySmall?.copyWith(color: t.inkMuted)),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Text(time, style: text.labelSmall?.copyWith(color: t.inkMuted)),
            ],
          ),
        );

    return PencilBorder(
      seed: 'intro-updates',
      shape: PencilShape.rect,
      color: t.ink,
      radius: 4,
      fill: t.raised,
      padding: const EdgeInsets.all(14),
      child: SizedBox(
        width: 272,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.introWhatYouGet,
                style: text.labelSmall?.copyWith(color: t.inkMuted)),
            const SizedBox(height: 10),
            row(t.tomato, l10n.introPushNewTitle,
                l10n.introPushNewBody, l10n.introPushNewTime),
            if (!short) ...[
              const SizedBox(height: 8),
              row(t.mint, l10n.introPushNoteTitle,
                  l10n.introPushNoteBody, l10n.introPushNoteTime),
            ],
            const SizedBox(height: 8),
            row(t.highlighter, l10n.introPushWeekTitle,
                l10n.introPushWeekBody, l10n.introPushWeekTime),
          ],
        ),
      ),
    );
  }
}
