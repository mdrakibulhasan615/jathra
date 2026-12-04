import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../data/place_status.dart';
import 'map_probe.dart';
import 'status_colors.dart';

/// Owns the map probes of the Map tab. The marks are one shared state (D17):
/// every probe gets the same stored map, so a provider switch loses nothing.
class MapSession extends ChangeNotifier {
  /// [globeFactory] runs only on the first [toggleGlobe]: it starts the Mapbox SDK (D17).
  MapSession({
    required MapProbe Function() flatFactory,
    required MapProbe Function() globeFactory,
    required Set<String> knownIds,
  }) : _globeFactory = globeFactory, // ignore: prefer_initializing_formals
       _known = knownIds {
    flat = _attach(flatFactory()..setProjection(false));
    _forwardError();
  }

  final MapProbe Function() _globeFactory;
  final Set<String> _known;
  final _taps = StreamController<String>.broadcast();
  final _subs = <StreamSubscription<String>>[];
  final _globe = ValueNotifier<bool>(false);
  final _error = ValueNotifier<String?>(null);
  Map<String, Status> _marks = const {};
  bool _disposed = false;

  late final MapProbe flat;
  MapProbe? globeProbe;

  /// true = the globe (Mapbox) shows.
  ValueListenable<bool> get globe => _globe;

  /// Error text of the probe that shows.
  ValueListenable<String?> get error => _error;

  /// iso3 of a tapped country on the active map. Ocean and unknown codes are dropped.
  Stream<String> get onTap => _taps.stream;

  MapProbe get active => _globe.value ? globeProbe! : flat;

  MapProbe _attach(MapProbe p) {
    p.error.addListener(_forwardError);
    _subs.add(
      p.onCountryTap.listen((iso3) {
        if (identical(p, active) && _known.contains(iso3) && !_taps.isClosed) {
          _taps.add(iso3);
        }
      }),
    );
    p.setStatuses(_marks);
    return p;
  }

  void _forwardError() {
    if (!_disposed) _error.value = active.error.value;
  }

  void toggleGlobe() {
    if (_disposed) return;
    globeProbe ??= _attach(_globeFactory()..setProjection(true));
    _globe.value = !_globe.value;
    _forwardError();
    notifyListeners();
  }

  /// Stores the marks and pushes them to every probe. Unmarked = absent.
  void setMarks(Map<String, PlaceStatus> marks) {
    if (_disposed) return;
    _marks = {
      for (final e in marks.entries)
        if (e.value != PlaceStatus.unmarked) e.key: Status.fromPlace(e.value),
    };
    flat.setStatuses(_marks);
    globeProbe?.setStatuses(_marks);
  }

  void focus(double lon, double lat, double zoom) {
    if (!_disposed) active.focus(lon, lat, zoom);
  }

  void zoomBy(double delta) {
    if (!_disposed) active.zoomBy(delta);
  }

  @override
  void dispose() {
    _disposed = true;
    for (final s in _subs) {
      s.cancel();
    }
    for (final p in [flat, ?globeProbe]) {
      p.error.removeListener(_forwardError);
      p.dispose();
    }
    _taps.close();
    _globe.dispose();
    _error.dispose();
    super.dispose();
  }
}
