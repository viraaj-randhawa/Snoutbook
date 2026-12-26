// THROWAWAY (sb51): does the page scroll to the comment field when the keyboard comes?
import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;
import 'package:image_picker/image_picker.dart' show ImageSource;
import 'package:pawid/core/camera/camera_shot.dart'
    show kMaxDogPhotos, kMinDogPhotos;
import 'package:pawid/core/images/dog_vision.dart';
import 'package:pawid/core/images/image_pipeline.dart'
    show galleryPickProvider, imageCaptureProvider;
import 'package:pawid/core/widgets/key_photo_framer.dart' show FramedPhoto;
import 'package:pawid/data/ai_client/ai_client.dart'
    show PhotoKeptException, PhotoKeptReason;
import 'package:pawid/core/images/key_frame.dart';
import 'package:pawid/data/auth/app_user.dart';
import 'package:pawid/data/auth/auth_repository.dart';
import 'package:pawid/data/comments/comments_repository.dart';
import 'package:pawid/data/confirmations/scan_confirmation.dart';
import 'package:pawid/data/dogs/dog.dart';
import 'package:pawid/data/dogs/dog_repository.dart';
import 'package:pawid/data/supabase/refusal.dart';
import 'package:pawid/data/map/map_pin.dart';
import 'package:pawid/data/map/map_pin_repository.dart';
import 'package:pawid/data/users/user_repository.dart';
import 'package:pawid/data/users/username_repository.dart';
import 'package:pawid/features/auth/application/auth_controller.dart';
import 'package:pawid/features/dog_profile/application/identity_line.dart';
import 'package:pawid/features/dog_profile/application/swipe_hint.dart';
import 'package:pawid/core/theme/snout_tokens.dart';
import 'package:pawid/core/widgets/notebook/notebook_objects.dart';
import 'package:pawid/core/widgets/notebook/pencil.dart';
import 'package:pawid/core/theme/app_theme.dart';
import 'package:pawid/features/dog_profile/presentation/remove_dog.dart';
import 'package:pawid/features/dog_profile/presentation/dog_profile_screen.dart';
import 'package:pawid/features/dog_profile/presentation/photo_editor.dart';
import 'package:pawid/features/map/data/pin_cache.dart';
import 'package:pawid/features/my_dogs/presentation/my_dogs_screen.dart';

import 'fakes/fake_comments_repository.dart';
import 'fakes/fake_confirmation_repository.dart';
import 'fakes/fake_username_repository.dart';
import 'fakes/bad_names.dart';
import 'fakes/spoken.dart';

// F006-T6: identity-line composition units + registrant/visitor/not-found
// widget renders, all against fakes (ADR-0016).

Dog _dog({
  String id = 'd1',
  String name = 'Bruno',
  String sex = 'male',
  String ageBand = 'adult',
  String earNotch = 'yes',
  String collar = 'unsure',
  List<String> temperamentTags = const ['friendly'],
  String registeredBy = 'alice',
  String? notes,
  String status = 'active',
  DateTime? archivedAt,
}) =>
    Dog(
      id: id,
      name: name,
      status: status,
      archivedAt: archivedAt,
      sex: sex,
      ageBand: ageBand,
      earNotch: earNotch,
      collar: collar,
      temperamentTags: temperamentTags,
      registeredBy: registeredBy,
      notes: notes,
    );

class _FakeDogRepository implements DogRepository {
  _FakeDogRepository(this._dogs, [this.photos = const []]);
  final List<Dog> _dogs;
  final List<DogPhotoDoc> photos;
  final keyPhotos = <(String, String, KeyFrame)>[];

  @override
  // Like the real query: only active dogs.
  Stream<List<Dog>> watchDogs() =>
      Stream.value(_dogs.where((d) => !d.isArchived).toList());

  @override
  Future<String> registerDog(DogDraft draft,
          {required String registeredBy, PhotoSaved? onPhotoSaved}) async =>
      'new-id';

  /// Holds the dog's page while it loads.
  Completer<void>? getGate;

  @override
  Future<Dog?> getDog(String id) async {
    await getGate?.future;
    if (getFails) throw Exception('offline');
    for (final dog in _dogs) {
      if (dog.id == id) return dog;
    }
    return null;
  }

  @override
  Stream<List<DogPhotoDoc>> watchPhotos(String dogId) =>
      photoStream ?? Stream.value(photos);

  /// Stands in for the photo list when a test controls when it arrives.
  Stream<List<DogPhotoDoc>>? photoStream;

  bool getFails = false;

  /// What updateDetails throws, if anything.
  Object? updateFails;

  /// Every edit saved.
  final edits = <DogDetails>[];

  /// Holds a Save until the test lets it go.
  Completer<void>? updateGate;

