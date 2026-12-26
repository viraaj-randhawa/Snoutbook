import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/icons/phosphor_icons.dart';
import '../../../core/theme/snout_tokens.dart';
import '../../../data/ai_client/ai_client.dart' show PhotoNotAllowedException;
import '../../../data/dogs/dog.dart';
import '../../../data/dogs/dog_repository.dart' show HomePlace;
import '../../../data/map/map_pin.dart';
import '../../../data/map/map_pin_repository.dart';
import '../../dog_profile/presentation/dog_profile_screen.dart'
    show dogByIdProvider;
import '../data/pin_cache.dart';
import '../data/place_namer.dart';
import 'location_picker.dart';
import 'map_share.dart';

/// The registrant's map controls on a dog's profile (ADR-0023 § 5–6,
/// ADR-0028).
///
/// The switch shows whether a pin exists; there is no stored flag. On asks
/// where the dog lives with the location picker (area and city, or a pin by
/// hand) and puts the pin there; a pet only after the warning sheet. It never
/// uses the phone's position unless the person taps "I'm with the dog now"
/// in the picker. Off deletes the pin at once. "Move the pin" asks again.
class DogMapRow extends ConsumerStatefulWidget {
  const DogMapRow({super.key, required this.dog});

  final Dog dog;

  @override
  ConsumerState<DogMapRow> createState() => _DogMapRowState();
}

class _DogMapRowState extends ConsumerState<DogMapRow> {
  bool _busy = false;

  Dog get _dog => widget.dog;

  /// Whether [action] went through.
  Future<bool> _run(Future<void> Function() action, {bool off = false}) async {
    // Read before the await: this page may be closed by its end.
    final map = ref.read(pinCacheProvider);
    final messenger = ScaffoldMessenger.maybeOf(context);
    final dogId = _dog.id;
    setState(() => _busy = true);
    try {
      await action();
      map.changed(dogId, off: off);
      return true;
    } on PhotoNotAllowedException catch (e) {
      messenger?.showSnackBar(SnackBar(content: Text(e.message)));
    } catch (_) {
      messenger?.showSnackBar(const SnackBar(
        content: Text('Sorry, that didn’t go through. Check your connection '
            'and try again.'),
      ));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    return false;
  }

  /// Takes the dog off the map. Its words must not say where it is then
  /// either: "Babar Road, Connaught Place" becomes "Connaught Place". A pet's
  /// words are the neighbourhood already.
  Future<void> _takeOff() async {
    // Read before the first await: the page may be closed long before the pin
    // is gone, and the words must change all the same.
    final dog = _dog;
    final app = ProviderScope.containerOf(context, listen: false);
    final messenger = ScaffoldMessenger.maybeOf(context);
    final pins = app.read(mapPinRepositoryProvider);
    final saved = (
      area: (dog.areaLabel ?? '').trim(),
      city: (dog.city ?? '').trim(),
    );
    // Asked for now, so that the words change right after the pin is gone.
    final wider = dog.kind == DogKind.pet
        ? Future.value(saved)
        : widerWords(app.read(placeNamerProvider),
            cell: app.read(dogPinProvider(dog.id)).value?.cell,
            area: dog.approxGeohash,
            words: saved);
    final off = await _run(() async {
      await pins.remove(dog.id);
      // No DELETE reaches the dog-filtered watch: read it again, or the
      // switch stays on.
      if (mounted) ref.invalidate(dogPinProvider(dog.id));
    }, off: true);
    if (!off) return;
    final words = await wider;
    if (words == saved) return;
    String text;
    try {
      await pins.setWords(dog.id, areaLabel: words.area, city: words.city);
      app.invalidate(dogByIdProvider(dog.id));
      text = words.area.isEmpty
          ? '${dog.name}’s place no longer has a name. You can give it one in '
              'Edit details.'
          : '${dog.name}’s place now reads “${placeText(words.area, words.city)}”. '
              'You can change that in Edit details.';
    } catch (_) {
      text = '${dog.name} is off the map, but their page still says '
          '“${saved.area}”. You can change that in Edit details.';
    }
    messenger?.showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _place({String? pinCell}) async {
    final picked = await pickMapHome(context, _dog, pinCell: pinCell);
    final cell = picked?.cell;
    if (picked == null || cell == null || !mounted) return;
    await _run(() => ref.read(mapPinRepositoryProvider).place(
          _dog,
          HomePlace(
            cell: cell,
            // The place shown before, saved unchanged: the person checked it.
            source: picked.source ?? _dog.homeSource ?? HomeSource.checked,
            placeSource: picked.placeSource,
          ),
          areaLabel: picked.areaLabel,
          city: picked.city,
        ));
  }

  Future<void> _toggle(bool on) async {
    if (!on) return _takeOff();
    if (_dog.kind == DogKind.pet && !await confirmPetOnMap(context)) return;
    await _place();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final t = context.snout;
    final kind = _dog.kind;
    final muted =
        theme.textTheme.bodySmall?.copyWith(color: t.inkMuted, height: 1.4);

    final header = Text('ON THE MAP',
        style: theme.textTheme.labelSmall?.copyWith(color: t.inkMuted));

    if (kind == null) {
      // Dogs registered before the map have no kind and so no pin (§ 4).
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          header,
          const SizedBox(height: 6),
          Text(
            'Say whether ${_dog.name} is a street dog or a pet in Edit '
            'details, and you can put them on the map.',
            style: muted,
          ),
        ],
      );
    }

    final pinAsync = ref.watch(dogPinProvider(_dog.id));
    final pin = pinAsync.value;
    final shown = pin != null && pin.isShownAt(DateTime.now());
    final loading = pinAsync.isLoading && !pinAsync.hasValue;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        header,
        const SizedBox(height: 6),
        MapShowToggle(
          kind: kind,
          value: shown,
          busy: _busy || loading,
          onChanged: _toggle,
          switchKey: const Key('dog-map-switch'),
        ),
        if (shown)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              key: const Key('map-move-pin'),
              onPressed: _busy ? null : () => _place(pinCell: pin.cell),
              icon: Icon(PhosphorIcons.mapPin()),
              label: const Text('Move the pin'),
            ),
          ),
      ],
    );
  }
}

/// Asks where [dog] lives, for its map pin: the full-screen map sheet,
/// started at the pin ([pinCell]) or at the dog's saved area. Null if the
/// person backs out.
Future<PickedLocation?> pickMapHome(BuildContext context, Dog dog,
    {String? pinCell}) {
  final kind = dog.kind!;
  String? start;
  if (pinCell != null && kind.isPinCell(pinCell)) {
    // An older, coarser pin starts at its centre and is saved at today's
    // precision.
    start = pinCellAt(pinCell);
  } else if (dog.homeSource != null && dog.approxGeohash != null) {
    // A place the person named (not an older phone fix): start the pin at
    // the middle of its area, for them to move.
    start = pinCellAt(dog.approxGeohash!);
  }
  return showPlaceSheet(
    context,
    kind: kind,
    dogName: dog.name,
    startCell: start,
    // Kept as it was, the place has no new source: the caller counts it as
    // checked.
    startArea: dog.areaLabel ?? '',
    startCity: dog.city ?? '',
  );
}
