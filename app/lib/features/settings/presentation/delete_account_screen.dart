import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/snout_tokens.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/announced.dart';
import '../../../core/widgets/skeleton.dart';
// DeletionStep and its `label` copy live with the repository that defines the
// sequence, so the step names and their user-facing wording stay together.
import '../../../data/account/account_deletion_repository.dart';
import '../application/account_deletion_controller.dart';
import '../../../core/widgets/busy.dart';
import '../../../core/widgets/field_name.dart';

/// DELETE ACCOUNT (F014-T2). The explanation comes *before* the confirmation,
/// and it says plainly what survives: dogs keep their identities. That is
/// deliberate
/// ([Security § data deletion](../../../../docs/02-architecture/security.md#data-deletion)),
/// and a person deserves to know before they commit, not after.
class DeleteAccountScreen extends ConsumerStatefulWidget {
  const DeleteAccountScreen({super.key});

  @override
  ConsumerState<DeleteAccountScreen> createState() => _DeleteAccountScreenState();
}

class _DeleteAccountScreenState extends ConsumerState<DeleteAccountScreen> {
  final _confirm = TextEditingController();
  final _password = TextEditingController();

  /// Typing the word is the guard. A dialog with a red button is dismissed by
  /// reflex; typing DELETE cannot be.
  static const _phrase = 'DELETE';

  @override
  void initState() {
    super.initState();
    _confirm.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _confirm.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(accountDeletionControllerProvider);
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.deleteTitle)),
      body: switch (state) {
        DeletionRunning(:final step) => _Busy(message: step.label),
        DeletionDone() => _Busy(message: l10n.deleteDone),
        DeletionNeedsReauth() => _Reauth(
            password: _password,
            onConfirm: () => ref
                .read(accountDeletionControllerProvider.notifier)
                .reauthenticate(password: _password.text),
          ),
        _ => ListView(
            padding: const EdgeInsets.all(AppSpace.l),
            children: [
              Text(l10n.deleteNoUndo, style: text.titleMedium),
              const SizedBox(height: AppSpace.m),
              Text(l10n.deleteWhatGoes, style: text.labelLarge),
              const SizedBox(height: AppSpace.xs),
              _Bullets([
                l10n.deleteGoesSignIn,
                l10n.deleteGoesProfile,
                l10n.deleteGoesPins,
                l10n.deleteGoesComments,
                l10n.deleteGoesBoard,
                l10n.deleteGoesAnswers,
                l10n.deleteGoesApple,
              ]),
              const SizedBox(height: AppSpace.m),
              Text(l10n.deleteWhatStays, style: text.labelLarge),
              const SizedBox(height: AppSpace.xs),
              _Bullets([
                l10n.deleteStaysDogs,
                l10n.deleteStaysNoEdit,
                l10n.deleteStaysScans,
                l10n.deleteStaysReport,
              ]),
              const SizedBox(height: AppSpace.l),
              Text(l10n.deleteTypeToConfirm(word: _phrase), style: text.labelLarge),
              const SizedBox(height: AppSpace.xs),
              FieldName(l10n.deleteTypeToConfirm(word: _phrase), child: TextField(
                controller: _confirm,
                autocorrect: false,
                enableSuggestions: false,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(hintText: _phrase),
              )),
              if (state case DeletionFailed(:final message)) ...[
                const SizedBox(height: AppSpace.m),
                Announced(Text(message, style: text.bodyMedium?.copyWith(color: scheme.error))),
              ],
              const SizedBox(height: AppSpace.l),
              AsyncButton.filled(
                onPressed: _confirm.text.trim().toUpperCase() == _phrase
                    ? () => ref
                        .read(accountDeletionControllerProvider.notifier)
                        .deleteAccount()
                    : null,
                style: FilledButton.styleFrom(
                  backgroundColor: scheme.error,
                  foregroundColor: scheme.onError,
                ),
                child: Text(l10n.settingsDeleteAccount),
              ),
              const SizedBox(height: AppSpace.s),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(l10n.deleteKeep),
              ),
            ],
          ),
      },
    );
  }
}

class _Bullets extends StatelessWidget {
  const _Bullets(this.items);

  final List<String> items;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context)
        .textTheme
        .bodyMedium
        ?.copyWith(color: context.snout.inkMuted);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final item in items)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpace.xs),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('•  ', style: style),
                Expanded(child: Text(item, style: style)),
              ],
            ),
          ),
      ],
    );
  }
}

class _Busy extends StatelessWidget {
  const _Busy({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SkeletonBlock(width: 160, height: 18),
          const SizedBox(height: AppSpace.s),
          const SkeletonBlock(width: 220, height: 14),
          const SizedBox(height: AppSpace.m),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.l),
            child: Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}

/// Firebase refuses to delete an Auth record on a stale session. Everything
/// else is already deleted by the time this shows, so the copy must not imply
/// the user is starting over.
class _Reauth extends StatelessWidget {
  const _Reauth({required this.password, required this.onConfirm});

  final TextEditingController password;
  final Future<void> Function() onConfirm;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.all(AppSpace.l),
      children: [
        Text(l10n.deleteLastCheck, style: text.titleMedium),
        const SizedBox(height: AppSpace.s),
        Text(
          l10n.deleteLastCheckNote,
          style: text.bodyMedium?.copyWith(color: context.snout.inkMuted),
        ),
        const SizedBox(height: AppSpace.m),
        TextField(
          controller: password,
          obscureText: true,
          decoration: InputDecoration(
            labelText: l10n.commonPassword,
            helperText: l10n.deletePasswordHelp,
            helperMaxLines: 3,
          ),
        ),
        const SizedBox(height: AppSpace.m),
        AsyncButton.filled(
            onPressed: onConfirm, child: Text(l10n.deleteConfirm)),
      ],
    );
  }
}
