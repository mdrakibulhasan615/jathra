import 'dart:async';

import 'package:flutter/foundation.dart'
    show ValueListenable, visibleForTesting;
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart' as mb;
import 'package:material_ui/material_ui.dart';

import 'country_layer.dart';
import 'map_probe.dart';
import 'status_colors.dart';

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
  Widget build(BuildContext context) {
    if (_token.isEmpty) return const SizedBox.expand();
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
    if (await map.styleLayerExists(countriesLayerId)) {
      await map.removeStyleLayer(countriesLayerId);
    }
    if (await map.styleSourceExists(countriesSourceId)) {
      await map.removeStyleSource(countriesSourceId);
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
        fillOpacity: countriesOpacity,
      ),
    );
    _ready = true;
    _applyProjection();
    _applyColors();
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
