import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/services.dart' show rootBundle;
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart' as mb;
import 'package:material_ui/material_ui.dart';

import '../../design/tokens/colors.dart';
import '../status_colors.dart';
import 'route3d_controller.dart';
import 'route_data.dart';

const routesAsset = 'assets/m0/routes_demo.json';

const tileNotePrefix = 'Map tiles did not load (slow or offline): ';

/// Quiet time after the last tile error before the tile note can go away.
const tileNoteQuiet = Duration(seconds: 2);

/// True when the tile note must go: the map was idle after the last tile error,
/// and [tileNoteQuiet] has passed with no new tile error.
bool clearTileNote(
  String? note,
  DateTime? lastTileError,
  DateTime? lastIdle,
  DateTime now,
) =>
    note != null &&
    note.startsWith(tileNotePrefix) &&
    (lastTileError == null ||
        (lastIdle != null &&
            lastIdle.isAfter(lastTileError) &&
            now.difference(lastTileError) >= tileNoteQuiet));

/// Fit padding in logical pixels: 48, but at most 15 % of the short side, so a small
/// map (for example under a tall banner) still has room for the route.
double fitPadding(double width, double height) {
  final short = width < height ? width : height;
  final p = short * 0.15;
  return p < 48 ? (p < 0 ? 0 : p) : 48;
}

/// Mapbox 3D terrain route for T-005. Token and error redaction follow MapboxProbe.
class MapboxRoute3d implements Route3dController {
  MapboxRoute3d({String asset = routesAsset}) {
    if (_token.isEmpty) {
      _error.value = 'Mapbox token missing. Run with --dart-define-from-file=env.local.json.';
    } else {
      mb.MapboxOptions.setAccessToken(_token);
    }
    _load(asset);
  }

  static const _token = String.fromEnvironment('MAPBOX_TOKEN');
  static const _demId = 'mapbox-dem';
  static const _srcId = 'm0-route';
  static const _hillId = 'route3d-hillshade';
  static const _flightId = 'm0-route-flight';
  static const _hikeId = 'm0-route-hike';
  static const _stopId = 'm0-route-stops';
  static const _layers = [_stopId, _hikeId, _flightId, _hillId];
  static const _slowNote =
      'Terrain tiles are slow or offline. The map can look flat.';

  final _error = ValueNotifier<String?>(null);
  final _note = ValueNotifier<String?>(null);
  final _replaying = ValueNotifier<bool>(false);
  final _routeInfo = ValueNotifier<List<RouteInfo>>(const []);
  final _selected = ValueNotifier<String?>(null);
  List<TripRoute> _routes = const [];
  mb.MapboxMap? _map;
  Widget? _widget;
  final _readyN = ValueNotifier<bool>(false);
  // Our sources and layers are in the current style.
  bool get _ready => _readyN.value;
  set _ready(bool v) {
    if (!_disposed) _readyN.value = v;
  }

  bool _styleLoaded = false; // one style setup has ended (for the first fit).
  bool _fitted = false;
  bool _disposed = false;
  Brightness? _brightness;
  Brightness? _loadedBrightness;
  Brightness? _initialBrightness;
  // Same defaults as Route3dPage.
  bool _terrain = true;
  double _exaggeration = 1.5;
  double _pitch = 60;
  int _replayGen = 0; // a new value stops the running replay loop.
  Timer? _slowTimer;
  Future<void> _styleJob = Future.value(); // style setups run one at a time.
  Completer<void>? _idle;
  Timer? _noteTimer;
  DateTime? _tileErrAt; // time of the last tile load error.
  DateTime? _idleAt; // time of the last map idle event.
  Size? _mapSize; // last layout size of the map area.

  @override
  ValueListenable<List<RouteInfo>> get routes => _routeInfo;
  @override
  ValueListenable<String?> get selectedRouteId => _selected;
  @override
  ValueListenable<bool> get ready => _readyN;
  @override
  ValueListenable<String?> get error => _error;
  @override
  ValueListenable<String?> get note => _note;
  @override
  ValueListenable<bool> get replaying => _replaying;

  TripRoute? get _route =>
      _routes.where((r) => r.id == _selected.value).firstOrNull;