  @override
  Future<void> updateDetails(String dogId, DogDetails details,
      {HomePlace? place}) async {
    await updateGate?.future;
    final fails = updateFails;
    if (fails != null) throw fails;
    edits.add(details);
  }

  @override
  Future<void> fixHome(String dogId, HomePlace? place,
      {String? areaLabel, String? city}) async {}

  /// Every photo write, in order (sb26): `add:n`, `key:id`, `delete:id`.
  final log = <String>[];
  final added = <List<Uint8List>>[];
  final addIds = <List<String>?>[];

  /// What deletePhoto throws, if anything (the service's 409 or a failure).
  Object? deleteFails;

  /// What addBodyPhotos throws, if anything.
  Object? addFails;

  /// Hold an upload or a removal until the test lets it go (sb31).
  Completer<void>? addGate;
  Completer<void>? deleteGate;

  /// How many photos each add says are held for a review.
  int addHeld = 0;

  @override
  Future<int> addBodyPhotos(String dogId, List<Uint8List> photos,
      {required String uploadedBy, List<String>? photoIds}) async {
    log.add('add:${photos.length}');
    added.add(photos);
    addIds.add(photoIds);
    await addGate?.future;
    final fails = addFails;
    if (fails != null) throw fails;
    return addHeld;
  }

  @override
  Future<void> deletePhoto(String dogId, String photoId) async {
    await deleteGate?.future;
    final fails = deleteFails;
    if (fails != null) throw fails;
    log.add('delete:$photoId');
  }

  @override
  Future<void> setKeyPhoto(String dogId,
      {required String photoId,
      required Uint8List photo,
      required KeyFrame frame}) async {
    log.add('key:$photoId');
    keyPhotos.add((dogId, photoId, frame));
  }
  @override
  Future<void> setPhotoFrame(String dogId,
      {required String photoId, required KeyFrame frame}) async {
    photoFrames.add((dogId, photoId, frame));
  }
  final photoFrames = <(String, String, KeyFrame)>[];
  final archived = <String>[];

  @override
  Future<void> archiveDog(String dogId) async => archived.add(dogId);
  final restored = <String>[];
  @override
  Future<void> restoreDog(String dogId) async => restored.add(dogId);
  final deleted = <String>[];

  /// Called as the delete starts (a list dropping the dog's row), and held
  /// until the test lets it go.
  VoidCallback? onDelete;
  Completer<void>? deleteDogGate;
  @override
  Future<bool> deleteDog(String dogId) async {
    deleted.add(dogId);
    onDelete?.call();
    await deleteDogGate?.future;
    return false;
  }
  @override
  Stream<List<Dog>> watchRemovedDogs(String uid) =>
      Stream.value(_dogs.where((d) => d.isArchived).toList());
  @override
  Stream<List<Dog>> watchMyDogs(String uid) => Stream.value(_dogs
      .where((d) => !d.isArchived && d.registeredBy == uid)
      .toList());
}

/// Whether the dog has a map pin; an error when that can't be read.
class _Pins implements MapPinRepository {
  _Pins(this.pin);
  final Future<MapPin?> Function() pin;

  @override
  Stream<MapPin?> watchPin(String dogId) => Stream.fromFuture(pin());

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError(invocation.memberName.toString());
}

class _NamedUserRepository implements UserRepository {
  _NamedUserRepository(this.names);
  final Map<String, String> names;

  @override
  Future<void> ensureProfile(AppUser user) async {}

  @override
  Future<String?> displayNameOf(String uid) async => names[uid];

  @override
  Future<void> updateDisplayName(String uid, String displayName) async {}
}

