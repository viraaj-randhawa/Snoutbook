// Throwaway: asks Apple through ios/Runner/Places.swift and takes pictures of
// the words on the place page. Public places only.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pawid/core/location/geohash.dart';
import 'package:pawid/core/location/place_trust.dart';
import 'package:pawid/core/theme/app_theme.dart';
import 'package:pawid/core/widgets/notebook/notebook_paper.dart';
import 'package:pawid/data/map/map_pin.dart';
import 'package:pawid/features/map/data/map_location.dart';
import 'package:pawid/features/map/data/place_search.dart';
import 'package:pawid/features/map/presentation/location_picker.dart';
import 'package:pawid/features/map/presentation/picker_map_view.dart' show LatLon;

class _NoLocation implements MapLocation {
  @override
  Future<MapAccess> access({required bool ask}) async => MapAccess.denied;
  @override
  Future<LatLon?> roughPosition() async => null;
  @override
  Future<PinFix> pinCell(DogKind kind) async =>
      const PinFix.problem(PinProblem.vague);
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('places', (tester) async {
    Future<void> settle(int ms) async {
      final end = DateTime.now().add(Duration(milliseconds: ms));
      while (DateTime.now().isBefore(end)) {
        await tester.pump(const Duration(milliseconds: 50));
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
    }

    Future<void> shot(String name, {int wait = 2500}) async {
      await settle(wait);
      // ignore: avoid_print
      print('SITE:SHOT $name');
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/site-SHOT_$name');
      for (var i = 0; i < 60 && !file.existsSync(); i++) {
        await settle(250);
      }
    }

    const search = PhonePlaceSearch();
    var right = 0;
    for (final (String q, double lat, double lon, double fromLat, double fromLon) in [
      ('Mandi House', 28.6257, 77.2342, 12.9756, 77.6066),
      ('Zzyx Qwrt Nagar', 28.6257, 77.2342, 28.6320, 77.2190),
      ('Mandi hose', 28.6257, 77.2342, 28.6320, 77.2190),
      ('Goa', 15.4900, 73.8200, 28.6257, 77.2342),
      ('Indiranagar, Bengaluru', 12.9784, 77.6408, 28.6257, 77.2342),
      ('Mandi House, Delhi', 28.6257, 77.2342, 12.9716, 77.5946),
      ('Koramangala', 12.9352, 77.6245, 0, 0),
      ('Salem', 11.6643, 78.1460, 0, 0),
      ('Khan Markt', 28.6005, 77.2270, 28.6257, 77.2342),
      ('Bengali Markat', 28.6293, 77.2320, 28.6129, 77.2295),
      ('Havelock', 12.0330, 92.9980, 28.6257, 77.2342),
      ('Koramangla', 12.9352, 77.6245, 28.6257, 77.2342),
    ]) {
      final clock = Stopwatch()..start();
      String said;
      try {
        final f = (await tester.runAsync(() async {
          try {
            return await search.find(q, near: fromLat == 0 ? null : (lat: fromLat, lon: fromLon));
          } catch (e) {
            // ignore: avoid_print
            print('PLACE $q: Error: $e');
            return null;
          }
        }));
        final at = f == null ? -1 : f.places.indexWhere((p) => placeMetres(p.at, (lat: lat, lon: lon)) < 2000);
        if (at == 0) right++;
        said = f == null ? 'failed' : 'right=${at + 1} near=${!f.nothingNear} ${[for (final p in f.places) '${p.name} [${p.address}] ${(p.metres ?? 0) ~/ 1000} km'].join(' | ')}';
      } catch (e) {
        said = 'threw $e';
      }
      // ignore: avoid_print
      print('PLACE $q (${clock.elapsedMilliseconds} ms): $said');
      // Apple allows an app about 50 requests a minute.
      await settle(8500);
    }
    // ignore: avoid_print
    print('PLACE first and right: $right');

    Future<void> open(double scale, {ThemeData? theme}) async {
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(ProviderScope(
        overrides: [mapLocationProvider.overrideWithValue(_NoLocation())],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme ?? buildLightTheme(),
          builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(scale)),
              child: child!),
          home: NotebookPaper(
            child: Scaffold(
              backgroundColor: Colors.transparent,
              body: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: LocationPicker(
                    kind: DogKind.street,
                    dogName: 'Moti',
                    initialCell: encodeGeohash(28.6262, 77.2325, precision: 8),
                    initialSource: PlaceSource.pinned,
                    initialAreaLabel: 'Connaught Place',
                    initialCity: 'New Delhi',
                    onChanged: (_) {},
                  ),
                ),
              ),
            ),
          ),
        ),
      ));
      await settle(800);
      await tester.tap(find.byKey(const Key('location-row')));
    }

    Future<void> look(String words) async {
      // A field that was used before opens its keyboard only on a tap.
      await tester.tap(find.byKey(const Key('place-search')));
      await settle(1200);
      await tester.enterText(find.byKey(const Key('place-search')), words);
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await settle(6000);
    }

    await settle(20000);
    await open(1);
    await settle(6000);
    await look('Khan Market');
    await shot('s1-list');
    await tester.tap(find.byKey(const Key('place-choice-0')));
    await shot('s2-chosen', wait: 7000);
    await look('Havelock');
    await shot('s3-nothing-near');
    await look('Zzyx Qwrt');
    await shot('s4-nothing');
    await open(3.1);
    await settle(6000);
    await look('Khan Market');
    await shot('s5-large-list');
    await open(1, theme: buildDarkTheme());
    await settle(6000);
    await look('Sector 18');
    await shot('s6-dark-list');
  }, timeout: const Timeout(Duration(minutes: 28)));
}
