import 'dart:async';

import 'package:flutter/foundation.dart'
    show ValueListenable, debugPrint, visibleForTesting;
import 'package:flutter/services.dart' show rootBundle;
import 'package:maplibre/maplibre.dart' as ml;
import 'package:material_ui/material_ui.dart';

import '../../design/design.dart' show AppColors, MapFill;
import '../safe_error.dart';
import 'area_layer.dart';
import 'area_view_controller.dart';
import 'country_layer.dart';
import 'hatch_tile.dart';
import 'map_probe.dart';
import 'status_colors.dart';

/// Placeholder for the `land` source data in the style assets (T-017).
const landPlaceholder = '"REPLACE_BY_CODE"';

/// Country border line layer in the style assets. Our fills go below it.
const bordersLayerId = 'borders';

String styleAssetFor(Brightness b) => b == Brightness.dark
    ? 'assets/m0/maplibre_style_dark.json'
    : 'assets/m0/maplibre_style_light.json';

/// Puts the prepared GeoJSON (valid JSON from [prepareCountries]) into the `land` source.
String injectLand(String style, String geojson) {
  if (!style.contains(landPlaceholder)) {
    throw StateError('Style has no land placeholder.');
  }
  return style.replaceFirst(landPlaceholder, geojson);
}

/// MapLibre test probe (T-017). Own style from assets plus Natural Earth 50m.
/// No tiles, no key, no network. Flat only.
class MapLibreProbe implements MapProbe {
  MapLibreProbe({this.areas});

  /// Area view (T-004 Part B). It lives longer than the probe: the page keeps one.
  final MapLibreAreas? areas;

  /// maplibre 0.4.0: non-Mercator projections work on web only (StyleController.setProjection docs).
  static const globeNote =
      'MapLibre globe is not supported on Android (maplibre 0.4.0 supports it on web only). Flat map shown.';

  static const mapErrorText = 'Map failed to load.';

  /// Flat map: pan and zoom only. No rotate, no tilt (developer, T-010).
  static const flatMovements = ml.MapMovements(rotate: false, pitch: false);

  final _taps = StreamController<String>.broadcast();
  final _error = ValueNotifier<String?>(null);
  final _style = ValueNotifier<ml.MapStyle?>(null);
  final _styles = <Brightness, Future<ml.MapStyle>>{};
  final _status = <String, Status>{};
  ml.FillStyleLayer? _layer, _pattern;
  ml.CircleStyleLayer? _dots;
  ml.MapController? _controller;
  double _dpr = 1;
  Widget? _widget;
  String? _mapError;
  bool _globe = false;
  bool _disposed = false;
  Brightness? _brightness;

  @override
  Stream<String> get onCountryTap => _taps.stream;

