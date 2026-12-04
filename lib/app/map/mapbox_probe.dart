import 'dart:async';

import 'package:flutter/foundation.dart'
    show ValueListenable, debugPrint, visibleForTesting;
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart' as mb;
import 'package:material_ui/material_ui.dart';

import '../../design/design.dart' show Gap, MapFill;
import '../safe_error.dart';
import '../shell.dart' show Shell;
import 'country_layer.dart';
import 'map_probe.dart';
import 'status_colors.dart';

/// Countries `fill-opacity` on Mapbox. Unmarked = 0.01, not 0: the globe TapInteraction may skip
/// features at opacity 0, so a new user could not mark a first country. Return to 0 only after a
/// device check proves taps work. MapLibre uses its own path ([fillOpacityExpression]).
@visibleForTesting
List<Object> mapboxTintOpacity(Map<String, Status> statuses) => tintOpacityByZoom(statuses, unmarked: 0.01);

/// Mapbox test probe (T-003). Public token comes from `--dart-define-from-file=env.local.json`.
class MapboxProbe implements MapProbe {
  MapboxProbe() {
    if (_token.isEmpty) {
      _error.value = 'Mapbox token missing. Run with --dart-define-from-file=env.local.json.';
    } else {
      mb.MapboxOptions.setAccessToken(_token);
    }
  }

  static const _token = String.fromEnvironment('MAPBOX_TOKEN');

  final _taps = StreamController<String>.broadcast();
  final _error = ValueNotifier<String?>(null);
  final _status = <String, Status>{};
  mb.MapboxMap? _map;
  Widget? _widget;
  bool _ready = false;
  bool _globe = true;
  bool _disposed = false;
  double _dpr = 1;
  double? _ornamentBottom; // logical px; applied to the map after the frame
  Brightness? _brightness;
  Brightness? _loadedBrightness; // brightness of the style last requested.
  Brightness?
  _initialBrightness; // brightness of the style the widget was created with.

  @override
  Stream<String> get onCountryTap => _taps.stream;

  @override
  ValueListenable<String?> get error => _error;

  @override
  void setProjection(bool globe) {
    _globe = globe;
    _applyProjection();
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
    if (_disposed) return;
    _guard(
      _map?.flyTo(
        mb.CameraOptions(
          center: mb.Point(coordinates: mb.Position(lon, lat)),
          zoom: zoom,
        ),
        mb.MapAnimationOptions(duration: 800),
      ),
    );
  }

