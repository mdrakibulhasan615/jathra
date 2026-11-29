import 'map_probe.dart';
import 'mapbox_probe.dart';
import 'maplibre_probe.dart';

enum MapProviderKind { mapbox, maplibre }

/// One factory per provider. Add an enum value and an entry to try another provider.
final Map<MapProviderKind, MapProbe Function()> m0Probes = {
  MapProviderKind.mapbox: MapboxProbe.new,
  MapProviderKind.maplibre: MapLibreProbe.new,
};
