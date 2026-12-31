import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/env/app_env.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/legal/legal_links.dart';
import '../../../core/theme/snout_tokens.dart';
import '../../../core/widgets/inset_group.dart';
import '../../../core/widgets/large_title_scaffold.dart';
import '../../auth/application/auth_controller.dart';
import '../../confirmations/presentation/sightings_review.dart';
import '../../notifications/application/push_service.dart';
import '../../shell/application/policy_notice.dart';
import '../../shell/presentation/name_edit.dart';
import '../../shell/presentation/policy_notice_card.dart';
import '../../username/application/usernames.dart';
import '../../username/presentation/username_sheet.dart';
import '../../../data/auth/app_user.dart';
import '../../../data/users/username_repository.dart';
import 'about_page.dart';
import '../../../data/users/avatar_repository.dart';
import '../../avatar/presentation/avatar_sheet.dart';
import '../../auth/presentation/account_sheet.dart';
import '../../auth/application/signed_out.dart';
import 'language_row.dart';

/// SETTINGS (round 8, spec 3.8), pushed from the gear on You: an iOS inset
/// grouped list. Name · Notifications · Scans · About (every explanation the
/// old page carried, word for word, one page each) · Delete my account ·
/// Sign out · the version.
///
/// Both stores require account deletion to be reachable *inside* the app, not
/// only by emailing support (Play "Data deletion" policy; Apple Guideline
/// 5.1.1(v)). This screen is that route. Apple 5.1.1(i) wants the privacy
/// policy reachable in the app; the IT Rules 2021 want the Grievance Officer's
/// contact published: both are rows under About.
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _editingName = false;

  @override
  Widget build(BuildContext context) {
    final t = context.snout;
    final user = ref.watch(currentUserProvider);
    final policy = user != null && ref.watch(policyNoticeProvider);
    final visitor = user == null && ref.watch(signedOutBrowsingProvider);
    final avatars = user != null && ref.watch(avatarRepositoryProvider).supported;
    void about(AboutTopic topic) =>
        unawaited(context.push('/settings/about/${topic.slug}'));

    return LargeTitleScaffold(
      title: l10n.commonSettings,
      slivers: [
        SliverList.list(
          children: [
            // G4: a changed policy is this row, not a banner over the app.
            if (policy) const PolicyNoticeCard(),
            InsetGroup(
              seed: 'account',
              children: [
                if (visitor)
                  InsetRow(
                    key: const Key('settings-sign-up'),
                    label: l10n.settingsSignUp,
                    onTap: () => requireAccount(context, AccountNeed.everything),
                  )
                else ...[
                  if (avatars && !_editingName) AvatarRow(user: user),
                  if (_editingName && user != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
                    child: NameEditField(
                      user: user,
                      onClose: () => setState(() => _editingName = false),
                    ),
                  )
                else
                  InsetRow(
                    key: const Key('settings-name'),
                    label: l10n.settingsName,
                    detail: user?.name ?? l10n.settingsNameNotSet,
                    onTap: user == null
                        ? null
                        : () => setState(() => _editingName = true),
                  ),
                if (user != null &&
                    ref.watch(usernameRepositoryProvider).supported)
                  _UsernameRow(user: user),
                ],
              ],
            ),
            if (user != null) ...[
              // Android has no push yet: no row to switches that can't move.
              if (ref.watch(pushServiceProvider).available)
                InsetGroup(
                  seed: 'notifications',
                  children: [
                    InsetRow(
                      key: const Key('settings-notifications'),
                      label: l10n.settingsDogUpdates,
                      onTap: () =>
                          unawaited(context.push('/settings/notifications')),
                    ),
                  ],
                ),
              const InsetGroup(
                seed: 'sightings',
                padRows: true,
                children: [SightingsReviewRow()],
              ),
            ],
            const LanguageGroup(),
            InsetGroup(
              // The pencil line keeps its wobble in every language.
              seed: 'About',
              header: l10n.settingsAboutHeader,
              children: [
                InsetRow(
                  label: l10n.commonPrivacyPolicy,
                  onTap: () => openLink(context, ref, kPrivacyPolicyUrl,
                      fallback: kPrivacyPolicyUrl.toString()),
                ),
                InsetRow(
                  label: l10n.commonTermsOfService,
                  onTap: () => openLink(context, ref, kTermsUrl,
                      fallback: kTermsUrl.toString()),
                ),
                for (final topic in AboutTopic.values)
                  InsetRow(
                    key: Key('about-${topic.slug}'),
                    label: topic.title,
                    onTap: () => about(topic),
                  ),
                InsetRow(
                  label: l10n.settingsGrievanceContact,
                  detail: kGrievanceEmail,
                  detailBelow: true,
                  onTap: () => openLink(context, ref, kGrievanceMailUri,
                      fallback: l10n.settingsWriteTo(email: kGrievanceEmail)),
                ),
                InsetRow(
                  label: l10n.settingsContactSupport,
                  detail: kSupportEmail,
                  detailBelow: true,
                  onTap: () => openLink(context, ref, kSupportMailUri,
                      fallback: l10n.settingsWriteTo(email: kSupportEmail)),
                ),
              ],
            ),
            if (user != null)
              InsetGroup(
                seed: 'delete',
                children: [
                  InsetRow(
                    key: const Key('settings-delete'),
                    label: l10n.settingsDeleteAccount,
                    destructive: true,
                    onTap: () =>
                        unawaited(context.push('/settings/delete-account')),
                  ),
                ],
              ),
            if (!visitor)
            InsetGroup(
              seed: 'sign-out',
              children: [
                InsetRow(
                  key: const Key('settings-sign-out'),
                  label: l10n.commonSignOut,
                  caret: false,
                  onTap: () =>
                      ref.read(authControllerProvider.notifier).signOut(),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 22, 16, 40),
              child: Text(
                l10n.settingsVersion(version: kAppVersion),
                textAlign: TextAlign.center,
                style: Theme.of(context)
                    .textTheme
                    .labelSmall
                    ?.copyWith(color: t.inkMuted),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// "Pick one" only once it is known that there is none: picking changes the
/// one they have, and that can be done once in 30 days.
class _UsernameRow extends ConsumerWidget {
  const _UsernameRow({required this.user});

  final AppUser user;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final read = ref.watch(myUsernameProvider);
    final mine = read.value;
    return InsetRow(
      key: const Key('settings-username'),
      label: l10n.usernameLabel,
      detail: switch (mine) {
        MyUsername(:final username?) => '@$username',
        MyUsername() => l10n.settingsUsernamePickOne,
        null => read.isLoading ? null : l10n.settingsUsernameNotLoaded,
      },
      onTap: mine == null
          ? () => ref.invalidate(myUsernameProvider)
          : () => unawaited(
              showUsernameSheet(context, uid: user.uid, current: mine)),
    );
  }
}
