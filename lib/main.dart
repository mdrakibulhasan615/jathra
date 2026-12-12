import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app_scope.dart';
import 'app/bootstrap.dart';
import 'app/bootstrap_error_view.dart';
import 'app/friends/friends_tab.dart';
import 'app/map/green_tiles.dart';
import 'app/map/map_session.dart';
import 'app/map/map_tab.dart';
import 'app/mountains/mountains_tab.dart';
import 'app/quick_pick/quick_pick_screen.dart';
import 'app/safe_error.dart';
import 'app/settings/settings_tab.dart';
import 'app/shell.dart';
import 'app/stats/stats_tab.dart';
import 'design/design.dart';
import 'app/map/mapbox_probe.dart';
import 'app/map/maplibre_probe.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(_fontLicences);
  await loadGlass(); // on failure: frosted glass, error logged with safeError
  runApp(const MainApp());
}

/// Bundled font licences for the licence page (Outfit OFL 1.1, Phosphor MIT).
Stream<LicenseEntry> _fontLicences() async* {
  yield LicenseEntryWithLineBreaks(['Outfit'], await rootBundle.loadString('fonts/Outfit-OFL.txt'));
  yield LicenseEntryWithLineBreaks(['Phosphor Icons'], await rootBundle.loadString('fonts/Phosphor-LICENSE.txt'));
}

class MainApp extends StatefulWidget {
  const MainApp({super.key, this.home, this.boot = bootstrap});

  /// Test seam: a fixed home screen. Skips the bootstrap (no DB, no maps).
  final Widget? home;

  /// Test seam: the service loader.
  final Future<AppServices> Function() boot;

  @override
  State<MainApp> createState() => _MainAppState();
}

class _MainAppState extends State<MainApp> {
  late Future<AppServices> _boot;
  AppServices? _services;
  MapSession? _session;

  /// Absolute path of the green tiles in app storage, after the first copy (T-024).
  String? _greenPath;
  bool _quickPickDone = false;

  @override
  void initState() {
    super.initState();
    if (widget.home == null) _start();
  }

  void _start() {
    _boot = widget.boot().then((s) async {
      _quickPickDone = await s.settings.quickPickDone;
      _services = s;
      var look = await s.settings.mapLook;
      if (look == MapLook.green) {
        try {
          await _prepareGreen();
        } catch (e) {
          debugPrint('Green map tiles: ${safeError(e)}');
          look = MapLook.flat; // the saved choice stays; the next green open tries again
        }
      }
      _session = MapSession(
        flatFactory: MapLibreProbe.new,
        // Mapbox starts only when the user opens the globe (D17).
        globeFactory: MapboxProbe.new,
        // MapTab and the start above copy the tiles before the first green open.
        greenFactory: () => MapLibreProbe(green: _greenPath!),
        knownIds: s.countryNames.keys.toSet(),
        initialLook: look,
      );
      if (mounted) setState(() {}); // MaterialApp.builder now puts AppScope above the Navigator.
      return s;
    });
  }

  Future<void> _prepareGreen() async => _greenPath = (await prepareGreenTiles()).path;

  @override
  void dispose() {
    _session?.dispose();
    _services?.account?.dispose();
    unawaited(_services?.db.close());
    super.dispose();
  }

  Widget _home() => FutureBuilder<AppServices>(
    future: _boot,
    builder: (context, snap) {
      if (snap.hasError) {
        debugPrint('Bootstrap failed: ${safeError(snap.error)}');
        return BootstrapErrorView(onRetry: () => setState(_start));
      }
      final s = snap.data;
      if (s == null) return const SizedBox.expand();
      return FirstRunGate(
        quickPickDone: _quickPickDone,
        shell: (_) => Shell(
          mapTab: MapTab(session: _session!, prepareGreen: _prepareGreen),
          mountainsTab: const MountainsTab(),
          statsTab: const StatsTab(),
          friendsTab: const FriendsTab(),
          settingsTab: const SettingsTab(),
        ),
      );
    },
  );

  @override
  Widget build(BuildContext context) => MaterialApp(
    theme: buildTheme(),
    // No overscroll stretch: its offscreen layer gives the glass an empty (black) backdrop.
    scrollBehavior: const MaterialScrollBehavior().copyWith(
      overscroll: false,
      physics: const ClampingScrollPhysics(),
    ),
    builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      // Above the Navigator: every pushed route, sheet, and dialog sees the services.
      child: _services == null ? child! : AppScope(services: _services!, child: child!),
    ),
    home: widget.home ?? _home(),
  );
}
