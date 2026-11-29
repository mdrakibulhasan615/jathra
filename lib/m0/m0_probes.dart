import 'map_probe.dart';
import 'mapbox_probe.dart';
import 'maplibre_probe.dart';

enum MapProviderKind { mapbox, maplibre }

/// One factory per provider. A missing entry disables its button.
final Map<MapProviderKind, MapProbe Function()> m0Probes = {
  MapProviderKind.mapbox: MapboxProbe.new,
  MapProviderKind.maplibre: MapLibreProbe.new,
};
