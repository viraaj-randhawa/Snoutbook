import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/icons/phosphor_icons.dart';
import '../../../core/l10n/app_language.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/snout_tokens.dart';
import '../../../core/widgets/heading.dart';
import '../../../core/widgets/inset_group.dart';
import '../../../core/widgets/spring_sheet.dart';

/// The app's language: the phone's, or one picked here. Not there while the
/// app speaks only one.
class LanguageGroup extends ConsumerWidget {
  const LanguageGroup({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final languages = ref.watch(languagesProvider);
    if (languages.length < 2) return const SizedBox.shrink();
    final picked = ref.watch(languageChoiceProvider);
    return InsetGroup(
      seed: 'language',
      children: [
        InsetRow(
          key: const Key('settings-language'),
          label: l10n.languageLabel,
          detail: languages[picked] ?? l10n.languagePhone,
          onTap: () => unawaited(_pick(context, ref)),
        ),
      ],
    );
  }

  Future<void> _pick(BuildContext context, WidgetRef ref) async {
    final choice = ref.read(languageChoiceProvider.notifier);
    final picked = await showSpringSheet<(String?,)>(
      context: context,
      heightFactor: 0.6,
      builder: (context, scroll) => _Languages(scroll: scroll),
    );
    if (picked != null) await choice.pick(picked.$1);
  }
}

class _Languages extends ConsumerWidget {
  const _Languages({required this.scroll});

  final ScrollController scroll;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final languages = ref.watch(languagesProvider);
    final now = ref.watch(appLocaleProvider)?.languageCode;
    return ListView(
      controller: scroll,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
          child: Heading(Text(l10n.languageLabel,
              style: Theme.of(context).textTheme.headlineMedium)),
        ),
        for (final (code, name) in [
          (null, l10n.languagePhone),
          for (final e in languages.entries) (e.key, e.value),
        ])
          ListTile(
            key: Key('language-${code ?? 'phone'}'),
            title: Text(name),
            selected: code == now,
            trailing: code == now
                ? Icon(PhosphorIcons.check(), color: context.snout.greenInk)
                : null,
            onTap: () => Navigator.of(context).pop((code,)),
          ),
      ],
    );
  }
}
