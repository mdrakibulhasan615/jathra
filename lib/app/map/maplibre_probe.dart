import 'dart:async';

import 'package:flutter/foundation.dart'
    show ValueListenable, debugPrint, visibleForTesting;
import 'package:flutter/services.dart' show rootBundle;
import 'package:maplibre/maplibre.dart' as ml;
import 'package:material_ui/material_ui.dart';

import '../../design/design.dart' show MapFill, Palette;
import '../safe_error.dart';
import 'area_layer.dart';
import 'area_view_controller.dart';
import 'country_layer.dart';
import 'green_tiles.dart';
import 'hatch_tile.dart';
import 'map_probe.dart';
import 'peak_layer.dart';
import 'peak_pin_style.dart' show PeakPin, PinKind;
import 'status_colors.dart';

/// Placeholder for the `land` source data in the style assets (T-017).
const landPlaceholder = '"REPLACE_BY_CODE"';

/// Country border line layer in the style assets. Our fills go below it.
const bordersLayerId = 'borders';

/// The app is always dark (theme.dart), so the flat map has one style.
const darkStyleAsset = 'assets/m0/maplibre_style_dark.json';

/// Puts the prepared GeoJSON (valid JSON from [prepareCountries]) into the `land` source.
String injectLand(String style, String geojson) {
  if (!style.contains(landPlaceholder)) {
    throw StateError('Style has no land placeholder.');
  }
  return style.replaceFirst(landPlaceholder, geojson);
}

/// Green map style asset (T-024): raster tiles + land + borders.
const greenStyleAsset = 'assets/m0/maplibre_style_green.json';

/// MapLibre probe (T-017). Own style from assets plus Natural Earth 50m. No key, no network. Flat only.
/// [green] = absolute path of the green tiles file (T-024): the green look, with tilt up to 60 degrees.
class MapLibreProbe implements MapProbe {
  MapLibreProbe({this.areas, this.green});

  /// Area view (T-004 Part B). It lives longer than the probe: the page keeps one.
  final MapLibreAreas? areas;

  final String? green;

  /// maplibre 0.4.0: non-Mercator projections work on web only (StyleController.setProjection docs).
  static const globeNote =
      'MapLibre globe is not supported on Android (maplibre 0.4.0 supports it on web only). Flat map shown.';

  static const mapErrorText = 'Map failed to load.';

  /// Flat map: pan and zoom only. No rotate, no tilt (developer, T-010).
  static const flatMovements = ml.MapMovements(rotate: false, pitch: false);

  /// Green map: tilt with two fingers, no rotate (T-024).
  static const greenMovements = ml.MapMovements(rotate: false, pitch: true);

  double get maxPitch => green == null ? 0 : 60;
  ml.MapMovements get movements => green == null ? flatMovements : greenMovements;

  final _taps = StreamController<String>.broadcast();
  final _error = ValueNotifier<String?>(null);
  final _style = ValueNotifier<ml.MapStyle?>(null);
  final _status = <String, Status>{};
  ml.FillStyleLayer? _layer, _pattern;
  ml.MapController? _controller;
  double _dpr = 1;
  Widget? _widget;
  String? _mapError;
  bool _globe = false;
  bool _disposed = false;
  Future<void>? _styleLoad;

  @override
  Stream<String> get onCountryTap => _taps.stream;

  final _arbiter = TapArbiter();

  /// One tap = one country, and a peak/cluster tap beats it (see [TapArbiter]).
  void _tap(Object? iso3) {
    if (iso3 is! String || _taps.isClosed) return;
    _arbiter.country(() {
      if (!_taps.isClosed) _taps.add(iso3);
    });
  }

  @override
  ValueListenable<String?> get error => _error;

  // Peak pins (T-039): one clustered source, updated only when the session sends new data.
  final _peakTaps = StreamController<String>.broadcast();
  ml.StyleController? _styleCtl;
  String _peaksJson = emptyPeaks;
  String? _peaksSent; // json on the source now; null = no source yet
  bool _peaksBusy = false;

  static const emptyPeaks = '{"type":"FeatureCollection","features":[]}';

  @override
  Stream<String> get onPeakTap => _peakTaps.stream;

  @override
  void setPeaks(String geojson) {
    _peaksJson = geojson;
    unawaited(_pushPeaks());
  }