  @override
  void zoomBy(double delta) {
    final map = _map;
    if (map == null || _disposed) return;
    _guard(
      map.getCameraState().then(
        (s) => _disposed
            ? null
            : map.easeTo(mb.CameraOptions(zoom: s.zoom + delta), mb.MapAnimationOptions(duration: 300)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_token.isEmpty) return const SizedBox.expand();
    _dpr = MediaQuery.maybeDevicePixelRatioOf(context) ?? 1;
    // Logo and attribution sit in the clear strip above the pill (licence: keep both visible).
    final bottom = Shell.pillTop(context) + Gap.x1;
    if (bottom != _ornamentBottom) {
      _ornamentBottom = bottom;
      WidgetsBinding.instance.addPostFrameCallback((_) => _applyOrnaments());
    }
    final b = Theme.brightnessOf(context);
    _initialBrightness ??= b;
    if (_brightness != b) {
      _brightness = b;
      // No side effect in build(): run the reload after the frame.
      WidgetsBinding.instance.addPostFrameCallback((_) => _onThemeChanged());
    }
    // Same instance on every page rebuild, so the platform view is not rebuilt per frame.
    return _widget ??= mb.MapWidget(
      key: const ValueKey('mapbox-map'),
      styleUri: _styleFor(_initialBrightness!),
      // TLHC_VD + texture view: Flutter composes the map as a texture, so the glass can sample it.
      // ignore: experimental_member_use
      androidHostingMode: mb.AndroidPlatformViewHostingMode.TLHC_VD,
      textureView: true,
      onMapCreated: _onMapCreated,
      onStyleLoadedListener: (_) => _guard(_onStyleLoaded()),
      onMapLoadErrorListener: (e) =>
          _setError('Mapbox error (${e.type.name}): ${_redact(e.message)}'),
    );
  }

  static String _styleFor(Brightness b) =>
      b == Brightness.dark ? mb.MapboxStyles.DARK : mb.MapboxStyles.LIGHT;

  /// Reloads the basemap when the theme differs from the loaded style.
  void _onThemeChanged() {
    final map = _map;
    final b = _brightness;
    if (map == null || b == null || b == _loadedBrightness || _disposed) {
      return; // _onMapCreated handles map == null.
    }
    _loadedBrightness = b;
    _ready =
        false; // the reload removes our layer; _onStyleLoaded adds it again.
    _guard(map.loadStyleURI(_styleFor(b)));
  }

  void _onMapCreated(mb.MapboxMap map) {
    if (_disposed) return;
    _map = map;
    _loadedBrightness = _initialBrightness;
    _onThemeChanged(); // the theme may have changed before the map existed.
    // Full-bleed map: the top ornaments sit under the status bar. Logo and attribution stay (licence).
    _guard(map.scaleBar.updateSettings(mb.ScaleBarSettings(enabled: false)));
    _guard(map.compass.updateSettings(mb.CompassSettings(enabled: false)));
    _applyOrnaments();
    _guard(
      map.setCamera(
        mb.CameraOptions(
          center: mb.Point(coordinates: mb.Position(10, 20)),
          zoom: 1,
        ),
      ),
    );
    // Layer-targeted tap = rendered-feature query at the tap point, on our layer only.
    map.addInteraction(
      mb.TapInteraction(mb.FeaturesetDescriptor(layerId: countriesLayerId), (
        f,
        _,
      ) {
        final iso3 = f.properties['iso3'];
        if (iso3 is String && !_taps.isClosed) _taps.add(iso3);
      }),
      interactionID: 'm0-country-tap',
    );
  }

  Future<void> _onStyleLoaded() async {
    final map = _map;
    if (map == null || _disposed) return;
    // shortcut: Antarctica clamped to +-85.05 on both maps; the Mapbox style draws its own pale pole cap; revisit if the globe pole matters
    final data = await loadCountries(
      countries50mAsset,
      clampForMercator: true,
    );
    if (_disposed) return;
    // A second style load can overlap this one: remove first so nothing is added twice.
    for (final id in const [countriesDotLayerId, countriesBorderLayerId, countriesPatternLayerId, countriesLayerId]) {
      if (await map.styleLayerExists(id)) await map.removeStyleLayer(id);
    }
    for (final id in const [countriesDotSourceId, countriesSourceId]) {
      if (await map.styleSourceExists(id)) await map.removeStyleSource(id);
    }
    if (_disposed) return;
    await map.addSource(mb.GeoJsonSource(id: countriesSourceId, data: data));
    await map.addLayer(
      mb.FillLayer(
        id: countriesLayerId,
        sourceId: countriesSourceId,
        fillColorExpression: fillColorExpression(
          _status,
          _brightness ?? Brightness.light,
        ),
        fillOpacityExpression: mapboxTintOpacity(_status),
      ),
    );
    if (await _addPatternImages(map)) {
      await map.addLayer(
        mb.FillLayer(
          id: countriesPatternLayerId,
          sourceId: countriesSourceId,
          minZoom: MapFill.zSolid,
          filter: patternFilter(_status),
          fillPatternExpression: patternImageExpression(_status),
          fillOpacityExpression: patternOpacityExpression,
        ),
      );
    }
    await map.addLayer(
      mb.LineLayer(
        id: countriesBorderLayerId,
        sourceId: countriesSourceId,
        lineColor: MapFill.borderColor.toARGB32(),
        lineWidth: MapFill.borderWidth,
        lineOpacity: MapFill.borderOpacity,
      ),
    );
    await _addDots(map);
    await _hideBasemapBorders(map);
    _ready = true;
    _applyProjection();
    _applyColors();
  }

  /// Pattern images for this style load. Failure: tint only (false), the globe still works.
  Future<bool> _addPatternImages(mb.MapboxMap map) async {
    try {
      // StyleImage.fromImage reads premultiplied rawRgba (what Mapbox takes).
      await addPatternImages(
        _dpr,
        (id, img, ratio) async => map.addImage(id, ratio, await mb.StyleImage.fromImage(img)),
      );
      return true;
    } catch (e) {
      debugPrint('Mapbox pattern images failed, tint only: ${safeError(e)}');
      return false;
    }
  }

  /// Status dots above the border line. No tap interaction on them: taps still go to the fill layer.
  /// Failure: no dots, the globe still works.
  Future<void> _addDots(mb.MapboxMap map) async {
    try {
      final data = await loadDots();
      if (_disposed) return;
      final opacity = dotOpacityExpression();
      await map.addSource(mb.GeoJsonSource(id: countriesDotSourceId, data: data));
      await map.addLayer(
        mb.CircleLayer(
          id: countriesDotLayerId,
          sourceId: countriesDotSourceId,
          filter: dotFilter(_status),
          circleColorExpression: fillColorExpression(_status, _brightness ?? Brightness.light),
          circleRadius: MapFill.dotRadius,
          circleOpacityExpression: opacity,
          circleStrokeWidth: MapFill.dotStroke,
          circleStrokeColor: MapFill.dotStrokeColor.toARGB32(),
          circleStrokeOpacityExpression: opacity,
        ),
      );
    } catch (e) {
      debugPrint('Mapbox dots failed, no dots: ${safeError(e)}');
    }
  }

  /// Our white border line replaces the basemap country borders. A failure keeps both.
  Future<void> _hideBasemapBorders(mb.MapboxMap map) async {
    try {
      for (final l in await map.getStyleLayers()) {
        if (l != null && l.id.startsWith('admin-0-boundary')) {
          await map.setStyleLayerProperty(l.id, 'visibility', 'none');
        }
      }
    } catch (e) {
      debugPrint('Mapbox basemap borders not hidden: ${safeError(e)}');
    }
  }

  void _applyOrnaments() {
    final map = _map;
    final bottom = _ornamentBottom;
    if (map == null || bottom == null || _disposed) return;
    // Margins are logical px: the Android plugin converts them to device px.
    _guard(
      map.logo.updateSettings(
        mb.LogoSettings(position: mb.OrnamentPosition.BOTTOM_LEFT, marginBottom: bottom),
      ),
    );
    _guard(
      map.attribution.updateSettings(
        mb.AttributionSettings(position: mb.OrnamentPosition.BOTTOM_LEFT, marginBottom: bottom),
      ),
    );
  }

  void _applyProjection() {
    final map = _map;
    if (map == null || _disposed) return;
    _guard(
      map.setProjection(
        mb.StyleProjection(
          name: _globe
              ? mb.StyleProjectionName.globe
              : mb.StyleProjectionName.mercator,
        ),
      ),
    );
  }

  void _applyColors() {
    final map = _map;
    if (map == null || !_ready || _disposed) return;
    _guard(
      map.setStyleLayerProperty(
        countriesLayerId,
        'fill-color',
        fillColorExpression(_status, _brightness ?? Brightness.light),
      ),
    );
    _guard(map.setStyleLayerProperty(countriesLayerId, 'fill-opacity', mapboxTintOpacity(_status)));
    _guard(_applyPattern(map));
    _guard(_applyDots(map));
  }

  /// The dot layer is missing after a dot failure: skip it.
  Future<void> _applyDots(mb.MapboxMap map) async {
    if (!await map.styleLayerExists(countriesDotLayerId) || _disposed) return;
    await map.setStyleLayerProperty(countriesDotLayerId, 'filter', dotFilter(_status));
    await map.setStyleLayerProperty(
      countriesDotLayerId,
      'circle-color',
      fillColorExpression(_status, _brightness ?? Brightness.light),
    );
  }

  /// The pattern layer is missing after an image failure: skip it.
  Future<void> _applyPattern(mb.MapboxMap map) async {
    if (!await map.styleLayerExists(countriesPatternLayerId) || _disposed) return;
    await map.setStyleLayerProperty(countriesPatternLayerId, 'filter', patternFilter(_status));
    await map.setStyleLayerProperty(countriesPatternLayerId, 'fill-pattern', patternImageExpression(_status));
  }

  void _guard(Future<void>? f) => f?.catchError(
    (Object e) => _setError('Mapbox call failed: ${_redact('$e')}'),
  );

  void _setError(String msg) {
    if (!_disposed) _error.value = msg;
  }

  /// Error text can hold request URLs. Never show the token.
  static String _redact(String s) {
    final out = s.replaceAll(
      RegExp(r'access_token=[^&\s]+'),
      'access_token=***',
    );
    return _token.isEmpty ? out : out.replaceAll(_token, '***');
  }

  @override
  void dispose() {
    _disposed = true;
    _map = null;
    _taps.close();
    _error.dispose();
  }
}
