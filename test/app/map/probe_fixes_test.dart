import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show Brightness;
import 'package:summit_tracker/app/map/mapbox_probe.dart';
import 'package:summit_tracker/app/map/maplibre_probe.dart';
import 'package:summit_tracker/app/map/status_colors.dart';

void main() {
  test('Mapbox keeps unmarked countries at 0.01 opacity so globe taps hit them', () {
    expect(mapboxTintOpacity(const {}), ['literal', 0.01]);
    expect(mapboxTintOpacity(const {'FRA': Status.been}).toString(), contains('0.01'));
  });

  test('MapLibre shows a fixed message, not raw exception text', () {
    final p = MapLibreProbe();
    p.setMapError('PlatformException(java.net.UnknownHostException: x)');
    expect(p.error.value, MapLibreProbe.mapErrorText);
    expect(p.error.value, 'Map failed to load.');
    p.dispose();
  });

  test('MapLibre globe request stays flat and shows the note', () {
    final p = MapLibreProbe();
    expect(p.error.value, isNull);
    p.setProjection(true);
    expect(p.error.value, MapLibreProbe.globeNote);
    p.setProjection(false);
    expect(p.error.value, isNull);
    p.dispose();
  });

  test('MapLibre dispose disposes the error notifier', () {
    final p = MapLibreProbe()..dispose();
    expect(() => p.error.addListener(() {}), throwsStateError);
  });

  test('Mapbox dispose disposes the error notifier', () {
    final p = MapboxProbe()..dispose();
    expect(() => p.error.addListener(() {}), throwsStateError);
  });

  for (final b in Brightness.values) {
    test(
      'MapLibre style ${b.name}: water, land, borders on the land source',
      () {
        final raw = File(styleAssetFor(b)).readAsStringSync();
        final style = jsonDecode(raw) as Map<String, Object?>;
        expect(style['version'], 8);
        expect((style['sources'] as Map)['land'], {
          'type': 'geojson',
          'data': 'REPLACE_BY_CODE',
        });
        final layers = (style['layers'] as List).cast<Map<String, Object?>>();
        expect([for (final l in layers) l['id']], ['water', 'land', 'borders']);
        expect(
          [for (final l in layers) l['type']],
          ['background', 'fill', 'line'],
        );
        expect(layers[1]['source'], 'land');
        expect(layers[2]['source'], 'land');

        const geo = '{"type":"FeatureCollection","features":[]}';
        final injected =
            jsonDecode(injectLand(raw, geo)) as Map<String, Object?>;
        expect((injected['sources'] as Map)['land']['data'], {
          'type': 'FeatureCollection',
          'features': [],
        });
      },
    );
  }

  test('injectLand fails without the placeholder', () {
    expect(() => injectLand('{}', '{}'), throwsStateError);
  });
}