  Future<void> _pushPeaks() async {
    final style = _styleCtl;
    // _peaksBusy: one update at a time; the loop picks up the newest json.
    if (style == null || _peaksSent == null || _peaksBusy || _disposed) return;
    _peaksBusy = true;
    try {
      while (_peaksSent != _peaksJson && !_disposed) {
        final json = _peaksJson;
        await style.sources.updateGeoJsonData(peakSourceId, ml.GeoJsonData.text(json));
        _peaksSent = json;
      }
    } catch (e) {
      debugPrint('MapLibre peaks: ${safeError(e)}');
    } finally {
      _peaksBusy = false;
    }
  }

  /// Source and three circle layers: cluster discs, pins, invisible tap targets. A failure leaves the map without pins.
  Future<void> _addPeaks(ml.StyleController style) async {
    try {
      _styleCtl = style;
      _peaksSent = null;
      final json = _peaksJson;
      await style.sources.add(
        ml.GeoJsonSource.data(
          id: peakSourceId,
          data: ml.GeoJsonData.text(json),
          cluster: ml.GeoJsonCluster(radius: PeakPin.clusterRadiusPx, maxZoom: PeakPin.clusterMaxZoom.toDouble()),
        ),
      );
      for (var i = 0; i < PeakPin.clusterSteps.length; i++) {
        final png = await PeakPin.png(PinKind.notClimbed, width: PeakPin.clusterSteps[i].$2, fill: PeakPin.clusterFill);
        await style.addImage(PeakPin.clusterImageId(i), png, pixelRatio: 3);
      }
      await style.layers.add(
        ml.SymbolStyleLayer(
          id: peakClusterLayerId,
          sourceId: peakSourceId,
          filter: ml.Expression<bool>.raw(peakIsCluster),
          iconImage: ml.Expression<String>.raw(peakClusterImage),
          iconAllowOverlap: const ml.Expression<bool>.literal(true),
          iconIgnorePlacement: const ml.Expression<bool>.literal(true),
        ),
      );
      // Triangles: one PNG per kind drawn by PeakPin.png (3x), shown by a symbol layer.
      for (final k in PinKind.values) {
        await style.addImage(PeakPin.imageId(k), await PeakPin.png(k), pixelRatio: 3);
      }
      await style.layers.add(
        ml.SymbolStyleLayer(
          id: peakPinLayerId,
          sourceId: peakSourceId,
          filter: ml.Expression<bool>.raw(peakIsPin),
          iconImage: ml.Expression<String>.raw(peakPinImage),
          sortKey: ml.Expression<num>.raw(peakPinSort),
          iconAllowOverlap: const ml.Expression<bool>.literal(true),
          iconIgnorePlacement: const ml.Expression<bool>.literal(true),
        ),
      );
      // Opacity 0 still takes taps (like the unmarked country fill). A claim cancels the pending country tap.
      await style.layers.add(
        ml.CircleStyleLayer(
          id: peakHitLayerId,
          sourceId: peakSourceId,
          filter: ml.Expression<bool>.raw(peakIsPin),
          radius: const ml.Expression<num>.literal(peakHitRadius),
          opacity: const ml.Expression<num>.literal(0),
          onClick: (e) {
            final id = e.feature.properties['id'];
            if (id is! String || _peakTaps.isClosed) return;
            _arbiter.claim();
            _peakTaps.add(id);
          },
        ),
      );
      await style.layers.add(
        ml.CircleStyleLayer(
          id: peakClusterHitLayerId,
          sourceId: peakSourceId,
          filter: ml.Expression<bool>.raw(peakIsCluster),
          radius: const ml.Expression<num>.literal(peakHitRadius),
          opacity: const ml.Expression<num>.literal(0),
          onClick: (e) {
            _arbiter.claim();
            _zoomTo(e.point); // e.point = the tap, inside the 20 dp target around the cluster
          },
        ),
      );
      _peaksSent = json;
      await _pushPeaks(); // data that came in while the layers were added
    } catch (e) {
      debugPrint('MapLibre peaks failed, no pins: ${safeError(e)}');
    }
  }

  @override
  void setProjection(bool globe) {
    // Do not fake a globe: stay on Mercator and say so.
    _globe = globe;
    _showError();
  }

  @override
  void setStatuses(Map<String, Status> statuses) {
    _status
      ..clear()
      ..addAll(statuses);
    _applyColors();
  }

  @visibleForTesting
  Map<String, Status> get statuses => Map.unmodifiable(_status);

  @override
  void focus(double lon, double lat, double zoom) {
    final c = _controller;
    if (c == null || _disposed) return;
    unawaited(
      c
          .animateCamera(
            ml.CameraUpdate.position(
              center: ml.Geographic(lon: lon, lat: lat),
              zoom: zoom,
            ),
          )
          .then<void>((_) {})
          .catchError((Object e) => debugPrint('MapLibre camera: ${safeError(e)}')),
    );
  }

