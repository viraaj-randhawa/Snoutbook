import 'dart:ui' show Locale;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geocoding/geocoding.dart';

import '../../../core/format/text_limits.dart';
import '../../../core/location/geohash.dart';

/// The words shown for a place: "Mandi House" and "New Delhi".
typedef PlaceWords = ({String area, String city});

/// What a place is called, twice.
@immutable
class PlaceName {
  const PlaceName({
    required this.spot,
    required this.district,
    required this.city,
    this.piece,
  });

  /// What somebody standing there says: "Mandi House", "Babar Road, Connaught
  /// Place".
  final String spot;

  /// Only the neighbourhood: "Koramangala".
  final String district;

  /// The town, '' when there is none.
  final String city;

  /// The small piece of the neighbourhood, "Block 5", when that is neither of
  /// the two. The app called every place by it until December 2026.
  final String? piece;

  /// The words to show. Only a street dog that is on the map is named by its
  /// [exact] spot, which its pin shows anyway. A pet may live in somebody's
  /// home, and a dog kept off the map must not be found by its words.
  PlaceWords words({required bool exact}) {
    final area = exact ? spot : district;
    return area.isEmpty || area == city
        ? (area: city, city: '')
        : (area: area, city: city);
  }

  /// Whether the app, today's or an older one, would call the place [area].
  bool isCalled(String area) =>
      [spot, district, ?piece].any((n) => _bare(n) == _bare(area));

  @override
  bool operator ==(Object other) =>
      other is PlaceName &&
      other.spot == spot &&
      other.district == district &&
      other.city == city &&
      other.piece == piece;

  @override
  int get hashCode => Object.hash(spot, district, city, piece);

  @override
  String toString() => 'PlaceName($spot; $district; $city)';
}

/// Names a point ("Mandi House", "New Delhi") with the phone's own geocoder
/// (Apple's CLGeocoder, Android's Geocoder), like the place search in reverse:
/// free, no key, and nothing of ours is stored. The point goes to Apple or
/// Google as any Maps lookup would, and stays on the phone otherwise
/// (ADR-0047). Used for the location row's words and the conflict question.
abstract class PlaceNamer {
  /// The name of the place at [lat]/[lon], or null when there is none or
  /// the lookup failed.
  Future<PlaceName?> nameOf(double lat, double lon);
}

class PhonePlaceNamer implements PlaceNamer {
  PhonePlaceNamer();

  /// ios/Runner/Places.swift: the geocoding package leaves out the landmarks.
  /// Android has only the search there (MainActivity.kt).
  static const channel = MethodChannel('snoutbook/places');

  Geocoding? _geocoding;

  static const _timeout = Duration(seconds: 8);

  @override
  Future<PlaceName?> nameOf(double lat, double lon) async {
    // The middle of the pin's cell: a saved pin asked for later gets the same
    // answer.
    final cell = decodeGeohash(encodeGeohash(lat, lon, precision: kPinPrecision));
    lat = cell.centreLatitude;
    lon = cell.centreLongitude;
    try {
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
        final parts = await channel.invokeMapMethod<String, Object?>(
            'placeParts', {'lat': lat, 'lon': lon}).timeout(_timeout);
        return parts == null ? null : placeNameOfParts(parts);
      }
      // In English on every phone, as on the iPhone: everybody reads the
      // words this phone saves.
      final marks = await (_geocoding ??=
              Geocoding(locale: const Locale('en', 'IN')))
          .placemarkFromCoordinates(lat, lon)
          .timeout(_timeout);
      for (final m in marks) {
        final name = placeNameOf(
          street: m.thoroughfare,
          subLocality: m.subLocality,
          locality: m.locality,
          subAdministrativeArea: m.subAdministrativeArea,
          administrativeArea: m.administrativeArea,
        );
        if (name != null) return name;
      }
    } catch (_) {
      // Offline, rate-limited or nothing there: the row asks instead.
    }
    return null;
  }
}

/// The words a saved place gets when its exact spot may no longer be named:
/// the dog became a pet, or is off the map. Always the neighbourhood of its
/// pin's [cell], in place of a person's words too: they may name the spot as
/// well, and nobody can tell them from the phone's for sure (another phone, a
/// slow answer or another day gives other names).
///
/// With no [cell], the town the dog's ~5 km [area] is in. The saved town is
/// not used: a place that was searched for has all the typed text after the
/// first comma there ("Rose Villa, Babar Road, New Delhi"). With no answer no
/// words are left.
Future<PlaceWords> widerWords(PlaceNamer namer,
    {required String? cell,
    required String? area,
    required PlaceWords words}) async {
  if (words.area.isEmpty) return words;
  final where = cell ?? area;
  if (where == null) return (area: '', city: '');
  final at = decodeGeohash(where);
  final name = await namer.nameOf(at.centreLatitude, at.centreLongitude);
  if (name == null) return (area: '', city: '');
  return cell == null ? (area: name.city, city: '') : name.words(exact: false);
}

