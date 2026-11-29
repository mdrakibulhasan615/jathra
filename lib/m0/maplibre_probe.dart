import 'dart:async';

import 'package:flutter/foundation.dart' show ValueListenable, debugPrint, visibleForTesting;
import 'package:flutter/services.dart' show rootBundle;
import 'package:maplibre/maplibre.dart' as ml;
import 'package:material_ui/material_ui.dart';

import 'country_layer.dart';
import 'map_probe.dart';
import 'status_colors.dart';

/// Placeholder for the `land` source data in the style assets (T-017).
const landPlaceholder = '"REPLACE_BY_CODE"';

String styleAssetFor(Brightness b) => b == Brightness.dark
    ? 'assets/m0/maplibre_style_dark.json'
    : 'assets/m0/maplibre_style_light.json';

/// Puts the prepared GeoJSON (valid JSON from [prepareCountries]) into the `land` source.
String injectLand(String style, String geojson) {
  if (!style.contains(landPlaceholder)) throw StateError('Style has no land placeholder.');
  return style.replaceFirst(landPlaceholder, geojson);
}

/// MapLibre test probe (T-017). Own style from assets plus Natural Earth 50m.
/// No tiles, no key, no network. Flat only.
class MapLibreProbe implements MapProbe {
  /// maplibre 0.4.0: non-Mercator projections work on web only (StyleController.setProjection docs).
  static const globeNote =
      'MapLibre globe is not supported on Android (maplibre 0.4.0 supports it on web only). Flat map shown.';

  static const mapErrorText = 'Map failed to load.';

  final _taps = StreamController<String>.broadcast();
  final _error = ValueNotifier<String?>(null);
  final _style = ValueNotifier<ml.MapStyle?>(null);
  final _styles = <Brightness, Future<ml.MapStyle>>{};
  final _status = <String, Status>{};
  ml.FillStyleLayer? _layer;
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
  void setStatus(String iso3, Status status) {
    _status[iso3] = status;
    _applyColors();
  }

  @override
  Widget build(BuildContext context) {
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
                initCamera: ml.CameraUpdate.position(center: ml.Geographic(lon: 10, lat: 20), zoom: 1),
              ),
              onStyleLoaded: (s) => unawaited(_onStyleLoaded(s).catchError((Object e) => setMapError('$e'))),
              onError: (e) => setMapError('${e.kind.name}: ${e.message}'),
            ),
    );
  }

  /// Style JSON is built once per theme. The await always yields, so no notifier changes inside build().
  Future<void> _loadStyle(Brightness b) async {
    try {
      final style = await (_styles[b] ??= _makeStyle(b));
      if (_disposed || b != _brightness) return;
      _layer = null; // the old style and its layer go away.
      _style.value = style;
    } catch (e) {
      _styles.remove(b); // allow a retry on the next theme change.
      setMapError('$e');
    }
  }

  static Future<ml.MapStyle> _makeStyle(Brightness b) async {
    final style = await rootBundle.loadString(styleAssetFor(b));
    final data = await loadCountries(countries50mAsset);
    return ml.MapStyle.json(injectLand(style, data));
  }

  Future<void> _onStyleLoaded(ml.StyleController style) async {
    if (_disposed) return;
    // The status fill uses the `land` source of the style: no second copy of the 50m data.
    final layer = ml.FillStyleLayer(
      id: countriesLayerId,
      sourceId: 'land',
      color: ml.Expression<Color>.raw(fillColorExpression(_status, _brightness ?? Brightness.light)),
      // Unmarked = opacity 0: still on the layer, so a tap on it still calls onClick.
      opacity: ml.Expression<num>.raw(fillOpacityExpression(_status)),
      // Called with the topmost feature of this layer at the tap point. Ocean taps do not call it.
      onClick: (e) {
        final iso3 = e.feature.properties['iso3'];
        if (iso3 is String && !_taps.isClosed) _taps.add(iso3);
      },
    );
    await style.layers.add(layer);
    if (_disposed) return;
    _layer = layer;
    _applyColors(); // statuses set while the layer was added.
  }

  void _applyColors() {
    if (_disposed) return;
    final layer = _layer;
    if (layer == null) return;
    layer.color = ml.Expression<Color>.raw(fillColorExpression(_status, _brightness ?? Brightness.light));
    layer.opacity = ml.Expression<num>.raw(fillOpacityExpression(_status));
  }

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
    _style.dispose();
  }
}
