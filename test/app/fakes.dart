// Shared test fakes: a map probe and a places repository.
import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:material_ui/material_ui.dart';
import 'package:summit_tracker/data/data.dart';
import 'package:summit_tracker/app/map/map_probe.dart';
import 'package:summit_tracker/app/map/peak_layer.dart' show MapPeak;
import 'package:summit_tracker/app/map/status_colors.dart';
import 'package:summit_tracker/photos/photo_store.dart';

class FakeProbe extends MapProbe {
  final taps = StreamController<String>.broadcast();
  final err = ValueNotifier<String?>(null);
  Map<String, Status> marks = const {};
  final focused = <List<double>>[];
  final zooms = <double>[];
  bool? globe;
  bool disposed = false;

  @override
  void setProjection(bool g) => globe = g;
  @override
  void setStatuses(Map<String, Status> s) => marks = Map.of(s);
  @override
  void focus(double lon, double lat, double zoom) =>
      focused.add([lon, lat, zoom]);
  @override
  void zoomBy(double delta) => zooms.add(delta);
  @override
  Stream<String> get onCountryTap => taps.stream;
  final peakTaps = StreamController<String>.broadcast();
  String? peaksJson;
  int peakSets = 0;
  @override
  void setPeaks(String geojson) {
    peaksJson = geojson;
    peakSets++;
  }

  /// Ids of the pins last set (property `id` of each feature).
  List<MapPeak> get peakIds => [
    for (final f in (jsonDecode(peaksJson ?? '{"features":[]}') as Map)['features'] as List)
      MapPeak(id: (f as Map)['properties']['id'] as String, name: '', height: 0, rank: 0, lat: 0, lon: 0),
  ];
  @override
  Stream<String> get onPeakTap => peakTaps.stream;
  @override
  ValueListenable<String?> get error => err;
  @override
  Widget build(BuildContext context) =>
      SizedBox.expand(key: Key('fake-$hashCode'));
  @override
  void dispose() => disposed = true;
}

/// Records calls. Other repository methods are not used here.
class FakeRepo implements PlacesRepository {
  final calls = <String>[];
  Object? failWith;

  @override
  Future<void> setStatus(
    String id,
    PlaceStatus s, {
    int? year,
    int? visits,
    String? notes,
  }) async {
    if (failWith != null) throw failWith!;
    calls.add('set $id ${s.name} y=$year v=$visits n=$notes');
  }

  @override
  Future<void> clear(String id) async {
    calls.add('clear $id');
    row = null;
  }

  Place? row;
  final marks = StreamController<Map<String, PlaceStatus>>.broadcast();

  @override
  Future<Place?> get(String id) async => row;

  @override
  Stream<Map<String, PlaceStatus>> watchStatuses() => marks.stream;

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

/// In-memory PhotoStore (T-012). Records calls; [failAdd]/[failDelete] make the next calls throw.
class FakePhotoStore implements PhotoStore {
  FakePhotoStore({this.limit = const PhotoLimits(total: 20, perPlace: 5, maxBytes: 409600)});
  PhotoLimits limit;
  final photos = <Photo>[];
  final calls = <String>[];
  Object? failAdd, failDelete, failVisibility, failShared;

  /// A visibility save waits while this is set.
  Completer<void>? visibilityGate;

  /// Shared photos by owner id (what the server lets the caller see).
  final shared = <String, List<Photo>>{};

  /// [signedUrls] lifetimes, in call order.
  final expiries = <Duration>[];

  /// Thumb paths with no signed URL (broken tile).
  final broken = <String>{};

  static Photo make(String id, {String placeId = 'place:MYS', PhotoVisibility visibility = PhotoVisibility.private}) => Photo(
    visibility: visibility,
    id: id,
    placeId: placeId,
    path: 'u/$id.jpg',
    thumbPath: 'u/${id}_t.jpg',
    bytes: 1000,
    width: 10,
    height: 10,
    createdAt: DateTime(2026),
  );

  @override
  Future<PhotoLimits> limits() async {
    calls.add('limits');
    return limit;
  }

  @override
  Future<List<Photo>> list(String placeId) async {
    calls.add('list $placeId');
    return [for (final p in photos) if (p.placeId == placeId) p];
  }

  @override
  Future<List<Photo>> listAll() async {
    calls.add('listAll');
    return [...photos];
  }

  @override
  Future<List<Photo>> listShared(String ownerId) async {
    calls.add('listShared $ownerId');
    if (failShared != null) throw failShared!;
    return [...?shared[ownerId]];
  }

  @override
  Future<void> setVisibility(Photo photo, PhotoVisibility visibility) async {
    calls.add('setVisibility ${photo.id} ${visibility.name}');
    await visibilityGate?.future;
    if (failVisibility != null) throw failVisibility!;
    final i = photos.indexWhere((p) => p.id == photo.id);
    if (i >= 0) photos[i] = photos[i].withVisibility(visibility);
  }

  @override
  Future<Photo> add(String placeId, {required Uint8List full, required Uint8List thumb, required int width, required int height, String? climbId}) async {
    calls.add('add $placeId ${full.length} ${thumb.length} ${width}x$height');
    if (failAdd != null) throw failAdd!;
    final p = make('p${photos.length + 1}', placeId: placeId);
    photos.add(p);
    return p;
  }

  @override
  Future<void> delete(Photo photo) async {
    calls.add('delete ${photo.id}');
    if (failDelete != null) throw failDelete!;
    photos.removeWhere((p) => p.id == photo.id);
  }

  @override
  Future<Map<String, String>> signedUrls(List<String> paths, {Duration expiresIn = const Duration(hours: 1)}) async {
    expiries.add(expiresIn);
    return {for (final p in paths) if (!broken.contains(p)) p: 'https://test.invalid/$p'};
  }
}
