// Shared test fakes: a map probe and a places repository.
import 'dart:async';

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:material_ui/material_ui.dart';
import 'package:summit_tracker/data/data.dart';
import 'package:summit_tracker/app/map/map_probe.dart';
import 'package:summit_tracker/app/map/status_colors.dart';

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
