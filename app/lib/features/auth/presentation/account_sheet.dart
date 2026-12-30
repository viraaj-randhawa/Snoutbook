import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/format/text_limits.dart';
import '../../../core/icons/phosphor_icons.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/motion/springs.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/snout_tokens.dart';
import '../../../core/widgets/announced.dart';
import '../../../core/widgets/busy.dart';
import '../../../core/widgets/heading.dart';
import '../../../data/auth/auth_repository.dart';
import '../../../data/users/age_confirmation_repository.dart';
import '../application/auth_controller.dart';
import '../application/claim_gate.dart';
import '../application/email_otp_signup.dart';
import '../application/signed_out.dart';
import 'age_gate_screen.dart';
import 'finishing_setup_screen.dart';
import 'set_password_screen.dart';
import 'sign_in_screen.dart' show AuthErrorCard, ConfirmEmailNote, resetAnswer;

/// Before anything that needs an account: true when the person may go on.
/// Signed out, a sheet over the page offers Apple, Google or email (and the
/// 18+ question), and the caller carries on where it was. [need] is the title:
/// "Create an account to scan a dog".
Future<bool> requireAccount(BuildContext context, AccountNeed need) async {
  final container = ProviderScope.containerOf(context, listen: false);
  // Without signed-out browsing the router lets nobody get this far.
  if (!container.read(signedOutBrowsingProvider)) return true;
  if (container.read(currentUserProvider) != null) return true;
  final inPlace = container.read(signingInPlaceProvider.notifier)..set(true);
  try {
    await showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => FractionallySizedBox(
        heightFactor: 0.92,
        child: AccountSheet(need: need),
      ),
    );
  } finally {
    container.read(authControllerProvider.notifier)
      ..cancelSignIn()
      ..clearError();
    // Signed in but closed before the 18+ answer: the router asks next.
    inPlace.set(false);
  }
  final user = container.read(currentUserProvider);
  if (user == null) return false;
  // Not before the old app's account has moved over (M30): the router shows
  // Finishing setup.
  if (container.read(claimGateProvider) != ClaimGate.settled) return false;
  if (container.read(pendingPasswordProvider)) return false;
  return container.read(ageConfirmedProvider(user.uid)).value == true;
}

/// What an account is asked for. A whole title each: "to scan a dog" does not
/// stand at the end in every language.
enum AccountNeed {
  scan,
  addDog,
  keepDogs,
  comment,
  reportDog,
  reportOrBlock,
  board,
  everything;

  String get createTitle => switch (this) {
        scan => l10n.accountCreateToScan,
        addDog => l10n.accountCreateToAddDog,
        keepDogs => l10n.accountCreateToKeepDogs,
        comment => l10n.accountCreateToComment,
        reportDog => l10n.accountCreateToReportDog,
        reportOrBlock => l10n.accountCreateToReportOrBlock,
        board => l10n.accountCreateToJoinBoard,
        everything => l10n.accountCreateToUseAll,
      };

  String get signInTitle => switch (this) {
        scan => l10n.accountSignInToScan,
        addDog => l10n.accountSignInToAddDog,
        keepDogs => l10n.accountSignInToSeeDogs,
        comment => l10n.accountSignInToComment,
        reportDog => l10n.accountSignInToReportDog,
        reportOrBlock => l10n.accountSignInToReportOrBlock,
        board => l10n.accountSignInToJoinBoard,
        everything => l10n.accountSignInToUseAll,
      };
}

class AccountSheet extends ConsumerStatefulWidget {
  const AccountSheet({super.key, required this.need});

  final AccountNeed need;

  @override
  ConsumerState<AccountSheet> createState() => _AccountSheetState();
}