  /// Cluster tap: zoom in 2 levels on [at] (the map clamps at its max zoom).
  void _zoomTo(ml.Geographic at) {
    final c = _controller;
    if (c == null || _disposed) return;
    try {
      unawaited(
        c
            .animateCamera(ml.CameraUpdate.position(center: at, zoom: c.getCamera().zoom + 2))
            .then<void>((_) {})
            .catchError((Object e) => debugPrint('MapLibre cluster zoom: ${safeError(e)}')),
      );
    } catch (e) {
      debugPrint('MapLibre cluster zoom: ${safeError(e)}');
    }
  }

  @override
  void zoomBy(double delta) {
    final c = _controller;
    if (c == null || _disposed) return;
    try {
      unawaited(
        c
            .animateCamera(ml.CameraUpdate.position(zoom: c.getCamera().zoom + delta))
            .then<void>((_) {})
            .catchError((Object e) => debugPrint('MapLibre zoom: ${safeError(e)}')),
      );
    } catch (e) {
      debugPrint('MapLibre zoom: ${safeError(e)}'); // getCamera before the first frame
    }
  }

  @override
  Widget build(BuildContext context) {
    _dpr = MediaQuery.maybeDevicePixelRatioOf(context) ?? 1;
    _styleLoad ??= _loadStyle();
    // Same instance on every page rebuild, so the map is not rebuilt per frame.
    return _widget ??= ValueListenableBuilder<ml.MapStyle?>(
      valueListenable: _style,
      builder: (_, style, _) => style == null
          ? const SizedBox.expand()
          : ml.MapLibreMap(
              key: const ValueKey('maplibre-map'),
              // A new style object makes the map load it (didUpdateWidget).
              options: ml.MapOptions(
                style: style,
                initCamera: ml.CameraUpdate.position(
                  center: ml.Geographic(lon: 10, lat: 20),
                  zoom: 1,
                  bearing: 0,
                  pitch: 0,
                ),
                maxPitch: maxPitch,
                movements: movements,
              ),
              onMapCreated: (c) => _controller = c,
              onStyleLoaded: (s) => unawaited(
                _onStyleLoaded(s).catchError((Object e) => setMapError('$e')),
              ),
              onError: (e) => setMapError('${e.kind.name}: ${e.message}'),
            ),
    );
  }

  /// Style JSON is built once. The await always yields, so no notifier changes inside build().
  Future<void> _loadStyle() async {
    try {
      final style = await _makeStyle();
      if (_disposed) return;
      _style.value = style;
    } catch (e) {
      setMapError('$e');
    }
  }

  Future<ml.MapStyle> _makeStyle() async {
    final g = green;
    final style = g == null
        ? await rootBundle.loadString(darkStyleAsset)
        : greenStyle(await rootBundle.loadString(greenStyleAsset), g);
    final data = await loadCountries(
      countries50mAsset,
      clampForMercator: true,
    );
    return ml.MapStyle.json(injectLand(style, data));
  }

  Future<void> _onStyleLoaded(ml.StyleController style) async {
    if (_disposed) return;
    // The status fill uses the `land` source of the style: no second copy of the 50m data.
    final layer = ml.FillStyleLayer(
      id: countriesLayerId,
      sourceId: 'land',
      color: ml.Expression<Color>.raw(
        fillColorExpression(_status),
      ),
      // Unmarked = opacity 0: still on the layer, so a tap on it still calls onClick.
      opacity: ml.Expression<num>.raw(tintOpacityByZoom(_status)),
      // Called with the topmost feature of this layer at the tap point. Ocean taps do not call it.
      onClick: (e) => _tap(e.feature.properties['iso3']),
    );
    // Below the style borders, so the white lines stay on top of the tint.
    await style.layers.add(layer, belowLayerId: bordersLayerId);
    if (_disposed) return;
    _layer = layer;
    _pattern = await _addPattern(style);
    if (_disposed) return;
    _applyColors(); // statuses set while the layers were added.
    await _addPeaks(style);
    if (_disposed) return;
    // A new style has none of the area layers: add them again (theme change too).
    areas?.attach(
      style,
      countries: layer,
      pattern: _pattern,
      onError: setMapError,
    );
  }

