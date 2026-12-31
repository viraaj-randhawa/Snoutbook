import 'package:flutter/material.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/snout_tokens.dart';
import '../../../core/widgets/large_title_scaffold.dart';
import '../../../data/board/pack_board.dart' show levels;

/// The About pages under Settings (spec 3.8). The paragraphs are the ones the
/// old Settings page and pack board carried, word for word, now one topic a
/// page; only "below" became "in Settings" where the switch moved.
enum AboutTopic {
  map('map'),
  points('points'),
  photos('photos'),
  safety('safety');

  const AboutTopic(this.slug);

  final String slug;

  String get title => switch (this) {
        AboutTopic.map => l10n.aboutMapTitle,
        AboutTopic.points => l10n.aboutPointsTitle,
        AboutTopic.photos => l10n.aboutPhotosTitle,
        AboutTopic.safety => l10n.aboutSafetyTitle,
      };

  static AboutTopic? bySlug(String slug) {
    for (final t in values) {
      if (t.slug == slug) return t;
    }
    return null;
  }

  List<String> get paragraphs => switch (this) {
        AboutTopic.map => [
            l10n.aboutMapBody,
          ],
        AboutTopic.points => [
            l10n.aboutPointsBody,
            l10n.aboutPointsReset,
            l10n.aboutPointsDogBoard,
            l10n.aboutLevels(levels: [
              for (final l in levels) l10n.aboutLevelFrom(level: l.name, points: l.from),
            ].join(', ')),
          ],
        AboutTopic.photos => [
            l10n.aboutPhotosBody,
            // Vortex dropped the teaching switch on 2026-12-19.
            l10n.aboutPhotosPick,
          ],
        // KEPT ON PURPOSE when the "unvalidated AI" banner was removed for
        // release (2026-08-01): a *safety* notice about rabies and dogs that
        // bite when startled. Every fact in it stays true after launch, and it
        // answers Apple's and Google's health-and-safety review questions.
        AboutTopic.safety => [
            l10n.aboutSafetyBody,
          ],
      };
}

/// One About topic, by its slug (`/settings/about/:page`).
class AboutPage extends StatelessWidget {
  const AboutPage({super.key, required this.page});

  final String page;

  @override
  Widget build(BuildContext context) {
    final t = context.snout;
    final text = Theme.of(context).textTheme;
    final topic = AboutTopic.bySlug(page);
    return LargeTitleScaffold(
      title: topic?.title ?? l10n.aboutTitle,
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
          sliver: SliverList.list(
            children: [
              for (final p in topic?.paragraphs ?? [l10n.aboutNothing])
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Text(p, style: text.bodyLarge?.copyWith(color: t.ink)),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
