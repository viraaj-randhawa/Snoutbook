import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/format/text_limits.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/script_type.dart';
import '../../../core/theme/snout_tokens.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/announced.dart';
import '../../../core/widgets/heading.dart';
import '../application/auth_controller.dart';
import '../application/email_otp_signup.dart';
import '../../../data/auth/auth_repository.dart' show AuthFailure, AuthFailureKind;
import 'sign_in_screen.dart' show AuthErrorCard;
import '../../../core/widgets/busy.dart';

/// CREATE ACCOUNT (S-03, F-002). Name + email + password (≥ 8 chars,
/// security.md § authentication). On success the router's auth redirect lands
/// on HOME — no navigation code here.
class CreateAccountScreen extends ConsumerStatefulWidget {
  const CreateAccountScreen({super.key});

  @override
  ConsumerState<CreateAccountScreen> createState() =>
      _CreateAccountScreenState();
}

class _CreateAccountScreenState extends ConsumerState<CreateAccountScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  /// An error from before this screen opened (a sign-in attempt) is not
  /// this screen's to show (L17).
  bool _tried = false;
  bool _sent = false;
  bool _sendingOtp = false;
  String? _otpError;

  Future<void> _sendOtp() async {
    // "Resend link" is on the second screen, where the form is gone.
    if (_sendingOtp || (!_sent && !_formKey.currentState!.validate())) return;
    final otp = ref.read(emailOtpAuthProvider);
    if (otp == null) return;
    final email = _email.text.trim();
    setState(() {
      _sendingOtp = true;
      _otpError = null;
    });
    try {
      await otp.sendSignUpLink(email);
      await ref.read(pendingPasswordProvider.notifier).set(true);
      if (mounted) {
        setState(() {
          _sendingOtp = false;
          _sent = true;
        });
      }
    } on Object catch (e) {
      if (mounted) {
        setState(() {
          _sendingOtp = false;
          _otpError = switch (e) {
            // Only "Resend" knows a link went out just before.
            AuthFailure(kind: AuthFailureKind.tooSoon) => _sent
                ? l10n.signUpLinkTooSoon
                : l10n.signUpTooManyTries,
            _ => l10n.signUpLinkNotSent,
          };
        });
      }
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _tried = true);
    await ref.read(authControllerProvider.notifier).createAccount(
          displayName: _name.text.trim(),
          email: _email.text,
          password: _password.text,
        );
  }

  @override
  Widget build(BuildContext context) {
    // "Check your email" is told on the sign-in screen. Other failures stay
    // here, with what was typed, so it can be fixed and sent again (L17).
    ref.listen(authControllerProvider, (_, next) {
      final navigator = Navigator.of(context);
      final e = next.error;
      if (e is AuthFailure &&
          e.kind == AuthFailureKind.confirmEmail &&
          navigator.canPop()) {
        navigator.pop();
      }
    });
    final theme = Theme.of(context);
    final otp = ref.watch(emailOtpAuthProvider);
    if (otp != null) {
      return Scaffold(
        appBar: AppBar(title: Text(_sent ? l10n.signUpCheckEmail : l10n.accountCreate)),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: _sent
                  ? ListView(
                      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: AppSpace.l),
                      children: [
                        Heading(Text(l10n.signUpCheckEmail, style: theme.textTheme.headlineMedium)),
                        const SizedBox(height: AppSpace.s),
                        Text(
                          l10n.signUpLinkSent(email: _email.text.trim()),
                          style: theme.textTheme.bodyLarge?.copyWith(color: context.snout.inkMuted),
                        ),
                        const SizedBox(height: AppSpace.l),
                        if (_otpError != null) ...[
                          Announced(Text(_otpError!, style: theme.textTheme.bodySmall?.copyWith(color: context.snout.tomatoInk))),
                          const SizedBox(height: AppSpace.s),
                        ],
                        AsyncButton.filled(
                          buttonKey: const Key('otp-resend'),
                          busy: _sendingOtp,
                          onPressed: _sendingOtp ? null : _sendOtp,
                          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                          child: Text(l10n.signUpResend),
                        ),
                        TextButton(
                          key: const Key('otp-change-email'),
                          onPressed: _sendingOtp ? null : () => setState(() => _sent = false),
                          child: Text(l10n.signUpOtherEmail),
                        ),
                      ],
                    )
                  : Form(
                      key: _formKey,
                      child: ListView(
                        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: AppSpace.l),
                        children: [
                          Text(
                            l10n.signUpIntro,
                            style: theme.textTheme.bodyMedium?.copyWith(color: context.snout.inkMuted).lines(1.4),
                          ),
                          const SizedBox(height: AppSpace.l),
                          if (_otpError != null) ...[
                            Announced(Text(_otpError!, style: theme.textTheme.bodySmall?.copyWith(color: context.snout.tomatoInk))),
                            const SizedBox(height: AppSpace.m),
                          ],
                          TextFormField(
                            key: const Key('otp-email'),
                            controller: _email,
                            keyboardType: TextInputType.emailAddress,
                            autofillHints: const [AutofillHints.email],
                            decoration: InputDecoration(
                              labelText: l10n.accountEmail,
                              border: const OutlineInputBorder(),
                            ),
                            validator: (v) {
                              final email = v?.trim() ?? '';
                              if (email.isEmpty) return l10n.accountEmailRequired;
                              if (!email.contains('@')) return l10n.accountEmailInvalid;
                              return null;
                            },
                            onFieldSubmitted: (_) => _sendOtp(),
                          ),
                          const SizedBox(height: AppSpace.l),
                          AsyncButton.filled(
                            buttonKey: const Key('otp-send'),
                            busy: _sendingOtp,
                            onPressed: _sendingOtp ? null : _sendOtp,
                            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                            child: Text(l10n.signUpSendLink),
                          ),
                        ],
                      ),
                    ),
            ),
          ),
        ),
      );
    }
    final auth = ref.watch(authControllerProvider);
    final pending = ref.watch(signInPendingProvider);
    final busy = auth.isLoading || pending != null;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.accountCreate)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.symmetric(
                    horizontal: 32, vertical: AppSpace.l),
                children: [
                  Text(
                    l10n.signUpNameNote,
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(color: context.snout.inkMuted).lines(1.4),
                  ),
                  const SizedBox(height: AppSpace.l),
                  if (_tried && auth.hasError) ...[
                    AuthErrorCard(error: auth.error),
                    const SizedBox(height: AppSpace.m),
                  ],
                  TextFormField(
                    controller: _name,
                    textCapitalization: TextCapitalization.words,
                    inputFormatters: const [RuneLimitFormatter(kMaxNameLength)],
                    autofillHints: const [AutofillHints.name],
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      labelText: l10n.accountName,
                      border: const OutlineInputBorder(),
                      counterText: runeCounterText(_name.text, kMaxNameLength),
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? l10n.accountNameRequired
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    autofillHints: const [AutofillHints.email],
                    decoration: InputDecoration(
                      labelText: l10n.accountEmail,
                      border: const OutlineInputBorder(),
                    ),
                    validator: (v) {
                      final email = v?.trim() ?? '';
                      if (email.isEmpty) return l10n.accountEmailRequired;
                      if (!email.contains('@')) {
                        return l10n.accountEmailInvalid;
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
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
                    onFieldSubmitted: (_) => busy ? null : _submit(),
                  ),
                  const SizedBox(height: AppSpace.l),
                  AsyncButton.filled(
                    busy: pending == SignInMethod.create,
                    onPressed: busy ? null : _submit,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                    ),
                    child: Text(l10n.accountCreate),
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