  /// Pattern images and layer. Image failure: tint only (null), the map still works.
  Future<ml.FillStyleLayer?> _addPattern(ml.StyleController style) async {
    try {
      await addPatternImages(
        _dpr,
        (id, img, ratio) => style.addImageFromUiImage(id: id, image: img, pixelRatio: ratio),
      );
    } catch (e) {
      debugPrint('MapLibre pattern images failed, tint only: ${safeError(e)}');
      return null;
    }
    if (_disposed) return null;
    final pattern = ml.FillStyleLayer(
      id: countriesPatternLayerId,
      sourceId: 'land',
      minZoom: MapFill.zSolid,
      filter: ml.Expression<bool>.raw(patternFilter(_status)),
      pattern: ml.Expression<String>.raw(patternImageExpression(_status)),
      opacity: const ml.Expression<num>.raw(patternOpacityExpression),
    );
    await style.layers.add(pattern, belowLayerId: bordersLayerId);
    return pattern;
  }

  List<Object> _colorExpr() => fillColorExpression(_status);

  void _applyColors() {
    if (_disposed) return;
    final layer = _layer;
    if (layer == null) return;
    layer.color = ml.Expression<Color>.raw(_colorExpr());
    layer.opacity = ml.Expression<num>.raw(tintOpacityByZoom(_status));
    _pattern
      ?..filter = ml.Expression<bool>.raw(patternFilter(_status))
      ..pattern = ml.Expression<String>.raw(patternImageExpression(_status));
  }

  /// Raw text goes to the log only. The screen shows a fixed message.
  @visibleForTesting
  void setMapError(String raw) {
    debugPrint('MapLibre error: ${safeError(raw)}');
    _mapError = mapErrorText;
    _showError();
  }

  void _showError() {
    if (!_disposed) _error.value = _mapError ?? (_globe ? globeNote : null);
  }

  @override
  void dispose() {
    _disposed = true;
    _arbiter.dispose();
    _layer = _pattern = null;
    _controller = _styleCtl = null;
    areas?.detach();
    _taps.close();
    _peakTaps.close();
    _error.dispose();
    _style.dispose();
  }
}

/// Areas of one country on the MapLibre map (T-004 Part B). One instance for the page;
/// each [MapLibreProbe] attaches its style. Style calls run one after another.
class MapLibreAreas implements AreaViewController {
  static const fillId = 'areas-fill';
  static const hatchId = 'areas-hatch';
  static const lineId = 'areas-line';
  static const dashId = 'areas-dash';
  static const extraLandId = 'areas-extra-land';

  final _taps = StreamController<AreaTap>.broadcast();
  final _stats = ValueNotifier<AreaLoadStats?>(null);
  final _status = <String, Status>{};
  Future<void> _queue = Future.value();
  ml.StyleController? _style;
  ml.FillStyleLayer? _countries, _pattern, _fill;
  void Function(String raw)? _onError;
  String? _want; // asked for by the page
  String? _shown; // on the current style
  bool _hatch = false; // hatch image is on the current style
  bool _hatchOk = true;

  /// false after the hatch image failed on a style: dashed outline only.
  bool get hatchAvailable => _hatchOk;

  @override
  Stream<AreaTap> get onAreaTap => _taps.stream;

  @override
  ValueListenable<AreaLoadStats?> get loadStats => _stats;

  @override
  void showAreas(String? iso3) {
    _want = iso3;
    _sync();
  }

  @override
  void setAreaStatus(String id, Status status) {
    _status[id] = status;
    _applyColors();
  }

  /// A new style is loaded. Its old area layers went with the old style.
  void attach(
    ml.StyleController style, {
    required ml.FillStyleLayer countries,
    ml.FillStyleLayer? pattern,
    required void Function(String raw) onError,
  }) {
    _style = style;
    _countries = countries;
    _pattern = pattern;
    _onError = onError;
    _fill = null;
    _shown = null;
    _hatch = false;
    _sync();
  }

  /// The probe goes away. Area marks are page state and go too (accepted for M0).
  void detach() {
    _style = null;
    _countries = _pattern = _fill = null;
    _onError = null;
    _want = _shown = null;
    _status.clear();
  }

  void _sync() {
    _queue = _queue.then((_) => _apply()).catchError((Object e) {
      _onError?.call('$e');
    });
  }

