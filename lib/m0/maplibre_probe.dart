import 'dart:async';

import 'package:flutter/foundation.dart' show ValueListenable, debugPrint, visibleForTesting;
import 'package:maplibre/maplibre.dart' as ml;
import 'package:material_ui/material_ui.dart';

import 'country_layer.dart';
import 'map_probe.dart';
import 'status_colors.dart';

/// MapLibre test probe (T-003). Free keyless tiles: the MapLibre demo style
/// (https://demotiles.maplibre.org/style.json). It has no dark variant.
class MapLibreProbe implements MapProbe {
  /// maplibre 0.4.0: non-Mercator projections work on web only (StyleController.setProjection docs).
  static const globeNote =
      'MapLibre globe is not supported on Android (maplibre 0.4.0 supports it on web only). Flat map shown.';

  final _taps = StreamController<String>.broadcast();
  final _error = ValueNotifier<String?>(null);
  final _status = <String, Status>{};
  ml.FillStyleLayer? _layer;
  Widget? _widget;
  String? _mapError;
  bool _globe = true;
  bool _disposed = false;
  Brightness _brightness = Brightness.light;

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
  void setStatus(String iso3, Status status) {
    _status[iso3] = status;
    _applyColors();
  }

  @override
  Widget build(BuildContext context) {
    final b = Theme.brightnessOf(context);
    if (b != _brightness) {
      _brightness = b;
      _applyColors();
    }
    // Same instance on every page rebuild, so the map is not rebuilt per frame.
    return _widget ??= ml.MapLibreMap(
      key: const ValueKey('maplibre-map'),
      options: const ml.MapOptions(
        style: ml.MapStyle.demo,
        initCamera: ml.CameraUpdate.position(center: ml.Geographic(lon: 10, lat: 20), zoom: 1),
      ),
      onStyleLoaded: (style) => unawaited(_onStyleLoaded(style).catchError(
          (Object e) => setMapError('$e'))),
      onError: (e) => setMapError('${e.kind.name}: ${e.message}'),
    );
  }

  Future<void> _onStyleLoaded(ml.StyleController style) async {
    final data = await loadCountries();
    if (_disposed) return;
    await style.sources.add(ml.GeoJsonSource.data(id: countriesSourceId, data: ml.GeoJsonData.text(data)));
    final layer = ml.FillStyleLayer(
      id: countriesLayerId,
      sourceId: countriesSourceId,
      color: ml.Expression<Color>.raw(fillColorExpression(_status, _brightness)),
      opacity: const ml.Expression.literal(countriesOpacity),
      // Called with the topmost feature of this layer at the tap point. Ocean taps do not call it.
      onClick: (e) {
        final iso3 = e.feature.properties['iso3'];
        if (iso3 is String && !_taps.isClosed) _taps.add(iso3);
      },
    );
    await style.layers.add(layer);
    _layer = layer;
  }

  void _applyColors() {
    if (_disposed) return;
    _layer?.color = ml.Expression<Color>.raw(fillColorExpression(_status, _brightness));
  }

  static const mapErrorText = 'No network. Map tiles did not load.';

  /// Raw text goes to the log only. The screen shows a fixed message.
  @visibleForTesting
  void setMapError(String raw) {
    debugPrint('MapLibre error: $raw');
    _mapError = mapErrorText;
    _showError();
  }

  void _showError() {
    if (!_disposed) _error.value = _mapError ?? (_globe ? globeNote : null);
  }

  @override
  void dispose() {
    _disposed = true;
    _layer = null;
    _taps.close();
    _error.dispose();
  }
}
