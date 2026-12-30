import 'package:flutter/material.dart';

import '../../../core/icons/phosphor_icons.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/script_type.dart';
import '../../../core/theme/snout_tokens.dart';
import '../../../core/widgets/toggle_row.dart';
import '../../../data/map/map_pin.dart';
import '../../../core/widgets/spring_sheet.dart';

/// How a dog's kind reads on screen.
String kindLabel(DogKind kind) =>
    kind == DogKind.street ? l10n.dogStreet : l10n.dogPet;

/// "Show on the map": the one map switch, on Add dog and on the dog's page.
/// A plain row with no line under it (round 8, R7): what the pin shows is
/// told once, in Settings, and before a pet goes on the map
/// ([confirmPetOnMap]).
class MapShowToggle extends StatelessWidget {
  const MapShowToggle({
    super.key,
    required this.kind,
    required this.value,
    required this.onChanged,
    this.busy = false,
    this.switchKey,
  });

  final DogKind kind;
  final bool value;
  final ValueChanged<bool>? onChanged;
  final bool busy;
  final Key? switchKey;

  @override
  Widget build(BuildContext context) => ToggleRow(
        label: l10n.mapShow,
        value: value,
        onChanged: onChanged,
        onText: l10n.mapShown,
        offText: l10n.mapHidden,
        busy: busy,
        switchKey: switchKey,
      );
}

/// The warning before a pet goes on the map (ADR-0023 § 5). True only if the
/// owner chose to show it.
Future<bool> confirmPetOnMap(BuildContext context) async {
  final yes = await showSpringSheet<bool>(
    context: context,
    builder: (sheetContext, _) {
      final theme = Theme.of(sheetContext);
      final t = sheetContext.snout;
      final body = theme.textTheme.bodyMedium?.lines(1.45);
      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(PhosphorIcons.warning(), color: t.redPencil, size: 22),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(l10n.mapPetTitle,
                        style: theme.textTheme.titleMedium),
                  ),
                ],
              ),
              const SizedBox(height: AppSpace.m),
              Text(
                l10n.mapPetText,
                style: body,
              ),
              const SizedBox(height: AppSpace.s),
              Text(
                l10n.mapPetOff,
                style: body,
              ),
              const SizedBox(height: AppSpace.l),
              FilledButton(
                onPressed: () => Navigator.pop(sheetContext, true),
                style:
                    FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                child: Text(l10n.mapPetShow),
              ),
              const SizedBox(height: 4),
              TextButton(
                onPressed: () => Navigator.pop(sheetContext, false),
                child: Text(l10n.mapPetKeepOff),
              ),
            ],
          ),
        ),
      );
    },
  );
  return yes ?? false;
}