Widget _app(
  Dog? dog, {
  String? viewerUid,
  Map<String, String> names = const {},
  Map<String, String>? usernames,
  String route = 'd1',
  ThemeMode themeMode = ThemeMode.light,
  double textScale = 1.0,
  bool reduceMotion = false,
  _FakeDogRepository? repo,
  Widget? home,
  FakeDogVision? vision,
  Stream<Uint8List> Function(int limit)? galleryPick,
  Future<Uint8List?> Function(ImageSource)? capture,
  Future<Uint8List?> Function(DogPhotoDoc)? photoBytes,
  MapPinRepository? pins,
}) {
  return ProviderScope(
    overrides: [
      authRepositoryProvider.overrideWithValue(
        FakeAuthRepository(
          initialUser: viewerUid == null
              ? null
              : AppUser(uid: viewerUid, displayName: 'Viewer'),
        ),
      ),
      dogRepositoryProvider
          .overrideWithValue(repo ?? _FakeDogRepository([?dog])),
      dogVisionProvider.overrideWithValue(vision ?? FakeDogVision()),
      if (galleryPick != null) galleryPickProvider.overrideWithValue(galleryPick),
      if (capture != null) imageCaptureProvider.overrideWithValue(capture),
      if (photoBytes != null) photoBytesProvider.overrideWithValue(photoBytes),
      if (pins != null) mapPinRepositoryProvider.overrideWithValue(pins),
      userRepositoryProvider.overrideWithValue(_NamedUserRepository(names)),
      if (usernames != null)
        usernameRepositoryProvider
            .overrideWithValue(FakeUsernameRepository(names: usernames)),
      // The comments section at the bottom of the profile (F-016).
      commentsRepositoryProvider.overrideWithValue(FakeCommentsRepository()),
      confirmationRepositoryProvider
          .overrideWithValue(FakeConfirmationRepository()),
    ],
    child: MaterialApp(
      theme: buildLightTheme(),
      darkTheme: buildDarkTheme(),
      themeMode: themeMode,
      // Dynamic Type: the profile must hold at 1.5x without overflow.
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(
                textScaler: TextScaler.linear(textScale),
                disableAnimations: reduceMotion),
        child: child!,
      ),
      // The real app's router resolves auth before any screen; watching the
      // controller here stands in for that so `currentUserProvider` is settled.
      home: Consumer(
        builder: (context, ref, child) {
          ref.watch(authControllerProvider);
          return child!;
        },
        child: home ?? DogProfileScreen(dogId: route),
      ),
    ),
  );
}


Dog _winger() => Dog(
      id: 'd1', name: 'Winger', status: 'active', sex: 'male', ageBand: 'adult',
      earNotch: 'unsure', collar: 'unsure', temperamentTags: const [],
      registeredBy: 'alice', breedLabel: 'labrador-retriever', createdAt: DateTime(2026, 12, 26),
    );

void main() {
  const height = 874.0, keyboard = 336.0;
  final field = find.widgetWithText(TextField, 'Add a comment');

  /// Opens the page, scrolls to its end, taps the field. The inset then goes
  /// through [insets], one every [every] ms, the first after [delay] ms.
  Future<String> run(WidgetTester tester, List<double> insets,
      {int delay = 0, int every = 16, Future<void> Function()? before}) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(402, height)
      ..padding = const FakeViewPadding(top: 62, bottom: 34)
      ..viewInsets = FakeViewPadding.zero;
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(_app(_winger(), viewerUid: 'bob', names: const {'alice': 'Alice'}));
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump(const Duration(milliseconds: 100));
    }
    final list = find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down).hitTestable();
    await tester.scrollUntilVisible(field, 300, scrollable: list.last);
    await tester.pump(const Duration(milliseconds: 300));
    final advice = find.text('DON’T', skipOffstage: false).evaluate().isNotEmpty;
    await tester.tap(field);
    if (delay > 0) await tester.pump(Duration(milliseconds: delay));
    await before?.call();
    for (final inset in insets) {
      tester.view.viewInsets = FakeViewPadding(bottom: inset);
      if (every > 0) await tester.pump(Duration(milliseconds: every));
    }
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    final seen = field.hitTestable().evaluate().isNotEmpty;
    final bottom = seen ? tester.getRect(field.hitTestable().first).bottom : double.nan;
    final ok = seen && bottom <= height - keyboard;
    final focus = FocusManager.instance.primaryFocus?.context?.widget.runtimeType;
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(minutes: 2));
    tester.view.reset();
    return '${ok ? 'ok ' : 'RED'} bottom ${bottom.toStringAsFixed(0)}, advice there: $advice, focus $focus';
  }

  List<double> steps(int n) => [for (var i = 1; i <= n; i++) keyboard * i / n];

  testWidgets('keyboard', (tester) async {
    final cases = <String, Future<String> Function()>{
      for (final n in [1, 2, 5, 20])
        for (final delay in [0, 16, 50, 100, 150, 300, 20000])
          'in $n steps after $delay ms': () => run(tester, steps(n), delay: delay),
      for (final n in [2, 5]) 'in $n steps in one frame': () => run(tester, steps(n), every: 0),
      'up, away, up': () => run(tester, [...steps(5), 0, 0, ...steps(5)], delay: 300),
      'up, away, up in one frame': () => run(tester, [keyboard, 0, keyboard], every: 0, delay: 300),
      '300, then 336': () => run(tester, [300, 300, 300, 336], delay: 300, every: 100),
      'the keyboard says "no cursor" first': () => run(tester, steps(5), delay: 300, before: () async {
            tester.testTextInput.updateEditingValue(
                const TextEditingValue(selection: TextSelection.collapsed(offset: -1)));
            await tester.pump(const Duration(milliseconds: 100));
          }),
    };
    for (final MapEntry(:key, :value) in cases.entries) {
      debugPrint('KB $key: ${await value()}');
    }
  });
}
