import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/l10n.dart';
import '../../../data/comments/report.dart';
import '../../../data/dogs/dog.dart';
import '../../auth/application/auth_controller.dart';
import '../application/comments_controller.dart';
import '../../../core/widgets/spring_sheet.dart';
import '../../../core/widgets/busy.dart';
import '../../auth/presentation/account_sheet.dart';
import '../../auth/application/signed_out.dart';

/// Asks why, sends the report with [send], then says whether it was sent.
/// Used for both comments and dog profiles.
Future<void> reportWithReason(
  BuildContext context,
  Future<bool> Function(ReportReason reason) send,
) async {
  final reason = await showSpringSheet<ReportReason>(
    context: context,
    // Scrollable and height-capped: six reasons do not fit a short screen, and
    // a reason nobody can reach is a report that never gets sent.
    builder: (sheetContext, _) => SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.7,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 6),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    l10n.reportWhy,
                    style: Theme.of(sheetContext).textTheme.titleMedium,
                  ),
                ),
              ),
              for (final reason in ReportReason.values)
                ListTile(
                  title: Text(reason.label),
                  onTap: () => Navigator.pop(sheetContext, reason),
                ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    ),
  );
  if (reason == null || !context.mounted) return;
  final ok =
      await whileBusy(context, () => send(reason), onTimeout: () => false);
  if (!context.mounted) return;
  // Never confirm a report that did not land: someone told it worked stops
  // trying.
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(
        ok
            ? l10n.reportThanks
            : l10n.reportFailed,
      ),
    ),
  );
}

enum _DogMenuAction { report }

/// The dog profile's app-bar menu: report this dog. Hidden from the person who
/// registered the dog and from signed-out viewers.
class ReportDogMenu extends ConsumerWidget {
  const ReportDogMenu({super.key, required this.dog});

  final Dog dog;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(currentUserProvider);
    final hidden = me == null
        ? !ref.watch(signedOutBrowsingProvider)
        : me.uid == dog.registeredBy;
    if (hidden) return const SizedBox.shrink();
    return PopupMenuButton<_DogMenuAction>(
      tooltip: l10n.commonMore,
      onSelected: (_) async {
        if (!await requireAccount(context, AccountNeed.reportDog) ||
            !context.mounted) {
          return;
        }
        await reportWithReason(
          context,
          (reason) => ref
              .read(commentsControllerProvider(dog.id))
              .reportDog(dog, reason),
        );
      },
      itemBuilder: (_) => [
        PopupMenuItem(
          value: _DogMenuAction.report,
          child: Text(l10n.reportDog),
        ),
      ],
    );
  }
}
