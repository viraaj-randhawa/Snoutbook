import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/widgets/large_text.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/snout_tokens.dart';
import '../../../core/widgets/announced.dart';
import '../../../core/widgets/busy.dart';
import '../../../data/auth/auth_repository.dart';
import '../application/auth_controller.dart';
import '../application/email_otp_signup.dart';
import '../application/signed_out.dart';

/// Shown right after a person opens their email sign-up link in the app (T11):
/// asks them to set a password inside Snoutbook instead of on the website.
class SetPasswordScreen extends ConsumerStatefulWidget {
  const SetPasswordScreen({super.key});

  @override
  ConsumerState<SetPasswordScreen> createState() => _SetPasswordScreenState();
}

class _SetPasswordScreenState extends ConsumerState<SetPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _password = TextEditingController();
  final _again = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _password.dispose();
    _again.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || _busy) return;
    final otp = ref.read(emailOtpAuthProvider);
    if (otp == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await otp.setPassword(_password.text);
      await ref.read(pendingPasswordProvider.notifier).set(false);
      // In the account sheet the next step takes this one's place.
      if (mounted && !ref.read(signingInPlaceProvider)) context.go('/');
    } on Object catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = switch (e) {
            AuthFailure(kind: AuthFailureKind.weakPassword) =>
              l10n.passwordTooEasy,
            AuthFailure(kind: AuthFailureKind.network) =>
              l10n.passwordNotSavedOffline,
            _ => l10n.passwordNotSaved,
          };
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.snout;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.passwordSetTitle)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: AppSpace.l),
                children: [
                  Text(
                    l10n.passwordSetNote,
                    style: theme.textTheme.bodyMedium?.copyWith(color: t.inkMuted),
                  ),
                  const SizedBox(height: AppSpace.l),
                  if (_error != null) ...[
                    Announced(Text(_error!, key: const Key('set-password-error'),
                        style: theme.textTheme.bodySmall?.copyWith(color: t.tomatoInk))),
                    const SizedBox(height: AppSpace.m),
                  ],
                  TextFormField(
                    key: const Key('set-password-field'),
                    controller: _password,
                    obscureText: true,
                    autofillHints: const [AutofillHints.newPassword],
                    decoration: InputDecoration(
                      labelText: l10n.commonPassword,
                      helperText: l10n.accountPasswordHelp,
                      helperMaxLines: 3,
                      errorMaxLines: 4,
                      border: const OutlineInputBorder(),
                    ),
                    validator: (v) => (v == null || v.length < 8)
                        ? l10n.accountPasswordTooShort
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    key: const Key('set-password-again'),
                    controller: _again,
                    obscureText: true,
                    autofillHints: const [AutofillHints.newPassword],
                    decoration: InputDecoration(
                      label: FieldWords(l10n.passwordConfirm),
                      errorMaxLines: 4,
                      border: const OutlineInputBorder(),
                    ),
                    validator: (v) => v != _password.text ? l10n.passwordsDiffer : null,
                    onFieldSubmitted: (_) => _submit(),
                  ),
                  const SizedBox(height: AppSpace.l),
                  AsyncButton.filled(
                    buttonKey: const Key('set-password-save'),
                    busy: _busy,
                    onPressed: _busy ? null : _submit,
                    style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                    child: Text(l10n.commonContinue),
                  ),
                  const SizedBox(height: AppSpace.s),
                  // The router keeps them on this page, after a restart too.
                  TextButton(
                    key: const Key('set-password-sign-out'),
                    onPressed: _busy
                        ? null
                        : () => unawaited(
                            ref.read(authControllerProvider.notifier).signOut()),
                    child: Text(l10n.commonSignOut),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
