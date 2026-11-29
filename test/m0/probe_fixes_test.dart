import 'package:flutter_test/flutter_test.dart';
import 'package:summit_tracker/m0/mapbox_probe.dart';
import 'package:summit_tracker/m0/maplibre_probe.dart';

void main() {
  test('MapLibre shows a fixed message, not raw exception text', () {
    final p = MapLibreProbe();
    p.setMapError('PlatformException(java.net.UnknownHostException: demotiles)');
    expect(p.error.value, MapLibreProbe.mapErrorText);
    expect(p.error.value, isNot(contains('Java')));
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
}