  Future<void> _load(String asset) async {
    try {
      final set = parseRoutes(await rootBundle.loadString(asset));
      if (_disposed) return;
      _routes = set.routes;
      _routeInfo.value = [
        for (final r in _routes) RouteInfo(id: r.id, title: r.title),
      ];
      _selected.value ??= _routes.first.id;
      _pushRoute();
      _maybeFirstFit();
    } on RouteDataException catch (e) {
      _setError('Route data is bad: ${e.message}');
    } catch (e) {
      _setError('Route data did not load: $e');
    }
  }

  @override
  Widget buildMap(BuildContext context) {
    if (_token.isEmpty) return const SizedBox.expand();
    final b = Theme.brightnessOf(context);
    _initialBrightness ??= b;
    if (_brightness != b) {
      _brightness = b;
      // No side effect in build(): run the reload after the frame.
      WidgetsBinding.instance.addPostFrameCallback((_) => _onThemeChanged());
    }
    return LayoutBuilder(
      builder: (_, c) {
        final size = c.biggest;
        final old = _mapSize;
        _mapSize = size;
        // The map area changed size (a banner came or went): fit again after the frame.
        if (old != null && old != size && _fitted && !_replaying.value) {
          WidgetsBinding.instance.addPostFrameCallback((_) => _guard(_fit()));
        }
        return _mapWidget();
      },
    );
  }

  Widget _mapWidget() {
    return _widget ??= mb.MapWidget(
      key: const ValueKey('mapbox-route3d'),
      styleUri: _styleFor(_initialBrightness!),
      onMapCreated: _onMapCreated,
      onStyleLoadedListener: (_) => _queueSetup(),
      onMapIdleListener: (_) => _onIdle(),
      onMapLoadErrorListener: (e) {
        if (e.sourceId == _demId || e.type == mb.MapLoadErrorType.TILE) {
          _tileErrAt = DateTime.now();
          _setNote('$tileNotePrefix${_redact(e.message)}');
        } else {
          _setError('Mapbox error (${e.type.name}): ${_redact(e.message)}');
        }
      },
    );
  }

  static String _styleFor(Brightness b) =>
      b == Brightness.dark ? mb.MapboxStyles.DARK : mb.MapboxStyles.LIGHT;

  void _onThemeChanged() {
    final map = _map;
    final b = _brightness;
    if (map == null || b == null || b == _loadedBrightness || _disposed) return;
    _loadedBrightness = b;
    // Do not trust only the style-loaded event: when the load ends, run the setup too.
    // The setup is serial and removes before it adds, so a second run is safe.
    _guard(
      map.loadStyleURI(_styleFor(b)).then((_) {
        _queueSetup();
        _repaint();
      }),
    );
  }

  void _onMapCreated(mb.MapboxMap map) {
    if (_disposed) return;
    _map = map;
    _loadedBrightness = _initialBrightness;
    _onThemeChanged(); // the theme may have changed before the map existed.
    _guard(map.setCamera(mb.CameraOptions(pitch: _pitch)));
  }

  void _queueSetup() {
    _styleJob = _styleJob
        .then((_) => _setupStyle())
        .catchError(
          (Object e) => _setNote('Style setup failed: ${_redact('$e')}'),
        );
  }