/// [placeNameOf] for what ios/Runner/Places.swift answers.
PlaceName? placeNameOfParts(Map<String, Object?> parts) => placeNameOf(
      landmarks: [
        for (final l in parts['landmarks'] as List? ?? const [])
          if (l is String) l,
      ],
      stops: [
        for (final s in parts['stops'] as List? ?? const [])
          if (s is String) s,
      ],
      sights: [
        for (final s in parts['sights'] as List? ?? const [])
          if (s is String) s,
      ],
      address: parts['address'] as String?,
      street: parts['street'] as String?,
      subLocality: parts['subLocality'] as String?,
      locality: parts['locality'] as String?,
      subAdministrativeArea: parts['subAdministrativeArea'] as String?,
      administrativeArea: parts['administrativeArea'] as String?,
    );

/// "Babar Road", "FC Road", "Leela Roy Sarani". What Apple calls a street is
/// often a building or a shop ("Wing 1", "Soni House"), and that is no word
/// for a place.
final _road = RegExp(
    r'\b(road|rd|marg|street|st|lane|sarani|salai|avenue|ave|path|veedhi|gali|'
    r'bazar|bazaar|chowk|circle|cross|main|highway|flyover|rasta)\b',
    caseSensitive: false);

/// Too big to say where a dog is: "Tiswadi Island", "Mumbai Port".
final _tooBig = RegExp(r'\b(islands?|archipelago|port|peninsula)\b',
    caseSensitive: false);

/// The name of a metro or railway station, not of a bus or police station, nor
/// a stop called just "Metro Station".
final _station = RegExp(r'^(.+?)\s*(?:\b(?:metro|railway)\b)?\s*\bstation$',
    caseSensitive: false);
final _otherStation = RegExp(
    r'/|\b(bus|police|petrol|gas|fire|filling|charging|power|taxi|auto)\b',
    caseSensitive: false);
final _noName = RegExp(
    r'^(the|main|new|old|city|local|metro|railway|train|rail|subway|\s)*$',
    caseSensitive: false);

/// What a neighbourhood is not called: a street ("MG Road", but "Park Street
/// Area" is one), or anything after a house number ("12 MG Road", "B-12 Rose
/// Villa").
final _streetLine = RegExp(
    r'^([a-z]{1,2}[- ]?)?\d|\b(road|rd|marg|street|st|lane|sarani|salai|gali|'
    r'avenue|ave|highway|flyover)$',
    caseSensitive: false);

String? _clean(String? s) {
  final t = s?.trim();
  return t == null || t.isEmpty ? null : t;
}

/// [s] without spaces and signs, to see whether two names are the same.
String _bare(String s) =>
    s.toLowerCase().replaceAll(RegExp(r'[^\p{L}\p{M}\p{N}]', unicode: true), '');

/// "Khan Market" and "khan-market".
bool sameName(String a, String b) => _bare(a) == _bare(b);

/// Whether one of the two names holds the other.
bool _alike(String a, String b) {
  final x = _bare(a), y = _bare(b);
  return x.isNotEmpty && y.isNotEmpty && (x.contains(y) || y.contains(x));
}

/// "[fine], [wide]", said once when one of them holds the other. Too long to
/// save, it is only [fine], or only [wide].
String? _join(String? fine, String? wide) {
  if (fine == null || wide == null) return fine ?? wide;
  if (_alike(fine, wide)) return fine.length >= wide.length ? fine : wide;
  final both = '$fine, $wide';
  if (runeLength(both) <= kMaxPlaceLength) return both;
  return runeLength(fine) <= kMaxPlaceLength ? fine : wide;
}

