import 'dart:async';
import 'dart:convert';

import '../../data/data.dart';
import 'peak_filter.dart';
import 'peak_pin_style.dart';

/// One peak as the map and the share card need it (T-039). [rank] = world rank "in Jathra".
class MapPeak {
  const MapPeak({
    required this.id,
    required this.name,
    required this.height,
    required this.rank,
    required this.lat,
    required this.lon,
    this.climbed = false,
    this.wishlisted = false,
  });

  final String id, name;
  final int height, rank;
  final double lat, lon;
  final bool climbed, wishlisted;

  /// Climbed wins: a climb ends the wishlist entry anyway.
  PinKind get kind => climbed
      ? PinKind.climbed
      : wishlisted
      ? PinKind.wishlist
      : PinKind.notClimbed;
}

/// Peaks that [f] shows. Same list when all show.
List<MapPeak> peaksFor(List<MapPeak> all, PeakFilter f) => f == PeakFilter.all
    ? all
    : [
        for (final p in all)
          if (f.shows(climbed: p.climbed, wishlisted: p.wishlisted)) p,
      ];

/// GeoJSON point collection of [peaks] (already filtered). Properties: `id`, `kind` (PinKind name).
String peakGeoJson(List<MapPeak> peaks) => jsonEncode({
  'type': 'FeatureCollection',
  'features': [
    for (final p in peaks)
      {
        'type': 'Feature',
        'geometry': {
          'type': 'Point',
          'coordinates': [p.lon, p.lat],
        },
        'properties': {'id': p.id, 'kind': p.kind.name},
      },
  ],
});

/// All peaks with their state: one world-scope query (every peak has a world rank) + two id sets.
Future<List<MapPeak>> loadMapPeaks(PeaksRepository repo) async {
  final ranked = await repo.rankedPeaks(const PeakScope.world());
  final climbed = await repo.climbedPeakIds();
  final wish = (await repo.wishlist()).toSet();
  return [
    for (final r in ranked)
      MapPeak(
        id: r.peak.id,
        name: r.peak.name,
        height: r.peak.height,
        rank: r.rank,
        lat: r.peak.lat,
        lon: r.peak.lon,
        climbed: climbed.contains(r.peak.id),
        wishlisted: wish.contains(r.peak.id),
      ),
  ];
}

// MapLibre layer ids and expressions (raw style JSON; PeakPin holds the look).
const peakSourceId = 'peaks';
const peakClusterLayerId = 'peaks-cluster';
const peakPinLayerId = 'peaks-pin';
const peakHitLayerId = 'peaks-hit';
const peakClusterHitLayerId = 'peaks-cluster-hit';

/// Invisible tap target (dp radius) around each pin.
const peakHitRadius = 20.0;

/// One tap = one winner. A country tap waits a moment; a peak/cluster tap just before or after drops it
/// (MapLibre calls the layers in no fixed order). The first country tap in the window wins.
class TapArbiter {
  TapArbiter({this.delay = const Duration(milliseconds: 60)});
  final Duration delay;
  Timer? _t;

  void country(void Function() fire) {
    if (_t?.isActive ?? false) return;
    _t = Timer(delay, fire);
  }

  void claim() {
    _t?.cancel();
    _t = Timer(delay, () {}); // blocks a country tap that arrives after the peak
  }

  void dispose() => _t?.cancel();
}

final peakIsCluster = <Object>['has', 'point_count'];
final peakIsPin = <Object>['!', peakIsCluster];

/// Symbol image per feature: `peak-` + kind name (images are registered from [PeakPin.png]).
final peakPinImage = <Object>['concat', 'peak-', ['get', 'kind']];

/// Draw order: climbed on top of wishlist on top of plain (symbol-sort-key, higher = on top).
final peakPinSort = <Object>[
  'match',
  ['get', 'kind'],
  PinKind.climbed.name,
  2,
  PinKind.wishlist.name,
  1,
  0,
];

/// Cluster image by count: ['step', count, img0, n1, img1, ...] (images from [PeakPin.clusterSteps]).
final peakClusterImage = <Object>[
  'step',
  ['get', 'point_count'],
  PeakPin.clusterImageId(0),
  for (var i = 1; i < PeakPin.clusterSteps.length; i++) ...[PeakPin.clusterSteps[i].$1, PeakPin.clusterImageId(i)],
];