class _AccountSheetState extends ConsumerState<AccountSheet> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _create = true;
  bool _closing = false;

  /// How many answers there were: each starts a new list, at its top.
  int _answers = 0;

  /// What "Forgot password?" answered.
  String? _note;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  /// All done: the sheet goes, whatever may have opened on top of it.
  void _close() {
    if (_closing) return;
    _closing = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final route = ModalRoute.of(context);
      if (route == null) return;
      final navigator = Navigator.of(context);
      route.isCurrent ? navigator.pop() : navigator.removeRoute(route);
    });
  }

  Future<void> _submit() async {
    final wrong = _formKey.currentState!.validateGranularly();
    if (wrong.isNotEmpty) {
      _showFirst(wrong);
      return;
    }
    setState(() => _note = null);
    final auth = ref.read(authControllerProvider.notifier);
    await (_create
        ? auth.createAccount(
            displayName: _name.text.trim(),
            email: _email.text,
            password: _password.text)
        : auth.signInWithEmail(_email.text, _password.text));
  }

  /// The button is in reach from any field, so the wrong one may be out of
  /// sight.
  void _showFirst(Set<FormFieldState<Object?>> wrong) {
    double top(FormFieldState<Object?> f) =>
        (f.context.findRenderObject()! as RenderBox)
            .localToGlobal(Offset.zero)
            .dy;
    final first = wrong.reduce((a, b) => top(a) <= top(b) ? a : b);
    // Once its message is there too.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!first.mounted) return;
      Scrollable.ensureVisible(first.context,
          duration: AppMotion.reduced(first.context)
              ? Duration.zero
              : const Duration(milliseconds: 200),
          curve: Curves.easeOut);
    });
  }

  Future<void> _reset() async {
    final email = _email.text.trim();
    if (!email.contains('@')) {
      setState(() => _note = l10n.accountEmailFirst);
      return;
    }
    Object? failed;
    try {
      await ref.read(authControllerProvider.notifier).sendPasswordReset(email);
    } catch (e) {
      // The same answer with or without an account: it must not say who has
      // one.
      failed = e;
    }
    if (!mounted) return;
    setState(() => _note = resetAnswer(failed));
  }

  @override
  Widget build(BuildContext context) {
    const waiting = Loading(child: Center(child: CircularProgressIndicator()));
    final user = ref.watch(currentUserProvider);
    if (user != null) {
      // The old app's account moves over before the 18+ answer is written
      // (M30).
      if (ref.watch(claimGateProvider) != ClaimGate.settled) {
        return const FinishingSetupScreen();
      }
      // The link in the mail was opened while the sheet is up.
      if (ref.watch(pendingPasswordProvider)) return const SetPasswordScreen();
      final age = ref.watch(ageConfirmedProvider(user.uid));
      if (age.value == true) {
        _close();
        return waiting;
      }
      return age.hasValue ? const AgeGateScreen() : waiting;
    }

    ref.listen(authControllerProvider, (_, next) {
      final e = next.error;
      if (e == null) return;
      setState(() {
        // The answer is told at the top, which typing has scrolled away.
        // Scrolling there isn't enough: the note's own height moves the list.
        _answers++;
        // An address waiting for its link: the next step is signing in.
        if (e is AuthFailure && e.kind == AuthFailureKind.confirmEmail) {
          _create = false;
        }
      });
    });
    final theme = Theme.of(context);
    final auth = ref.watch(authControllerProvider);
    final pending = ref.watch(signInPendingProvider);
    final busy = pending != null;
    final error = busy ? null : auth.error;
    final unconfirmed =
        error is AuthFailure && error.kind == AuthFailureKind.confirmEmail
            ? error.email
            : null;
    final controller = ref.read(authControllerProvider.notifier);
    String? emailRule(String? v) =>
        (v ?? '').contains('@') ? null : l10n.accountEmailRequired;

    // On top of the keyboard while that is up: a short phone can't show the
    // first field and a button below the last one together. Not where that
    // leaves no room for the field (an Android phone on its side).
    final typing = MediaQuery.viewInsetsOf(context).bottom > 0;
    const roomForBoth = 180.0;
    final submit = AsyncButton.filled(
      buttonKey: const Key('account-sheet-submit'),
      busy: pending == SignInMethod.create || pending == SignInMethod.email,
      onPressed: busy ? null : _submit,
      style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
      child: Text(_create ? l10n.accountCreate : l10n.accountSignIn),
    );
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, room) {
          final onKeyboard = typing && room.maxHeight >= roomForBoth;
          return Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  // Not a ListView: that drops the fields out of sight, and the
                  // form checks only those that are there.
                  child: SingleChildScrollView(
                    key: ValueKey(_answers),
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Heading(Text(
                            _create
                                ? widget.need.createTitle
                                : widget.need.signInTitle,
                            key: const Key('account-sheet-title'),
                            style: theme.textTheme.titleLarge)),
                        const SizedBox(height: AppSpace.m),
                        if (unconfirmed != null) ...[
                          ConfirmEmailNote(
                            email: unconfirmed,
                            onResend: () =>
                                controller.resendConfirmation(unconfirmed),
                          ),
                          const SizedBox(height: AppSpace.m),
                        ] else if (error != null) ...[
                          AuthErrorCard(error: error),
                          const SizedBox(height: AppSpace.m),
                        ],
                        if (!kIsWeb &&
                            defaultTargetPlatform == TargetPlatform.iOS) ...[
                          AsyncButton.filled(
                            busy: pending == SignInMethod.apple,
                            onPressed: busy ? null : controller.signInWithApple,
                            icon: Icon(PhosphorIcons.appleLogo(), size: 22),
                            style: FilledButton.styleFrom(
                              backgroundColor: Colors.black,
                              foregroundColor: Colors.white,
                              disabledBackgroundColor: Colors.black,
                              disabledForegroundColor: Colors.white,
                              minimumSize: const Size.fromHeight(52),
                              side: BorderSide.none,
                            ),
                            child: Text(l10n.accountWithApple),
                          ),
                          const SizedBox(height: AppSpace.s),
                        ],
                        AsyncButton.outlined(
                          busy: pending == SignInMethod.google,
                          onPressed: busy ? null : controller.signInWithGoogle,
                          style: OutlinedButton.styleFrom(
                              minimumSize: const Size.fromHeight(52)),
                          child: Text(l10n.accountWithGoogle),
                        ),
                        if (pending == SignInMethod.google)
                          TextButton(
                              onPressed: controller.cancelSignIn,
                              child: Text(l10n.commonCancel)),
                        const SizedBox(height: AppSpace.m),
                        if (_create) ...[
                          TextFormField(
                            key: const ValueKey('name'),
                            controller: _name,
                            inputFormatters: const [
                              RuneLimitFormatter(kMaxNameLength)
                            ],
                            textCapitalization: TextCapitalization.words,
                            onChanged: (_) => setState(() {}),
                            decoration: InputDecoration(
                                labelText: l10n.accountName,
                                counterText:
                                    runeCounterText(_name.text, kMaxNameLength)),
                            validator: (v) => (v ?? '').trim().isEmpty
                                ? l10n.accountNameRequired
                                : null,
                          ),
                          const SizedBox(height: 12),
                        ],
                        TextFormField(
                          key: const ValueKey('email'),
                          controller: _email,
                          keyboardType: TextInputType.emailAddress,
                          autofillHints: const [AutofillHints.email],
                          decoration: InputDecoration(labelText: l10n.accountEmail),
                          validator: emailRule,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          // Its own in each mode: "at least 8 characters" isn't
                          // for who is signing in.
                          key: ValueKey(_create ? 'new-password' : 'password'),
                          controller: _password,
                          obscureText: true,
                          decoration: InputDecoration(
                            labelText: l10n.commonPassword,
                            helperText: _create ? l10n.accountPasswordHelp : null,
                            helperMaxLines: 3,
                            errorMaxLines: 4,
                          ),
                          validator: (v) => (v ?? '').length < (_create ? 8 : 1)
                              ? (_create
                                  ? l10n.accountPasswordTooShort
                                  : l10n.accountPasswordRequired)
                              : null,
                          onFieldSubmitted: (_) => busy ? null : _submit(),
                        ),
                        const SizedBox(height: AppSpace.m),
                        if (!onKeyboard) submit,
                        if (_note != null) ...[
                          const SizedBox(height: AppSpace.s),
                          Text(_note!,
                              style: theme.textTheme.bodyMedium
                                  ?.copyWith(color: context.snout.inkMuted)),
                        ],
                        if (!_create)
                          AsyncButton.text(
                              onPressed: busy ? null : _reset,
                              child: Text(l10n.accountForgotPassword)),
                        TextButton(
                          key: const Key('account-sheet-mode'),
                          onPressed: busy
                              ? null
                              : () => setState(() => _create = !_create),
                          child: Text(_create
                              ? l10n.accountHaveOne
                              : l10n.accountMakeNew),
                        ),
                      ],
                    ),
                  ),
                ),
                if (onKeyboard)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 24, vertical: AppSpace.s),
                    // One line high, or it takes the room of the field.
                    child: MediaQuery.withClampedTextScaling(
                        maxScaleFactor: 1.6, child: submit),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
