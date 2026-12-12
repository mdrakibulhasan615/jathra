import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../data/place_status.dart';
import 'map_probe.dart';
import 'peak_filter.dart';
import 'peak_layer.dart';
import 'status_colors.dart';

/// The three map looks (T-024). Stored by name in settings (`map_look`).
enum MapLook { flat, globe, green }

/// Owns the map probes of the Map tab. The marks are one shared state (D17):
/// every probe gets the same stored map, so a provider switch loses nothing.
class MapSession extends ChangeNotifier {
  /// [globeFactory] runs on each switch to the globe: it starts the Mapbox SDK (D17). Leaving the
  /// globe disposes its probe, so the native map memory is freed (T-014).
  /// [greenFactory] runs on the first switch to green; the caller copies the tiles before it.
  MapSession({
    required MapProbe Function() flatFactory,
    required MapProbe Function() globeFactory,
    MapProbe Function()? greenFactory,
    required Set<String> knownIds,
    MapLook initialLook = MapLook.flat,
  }) : _globeFactory = globeFactory, // ignore: prefer_initializing_formals
       _greenFactory = greenFactory, // ignore: prefer_initializing_formals
       _known = knownIds {
    flat = _attach(flatFactory()..setProjection(false));
    _forwardError();
    setLook(initialLook);
  }

  final MapProbe Function() _globeFactory;
  final MapProbe Function()? _greenFactory;
  final Set<String> _known;
  final _taps = StreamController<String>.broadcast();
  final _subs = <MapProbe, List<StreamSubscription<String>>>{};
  final _peakTaps = StreamController<String>.broadcast();
  final _peakFilter = ValueNotifier(PeakFilter.all);
  List<MapPeak> _peaks = const [];
  String _peaksJson = '{"type":"FeatureCollection","features":[]}';
  final _look = ValueNotifier<MapLook>(MapLook.flat);
  final _error = ValueNotifier<String?>(null);
  final _shown = ValueNotifier<Set<Status>>(const {Status.been, Status.lived, Status.wishlist});
  Map<String, PlaceStatus> _raw = const {};
  Map<String, Status> _marks = const {};
  bool _disposed = false;

  late final MapProbe flat;
  MapProbe? globeProbe, greenProbe;

  /// The look that shows.
  ValueListenable<MapLook> get look => _look;

  /// Statuses the map shows (T-027). All three at each start; not stored.
  ValueListenable<Set<Status>> get shown => _shown;

  /// Which peak pins show (T-039). Starts as [PeakFilter.all]; the caller sets the saved choice.
  ValueListenable<PeakFilter> get peakFilter => _peakFilter;

  /// Id of a tapped peak pin on the active map.
  Stream<String> get onPeakTap => _peakTaps.stream;

  /// Error text of the probe that shows.
  ValueListenable<String?> get error => _error;

  /// iso3 of a tapped country on the active map. Ocean and unknown codes are dropped.
  Stream<String> get onTap => _taps.stream;

  MapProbe get active => switch (_look.value) {
    MapLook.flat => flat,
    MapLook.globe => globeProbe!,
    MapLook.green => greenProbe!,
  };

  MapProbe _attach(MapProbe p) {
    p.error.addListener(_forwardError);
    _subs[p] = [
      p.onCountryTap.listen((iso3) {
        if (identical(p, active) && _known.contains(iso3) && !_taps.isClosed) {
          _taps.add(iso3);
        }
      }),
      p.onPeakTap.listen((id) {
        if (identical(p, active) && !_peakTaps.isClosed) _peakTaps.add(id);
      }),
    ];
    p.setStatuses(_marks);
    p.setPeaks(_peaksJson);
    return p;
  }

  void _forwardError() {
    if (!_disposed) _error.value = active.error.value;
  }

  /// Shows [l]. Makes its probe on the first use. Same look or no green factory: no-op.
  void setLook(MapLook l) {
    if (_disposed || l == _look.value) return;
    switch (l) {
      case MapLook.flat:
        break;
      case MapLook.globe:
        globeProbe ??= _attach(_globeFactory()..setProjection(true));
      case MapLook.green:
        final f = _greenFactory;
        if (f == null) return;
        greenProbe ??= _attach(f()..setProjection(false));
    }
    _look.value = l;
    if (l != MapLook.globe) _dropGlobe();
    _forwardError();
    notifyListeners();
  }

  /// Frees the globe: the map tab then removes its MapWidget, which destroys the native map.
  void _dropGlobe() {
    final g = globeProbe;
    if (g == null) return;
    globeProbe = null;
    g.error.removeListener(_forwardError);
    for (final sub in _subs.remove(g) ?? const <StreamSubscription<String>>[]) {
      unawaited(sub.cancel());
    }
    g.dispose();
  }

  /// Stores the marks and pushes the shown ones to every probe. Unmarked = absent.
  void setMarks(Map<String, PlaceStatus> marks) {
    if (_disposed) return;
    _raw = Map.of(marks);
    _push();
  }

  /// Hides or shows [s] on every map.
  void toggleStatus(Status s) {
    if (_disposed) return;
    final next = Set.of(_shown.value);
    if (!next.remove(s)) next.add(s);
    setShown(next);
  }

  /// Sets the shown statuses. Same set: no notify.
  void setShown(Set<Status> shown) {
    if (_disposed || setEquals(shown, _shown.value)) return;
    _shown.value = Set.unmodifiable(shown);
    _push();
  }

  /// A hidden status is unmarked for the map, so its taps still open the sheet.
  void _push() {
    _marks = {
      for (final e in filterMarks(_raw, _shown.value).entries)
        if (e.value != PlaceStatus.unmarked) e.key: Status.fromPlace(e.value),
    };
    for (final p in [flat, ?globeProbe, ?greenProbe]) {
      p.setStatuses(_marks);
    }
  }

  /// Sets the saved or chosen filter and redraws the pins. Same value: no work.
  void setPeakFilter(PeakFilter f) {
    if (_disposed || f == _peakFilter.value) return;
    _peakFilter.value = f;
    _pushPeaks();
  }

  /// All peaks with their state. The pins that show depend on [peakFilter].
  void setPeaks(List<MapPeak> peaks) {
    if (_disposed) return;
    _peaks = peaks;
    _pushPeaks();
  }

  /// One GeoJSON build per change, sent to the flat and green probes (the globe has no pins).
  void _pushPeaks() {
    _peaksJson = peakGeoJson(peaksFor(_peaks, _peakFilter.value));
    for (final p in [flat, ?greenProbe]) {
      p.setPeaks(_peaksJson);
    }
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
    for (final subs in _subs.values) {
      for (final s in subs) {
        s.cancel();
      }
    }
    for (final p in [flat, ?globeProbe, ?greenProbe]) {
      p.error.removeListener(_forwardError);
      p.dispose();
    }
    _taps.close();
    _peakTaps.close();
    _peakFilter.dispose();
    _look.dispose();
    _shown.dispose();
    _error.dispose();
    super.dispose();
  }
}