/// The neighbourhood in a whole address: its last part before the town
/// ("371, KHB Colony, 5th Cross Road, Block 5, Koramangala, Bengaluru, 560095,
/// …" gives "Koramangala"). [subLocality] has only the smaller piece,
/// "Block 5".
///
/// Where the address has no neighbourhood, the street or the building stands
/// there. A pet is called after it, so it is only `sure` as [subLocality] or
/// right after it, with no more than streets between.
({String part, bool sure})? _neighbourhood(
    List<String> address, String? locality,
    {required String? subLocality,
    required String? street,
    required List<String> landmarks}) {
  if (locality == null) return null;
  final pin = RegExp(r'^\d{6}$');
  var town = -1;
  for (var i = 1; i < address.length; i++) {
    if (address[i] != locality) continue;
    if (town < 0) town = i;
    // The town may stand there twice, as a landmark or as the state.
    if (i + 1 < address.length && pin.hasMatch(address[i + 1])) {
      town = i;
      break;
    }
  }
  if (town < 0) return null;
  final part = address[town - 1];
  if (part == subLocality) return (part: part, sure: true);
  bool isStreet(String s) =>
      _streetLine.hasMatch(s) || (street != null && _bare(s) == _bare(street));
  if (part == locality ||
      isStreet(part) ||
      landmarks.any((l) => _bare(l) == _bare(part)) ||
      !RegExp(r'\p{L}{3}', unicode: true).hasMatch(part)) {
    return null;
  }
  final small = subLocality == null ? -1 : address.indexOf(subLocality);
  return (
    part: part,
    sure: small >= 0 &&
        small < town &&
        address.sublist(small + 1, town - 1).every(isStreet),
  );
}

/// What people call a place, from what the phone's map knows of it. Null when
/// that is nothing.
///
/// Tried on 85 known places in 20 towns (test/features/map/apple_places.json):
/// the landmark somebody stands at, else the station around the corner, else
/// the road, each with the neighbourhood unless everybody knows it without.
PlaceName? placeNameOf({
  List<String> landmarks = const [],
  List<String> stops = const [],
  List<String> sights = const [],
  String? address,
  String? street,
  String? subLocality,
  String? locality,
  String? subAdministrativeArea,
  String? administrativeArea,
}) {
  final state = _clean(administrativeArea);
  final town = _clean(locality);
  final city = town ?? _clean(subAdministrativeArea) ?? state;
  // Google's words for a road that has none.
  final named = _clean(street);
  final road = named == null || _bare(named) == 'unnamedroad' ? null : named;
  final parts = [
    for (final p in (address ?? '').split(',')) ?_clean(p),
  ];
  var small = _clean(subLocality);
  // Apple files Havelock under "Port Blair", 50 km away, and leaves that out
  // of the address. An address in another script than the parts says nothing.
  final readable = [town, road, ...landmarks].any(parts.contains);
  if (small == city || (readable && !parts.contains(small))) small = null;
  final before = _neighbourhood(parts, town,
      subLocality: small, street: road, landmarks: landmarks);
  final wide = before?.part ?? small;
  final district = (before?.sure ?? false) ? wide : small;

  String? station;
  for (final s in stops) {
    if (_otherStation.hasMatch(s)) continue;
    final name = _clean(_station.firstMatch(s)?.group(1));
    if (name == null || _noName.hasMatch(name)) continue;
    // "Jaipur" alone would say no more than the town.
    station = name == city || name == state ? '$name Station' : name;
    break;
  }
  String? landmark;
  for (final l in landmarks) {
    final name = _clean(l);
    if (name == null || name == city || name == state) continue;
    if (_tooBig.hasMatch(name)) continue;
    landmark = name;
    break;
  }

  final String? spot;
  if (landmark != null) {
    final l = landmark;
    spot = station != null && _alike(station, l)
        // "Mandi House" for "Mandi House Gol Chakkar Park".
        ? (station.length <= l.length ? station : l)
        : sights.any((s) => _alike(s, l))
            ? l
            : _join(l, wide);
  } else if (station != null) {
    spot = station;
  } else if (road != null && _road.hasMatch(road)) {
    spot = _join(road, wide);
  } else {
    spot = _join(small, wide);
  }
  if (spot == null && city == null) return null;
  final name = PlaceName(
    spot: clampRunes(spot ?? city!, kMaxPlaceLength),
    district: clampRunes(district ?? city ?? '', kMaxPlaceLength),
    city: city ?? '',
  );
  final piece = _clean(subLocality);
  if (piece == null || name.isCalled(piece)) return name;
  return PlaceName(
      spot: name.spot, district: name.district, city: name.city, piece: piece);
}

/// Overridden in tests with a fake.
final placeNamerProvider = Provider<PlaceNamer>((ref) => PhonePlaceNamer());