  /// Adds the DEM, terrain, hillshade and route layers to the current style.
  Future<void> _setupStyle() async {
    final map = _map;
    if (map == null || _disposed) return;
    _ready = false;
    final b = _brightness ?? Brightness.light;
    try {
      for (final id in _layers) {
        if (await map.styleLayerExists(id)) await map.removeStyleLayer(id);
      }
      if (await map.styleSourceExists(_srcId)) {
        await map.removeStyleSource(_srcId);
      }
      if (await map.styleSourceExists(_demId)) {
        await map.removeStyleTerrain(); // the terrain holds the DEM source.
        await map.removeStyleSource(_demId);
      }
      if (_disposed) return;
      await map.setProjection(
        mb.StyleProjection(name: mb.StyleProjectionName.mercator),
      );
      await map.addSource(
        mb.RasterDemSource(
          id: _demId,
          url: 'mapbox://mapbox.mapbox-terrain-dem-v1',
          tileSize: 514,
          maxzoom: 14,
        ),
      );
      // Always on (also with terrain off), so relief reads on the flat classic styles.
      // Added first, so it is below the route layers.
      final c = AppColors.forBrightness(b);
      final dark = b == Brightness.dark;
      await map.addLayer(
        mb.HillshadeLayer(
          id: _hillId,
          sourceId: _demId,
          hillshadeExaggeration: 0.6,
          hillshadeShadowColor: (dark ? c.background : c.text).toARGB32(),
          hillshadeHighlightColor: (dark ? c.outlineStrong : c.surface)
              .toARGB32(),
          hillshadeAccentColor: (dark ? c.outline : c.outlineStrong).toARGB32(),
        ),
      );
      int color(Status s) => statusColor(s, b).toARGB32();
      final r = _route;
      await map.addSource(
        mb.GeoJsonSource(
          id: _srcId,
          data: r == null ? _emptyGeoJson : routeGeoJson(r),
          lineMetrics: true,
        ),
      );
      await map.addLayer(
        mb.LineLayer(
          id: _flightId,
          sourceId: _srcId,
          filter: const [
            '==',
            ['get', 'kind'],
            'flight',
          ],
          lineColor: color(Status.wishlist),
          lineWidth: 3,
          lineDasharray: const [2, 2],
        ),
      );
      // Draped on the terrain. Round 1 used lineElevationReference GROUND + lineZOffset;
      // removed as a suspect for the render stalls (not proven).
      await map.addLayer(
        mb.LineLayer(
          id: _hikeId,
          sourceId: _srcId,
          filter: const [
            '==',
            ['get', 'kind'],
            'hike',
          ],
          lineColor: color(Status.been),
          lineWidth: 4,
          lineCap: mb.LineCap.ROUND,
          lineJoin: mb.LineJoin.ROUND,
        ),
      );
      await map.addLayer(
        mb.CircleLayer(
          id: _stopId,
          sourceId: _srcId,
          filter: const [
            '==',
            ['get', 'kind'],
            'stop',
          ],
          circleColor: color(Status.lived),
          circleRadius: 6,
          circlePitchAlignment: mb.CirclePitchAlignment.MAP,
        ),
      );
    } catch (e) {
      _setNote('Map layers did not load fully: ${_redact('$e')}');
    } finally {
      // Never leave the controls dead after a style load.
      _ready = !_disposed;
    }
    if (_disposed) return;
    try {
      await _applyTerrain();
    } catch (e) {
      _setNote('Terrain did not load: ${_redact('$e')}');
    }
    _styleLoaded = true;
    _repaint();
    _maybeFirstFit();
    _slowTimer?.cancel();
    _slowTimer = Timer(const Duration(seconds: 10), () => _setNote(_slowNote));
  }

  static const _emptyGeoJson = '{"type":"FeatureCollection","features":[]}';

  void _onIdle() {
    _slowTimer?.cancel();
    if (!_disposed && _note.value == _slowNote) _note.value = null;
    _idleAt = DateTime.now();
    // Idle can come less than 2 s after a tile error: check again when 2 s have passed.
    _noteTimer?.cancel();
    _noteTimer = Timer(tileNoteQuiet, _maybeClearTileNote);
    _maybeClearTileNote();
    final idle = _idle;
    _idle = null;
    if (idle != null && !idle.isCompleted) idle.complete();
  }

  void _maybeClearTileNote() {
    if (_disposed) return;
    if (clearTileNote(_note.value, _tileErrAt, _idleAt, DateTime.now())) {
      _note.value = null;
    }
  }

  Future<void> _applyTerrain() async {
    final map = _map;
    if (map == null || !_ready || _disposed) return;
    if (_terrain) {
      await map.setStyleTerrain(
        jsonEncode({'source': _demId, 'exaggeration': _exaggeration}),
      );
    } else {
      try {
        await map.removeStyleTerrain();
      } catch (_) {
        await map.setStyleTerrainProperty('exaggeration', 0.0);
      }
    }
    _repaint();
  }

  void _repaint() {
    if (!_disposed) _guard(_map?.triggerRepaint());
  }

  void _pushRoute() {
    final map = _map;
    final r = _route;
    if (map == null || r == null || !_ready || _disposed) return;
    _guard(map.setStyleSourceProperty(_srcId, 'data', routeGeoJson(r)));
    _repaint();
  }