  Future<void> _apply() async {
    final style = _style;
    final want = _want;
    if (style == null || want == _shown) return;
    if (_shown != null) await _remove(style);
    if (want == null) {
      _countries?.visible = true;
      _pattern?.visible = true;
      return;
    }
    final asset = areaAssets[want];
    if (asset == null) throw ArgumentError.value(want, 'iso3', 'No area asset');
    _stats.value = null;
    final sw = Stopwatch()..start();
    final set = await loadAreaSet(asset);
    final loadMs = sw.elapsedMilliseconds;
    final data = areasToGeoJson(set);
    final geoJsonMs = sw.elapsedMilliseconds - loadMs;
    // The page or the theme changed during the load: the next queued call does the work.
    if (!identical(style, _style) || want != _want) return;
    if (!_hatch) _hatch = await _addHatch(style);
    final src = 'areas-$want';
    await style.sources.add(
      ml.GeoJsonSource.data(id: src, data: ml.GeoJsonData.text(data)),
    );
    _shown = want; // set now, so _remove also cleans up a partial add.
    // Missed islands as land, under the status fill, so they show when unmarked.
    await style.layers.add(
      ml.FillStyleLayer(
        id: extraLandId,
        sourceId: src,
        filter: ml.Expression<bool>.raw(extraLandFilter),
        color: ml.Expression<Color>.raw([
          'to-color',
          hexOf(extraLandColor),
        ]),
        opacity: const ml.Expression<num>.literal(1),
      ),
    );
    final fill = ml.FillStyleLayer(
      id: fillId,
      sourceId: src,
      color: _colorExpr(),
      opacity: _opacityExpr(),
      // Called with the topmost area of this layer at the tap point.
      onClick: (e) {
        final p = e.feature.properties;
        final id = p['id'];
        if (id is! String || _taps.isClosed) return;
        final name = p['name'];
        _taps.add(
          AreaTap(id, name is String ? name : id, p['approximate'] == true),
        );
      },
    );
    await style.layers.add(fill);
    _fill = fill;
    _applyColors(); // statuses set during the add.
    if (_hatch) {
      await style.layers.add(
        ml.FillStyleLayer(
          id: hatchId,
          sourceId: src,
          filter: _approx(true),
          pattern: const ml.Expression<String>.literal(_hatchName),
        ),
      );
    }
    final line = ml.Expression<Color>.raw([
      'to-color',
      hexOf(Palette.unmarked), // the old outlineStrong token
    ]);
    await style.layers.add(
      ml.LineStyleLayer(
        id: lineId,
        sourceId: src,
        filter: _approx(false),
        color: line,
        width: const ml.Expression<num>.literal(1),
      ),
    );
    await style.layers.add(
      ml.LineStyleLayer(
        id: dashId,
        sourceId: src,
        filter: _approx(true),
        color: line,
        width: const ml.Expression<num>.literal(1),
        dasharray: const ml.Expression<List<num>>.literal([2, 2]),
      ),
    );
    _countries?.visible = false;
    _pattern?.visible = false; // the pattern would draw over the areas
    // shortcut: addMs ends when the add calls return, not at the first idle frame.
    _stats.value = AreaLoadStats(
      loadMs: loadMs,
      geoJsonMs: geoJsonMs,
      addMs: sw.elapsedMilliseconds - loadMs - geoJsonMs,
      count: set.areas.length,
    );
  }

  Future<void> _remove(ml.StyleController style) async {
    for (final id in const [dashId, lineId, hatchId, fillId, extraLandId]) {
      await style.layers.remove(id);
    }
    await style.sources.remove('areas-$_shown');
    _shown = null;
    _fill = null;
  }

  static const _hatchName = 'hatch-dark';

  static ml.Expression<bool> _approx(bool v) => ml.Expression<bool>.raw([
    '==',
    ['get', 'approximate'],
    v,
  ]);

  /// Fallback: if the image fails, rough shapes keep the dashed outline only.
  Future<bool> _addHatch(ml.StyleController style) async {
    final img = await buildHatchTile();
    try {
      await style.addImageFromUiImage(id: _hatchName, image: img);
      return true;
    } catch (e) {
      debugPrint('MapLibre hatch image failed, dashed outline only: ${safeError(e)}');
      _hatchOk = false;
      return false;
    } finally {
      img.dispose();
    }
  }

  ml.Expression<Color> _colorExpr() =>
      ml.Expression<Color>.raw(fillColorExpression(_status, key: 'id'));

  ml.Expression<num> _opacityExpr() => ml.Expression<num>.raw(
    fillOpacityExpression(_status, countriesOpacity, 'id'),
  );

  void _applyColors() {
    final fill = _fill;
    if (fill == null) return;
    fill
      ..color = _colorExpr()
      ..opacity = _opacityExpr();
  }
}
