import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/widgets/notebook/notebook_message.dart';

/// Shown when an email sign-in / sign-up link is expired or already used
/// (T11), or, with [offline], when it could not be checked.
class EmailLinkErrorScreen extends StatelessWidget {
  const EmailLinkErrorScreen({super.key, this.offline = false});

  final bool offline;

  @override
  Widget build(BuildContext context) {
    final signIn = TextButton(
      key: const Key('email-link-sign-in'),
      onPressed: () => context.go('/signin'),
      child: Text(l10n.linkGoToSignIn),
    );
    return Scaffold(
      appBar: AppBar(title: Text(offline ? l10n.linkNoConnection : l10n.linkExpired)),
      body: SingleChildScrollView(
        child: offline
            ? NotebookMessage(
                key: const Key('email-link-offline'),
                error: true,
                title: l10n.linkNotChecked,
                subtitle: l10n.linkNotCheckedNote,
                action: signIn,
              )
            : NotebookMessage(
                key: const Key('email-link-expired'),
                error: true,
                title: l10n.linkHasExpired,
                subtitle: l10n.linkHasExpiredNote,
                action: Column(
                  children: [
                    FilledButton(
                      key: const Key('email-link-resend'),
                      onPressed: () => unawaited(context.push('/signup')),
                      child: Text(l10n.linkSendNew),
                    ),
                    const SizedBox(height: 8),
                    signIn,
                  ],
                ),
              ),
      ),
    );
  }
}