  @override
  ValueListenable<String?> get error => _error;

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
    final b = Theme.brightnessOf(context);
    if (b != _brightness) {
      _brightness = b;
      unawaited(_loadStyle(b));
    }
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
                maxPitch: 0,
                movements: flatMovements,
              ),
              onMapCreated: (c) => _controller = c,
              onStyleLoaded: (s) => unawaited(
                _onStyleLoaded(s).catchError((Object e) => setMapError('$e')),
              ),
              onError: (e) => setMapError('${e.kind.name}: ${e.message}'),
            ),
    );
  }

  /// Style JSON is built once per theme. The await always yields, so no notifier changes inside build().
  Future<void> _loadStyle(Brightness b) async {
    try {
      final style = await (_styles[b] ??= _makeStyle(b));
      if (_disposed || b != _brightness) return;
      _layer = _pattern = null; // the old style and its layers go away.
      _dots = null;
      _style.value = style;
    } catch (e) {
      _styles.remove(b); // allow a retry on the next theme change.
      setMapError('$e');
    }
  }

  static Future<ml.MapStyle> _makeStyle(Brightness b) async {
    final style = await rootBundle.loadString(styleAssetFor(b));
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
        fillColorExpression(_status, _brightness ?? Brightness.light),
      ),
      // Unmarked = opacity 0: still on the layer, so a tap on it still calls onClick.
      opacity: ml.Expression<num>.raw(tintOpacityByZoom(_status)),
      // Called with the topmost feature of this layer at the tap point. Ocean taps do not call it.
      onClick: (e) {
        final iso3 = e.feature.properties['iso3'];
        if (iso3 is String && !_taps.isClosed) _taps.add(iso3);
      },
    );
    // Below the style borders, so the white lines stay on top of the tint.
    await style.layers.add(layer, belowLayerId: bordersLayerId);
    if (_disposed) return;
    _layer = layer;
    _pattern = await _addPattern(style);
    if (_disposed) return;
    _dots = await _addDots(style);
    if (_disposed) return;
    _applyColors(); // statuses set while the layers were added.
    // A new style has none of the area layers: add them again (theme change too).
    areas?.attach(
      style,
      _brightness ?? Brightness.light,
      countries: layer,
      pattern: _pattern,
      dots: _dots,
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

  /// Status dots on top of all country layers. No onClick: taps still go to the fill layer.
  /// Failure: no dots (null), the map still works.
  Future<ml.CircleStyleLayer?> _addDots(ml.StyleController style) async {
    try {
      final data = await loadDots();
      if (_disposed) return null;
      await style.sources.add(
        ml.GeoJsonSource.data(id: countriesDotSourceId, data: ml.GeoJsonData.text(data)),
      );
      final opacity = ml.Expression<num>.raw(dotOpacityExpression());
      final dots = ml.CircleStyleLayer(
        id: countriesDotLayerId,
        sourceId: countriesDotSourceId,
        filter: ml.Expression<bool>.raw(dotFilter(_status)),
        color: ml.Expression<Color>.raw(_colorExpr()),
        radius: const ml.Expression<num>.literal(MapFill.dotRadius),
        opacity: opacity,
        strokeWidth: const ml.Expression<num>.literal(MapFill.dotStroke),
        strokeColor: const ml.Expression<Color>.literal(MapFill.dotStrokeColor),
        strokeOpacity: opacity,
      );
      await style.layers.add(dots);
      return dots;
    } catch (e) {
      debugPrint('MapLibre dots failed, no dots: ${safeError(e)}');
      return null;
    }
  }

  List<Object> _colorExpr() => fillColorExpression(_status, _brightness ?? Brightness.light);

  void _applyColors() {
    if (_disposed) return;
    final layer = _layer;
    if (layer == null) return;
    layer.color = ml.Expression<Color>.raw(_colorExpr());
    layer.opacity = ml.Expression<num>.raw(tintOpacityByZoom(_status));
    _pattern
      ?..filter = ml.Expression<bool>.raw(patternFilter(_status))
      ..pattern = ml.Expression<String>.raw(patternImageExpression(_status));
    _dots
      ?..filter = ml.Expression<bool>.raw(dotFilter(_status))
      ..color = ml.Expression<Color>.raw(_colorExpr());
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
    _layer = _pattern = null;
    _dots = null;
    _controller = null;
    areas?.detach();
    _taps.close();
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
  ml.CircleStyleLayer? _dots;
  void Function(String raw)? _onError;
  Brightness _b = Brightness.light;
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
    ml.StyleController style,
    Brightness b, {
    required ml.FillStyleLayer countries,
    ml.FillStyleLayer? pattern,
    ml.CircleStyleLayer? dots,
    required void Function(String raw) onError,
  }) {
    _style = style;
    _b = b;
    _countries = countries;
    _pattern = pattern;
    _dots = dots;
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
    _dots = null;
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
      _dots?.visible = true;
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
          hexOf(extraLandColor(_b)),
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
          pattern: ml.Expression<String>.literal(_hatchName(_b)),
        ),
      );
    }
    final line = ml.Expression<Color>.raw([
      'to-color',
      hexOf(AppColors.forBrightness(_b).outlineStrong),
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
    _dots?.visible = false;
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

  static String _hatchName(Brightness b) => 'hatch-${b.name}';

  static ml.Expression<bool> _approx(bool v) => ml.Expression<bool>.raw([
    '==',
    ['get', 'approximate'],
    v,
  ]);

  /// Fallback: if the image fails, rough shapes keep the dashed outline only.
  Future<bool> _addHatch(ml.StyleController style) async {
    final img = await buildHatchTile(_b);
    try {
      await style.addImageFromUiImage(id: _hatchName(_b), image: img);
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
      ml.Expression<Color>.raw(fillColorExpression(_status, _b, key: 'id'));

  ml.Expression<num> _opacityExpr() => ml.Expression<num>.raw(
    fillOpacityExpression(_status, mapLibreOpacity(_b), 'id'),
  );

  void _applyColors() {
    final fill = _fill;
    if (fill == null) return;
    fill
      ..color = _colorExpr()
      ..opacity = _opacityExpr();
  }
}
