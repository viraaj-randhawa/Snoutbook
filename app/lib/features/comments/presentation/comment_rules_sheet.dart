import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/legal/legal_links.dart';
import '../../../core/theme/script_type.dart';
import '../../../core/theme/snout_tokens.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/heading.dart';
import '../../auth/application/auth_controller.dart';
import '../application/comments_controller.dart';
import '../../../core/widgets/spring_sheet.dart';
import '../../../core/widgets/notebook/pencil.dart';

/// Contact for problems with comments: the support address, as in the Terms of
/// Service and the App Store listing (App Store guideline 1.2 asks for
/// published contact details).
const kCommentsContactEmail = kSupportEmail;

/// Shows the comment rules before someone's first comment, and again once a
/// year ([kCommentRulesValidFor]), and returns whether they agreed. Asks per uid
/// on this device.
Future<bool> ensureCommentRulesAgreed(BuildContext context, WidgetRef ref) async {
  final user = ref.read(currentUserProvider);
  if (user == null) return false;
  final store = ref.read(commentRulesStoreProvider);
  final now = ref.read(clockProvider)();
  if (commentRulesStillAgreed(await store.agreedAt(user.uid), now)) return true;
  if (!context.mounted) return false;
  final agreed = await showSpringSheet<bool>(
        context: context,
        builder: (_, _) => const CommentRulesSheet(),
      ) ??
      false;
  if (agreed) await store.recordAgreement(user.uid, now);
  return agreed;
}

/// The comment rules (ADR-0021). Required by App Store guideline 1.2 for
/// user-generated content: people agree to terms before they post.
///
/// The dog-safety rule is not decoration: the app itself never tells anyone a
/// street dog is safe (Principle 2), and comments must not do it either.
class CommentRulesSheet extends StatelessWidget {
  const CommentRulesSheet({super.key});

  static List<String> get rules => [
    l10n.ruleCourteous,
    l10n.ruleNoAbuse,
    l10n.ruleNoDetails,
    l10n.ruleNoSafe,
    l10n.ruleReports,
    l10n.ruleHold,
  ];

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final body = text.bodyMedium?.copyWith(color: context.snout.inkMuted).lines(1.4);
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.85,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
              AppSpace.l, AppSpace.l, AppSpace.l, AppSpace.m),
          child: ReadApart(child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Heading(Text(l10n.rulesTitle, style: text.headlineMedium)),
              const SizedBox(height: AppSpace.m),
              for (final (i, rule) in rules.indexed)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpace.s),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // A small highlighter dot in a pencil ring (R9-10).
                      Padding(
                        padding: const EdgeInsets.only(top: 4, right: 10),
                        child: SizedBox.square(
                          key: Key('rule-bullet-$i'),
                          dimension: 12,
                          child: CustomPaint(
                            painter: PencilPainter(
                              seed: 'comment-rule-$i',
                              color: context.snout.ink,
                              width: 1.2,
                              passes: 1,
                              wobble: 0.08,
                              fill: context.snout.highlighter,
                            ),
                          ),
                        ),
                      ),
                      Expanded(child: Text(rule, style: body)),
                    ],
                  ),
                ),
              const SizedBox(height: AppSpace.xs),
              Text(l10n.rulesContact(email: kCommentsContactEmail),
                  style: body),
              const SizedBox(height: AppSpace.xs),
              Text(l10n.rulesAgain, style: body),
              const SizedBox(height: AppSpace.l),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(l10n.rulesAgree),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(l10n.commonNotNow),
              ),
            ],
          )),
        ),
      ),
    );
  }
}