  /// The first fit waits for both the style setup and the parsed routes.
  void _maybeFirstFit() {
    if (_fitted || !_styleLoaded || _route == null || _map == null) return;
    _fitted = true;
    _guard(_fit());
  }

  /// Fits the camera to the selected route, at the current pitch.
  Future<void> _fit() async {
    final map = _map;
    final r = _route;
    if (map == null || r == null || _disposed) return;
    final pts = [
      for (final l in r.legs)
        for (final c in legLine(l))
          mb.Point(coordinates: mb.Position(c[0], c[1])),
    ];
    // Use the current native map size, so the fit is right after the map area changes.
    final size = await map.getSize();
    final p = fitPadding(size.width, size.height);
    if (_disposed) return;
    final cam = await map.cameraForCoordinatesPadding(
      pts,
      mb.CameraOptions(pitch: _pitch, bearing: 0),
      mb.MbxEdgeInsets(top: p, left: p, bottom: p, right: p),
      replayMaxZoom,
      null,
    );
    if (_disposed) return;
    await map.easeTo(cam, mb.MapAnimationOptions(duration: replayStepMs));
    _repaint();
  }

  @override
  void setTerrain(bool on) {
    _terrain = on;
    _guard(_applyTerrain());
  }

  @override
  void setExaggeration(double value) {
    _exaggeration = value;
    final map = _map;
    if (map == null || !_ready || !_terrain || _disposed) return;
    _guard(
      map
          .setStyleTerrainProperty('exaggeration', value)
          .then((_) => _repaint()),
    );
  }

  @override
  void setPitch(double degrees) {
    _pitch = degrees;
    final map = _map;
    if (map == null || _disposed) return;
    _guard(
      map.setCamera(mb.CameraOptions(pitch: degrees)).then((_) => _repaint()),
    );
  }

  @override
  void selectRoute(String id) {
    if (_disposed || !_routes.any((r) => r.id == id)) return;
    stop();
    _selected.value = id;
    _fitted = true; // a chip tap fits now; no later first fit.
    _pushRoute();
    _guard(_fit());
  }

  @override
  void replay() {
    final r = _route;
    if (_disposed || _replaying.value || r == null || _map == null) return;
    _replaying.value = true;
    _guard(_run(++_replayGen, r));
  }

  Future<void> _run(int gen, TripRoute r) async {
    bool live() => !_disposed && gen == _replayGen && _map != null;
    try {
      for (final s in replaySteps(r)) {
        if (!live()) return;
        await _map!.easeTo(
          mb.CameraOptions(
            center: mb.Point(coordinates: mb.Position(s.lon, s.lat)),
            zoom: s.zoom,
            pitch: _pitch,
            bearing: s.bearing,
          ),
          mb.MapAnimationOptions(duration: replayStepMs),
        );
        // easeTo returns when the animation starts, so wait for the step to end.
        await Future<void>.delayed(const Duration(milliseconds: replayStepMs));
      }
      if (!live()) return;
      // Back to the whole route, then wait for the tiles (idle), max 10 s.
      final idle = _idle = Completer<void>();
      await _fit();
      await Future<void>.delayed(const Duration(milliseconds: replayStepMs));
      await idle.future.timeout(const Duration(seconds: 10), onTimeout: () {});
    } finally {
      if (gen == _replayGen && !_disposed) _replaying.value = false;
    }
  }

  @override
  void stop() {
    if (_disposed) return;
    _replayGen++;
    _replaying.value = false;
    final map = _map;
    if (map == null) return;
    _guard(map.cancelCameraAnimation().then((_) => _fit()));
  }

  void _guard(Future<void>? f) => f?.catchError(
    (Object e) => _setError('Mapbox call failed: ${_redact('$e')}'),
  );

  void _setError(String msg) {
    if (!_disposed) _error.value = msg;
  }

  void _setNote(String msg) {
    if (!_disposed) _note.value = msg;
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
    _replayGen++;
    _slowTimer?.cancel();
    _noteTimer?.cancel();
    _map = null;
    _error.dispose();
    _note.dispose();
    _replaying.dispose();
    _readyN.dispose();
    _routeInfo.dispose();
    _selected.dispose();
  }
}
