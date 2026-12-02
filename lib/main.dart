import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app_scope.dart';
import 'app/bootstrap.dart';
import 'app/bootstrap_error_view.dart';
import 'app/map/map_session.dart';
import 'app/map/map_tab.dart';
import 'app/safe_error.dart';
import 'app/shell.dart';
import 'design/design.dart';
import 'm0/mapbox_probe.dart';
import 'm0/maplibre_probe.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(['Inter'], await rootBundle.loadString('fonts/OFL.txt'));
  });
  runApp(const MainApp());
}

class MainApp extends StatefulWidget {
  const MainApp({super.key, this.home});

  /// Test seam: a fixed home screen. Skips the bootstrap (no DB, no maps).
  final Widget? home;

  @override
  State<MainApp> createState() => _MainAppState();
}

class _MainAppState extends State<MainApp> {
  final _theme = ThemeController();
  late Future<AppServices> _boot;
  AppServices? _services;
  MapSession? _session;

  @override
  void initState() {
    super.initState();
    if (widget.home == null) _start();
    _theme.addListener(_saveTheme);
  }

  void _start() {
    _boot = bootstrap().then((s) async {
      _theme.setMode(await s.settings.themeMode); // before _services: no save of the loaded value.
      _services = s;
      _session = MapSession(
        flatFactory: MapLibreProbe.new,
        // Mapbox starts only when the user opens the globe (D17).
        globeFactory: MapboxProbe.new,
        knownIds: s.countryNames.keys.toSet(),
      );
      return s;
    });
  }

  void _saveTheme() => unawaited(
    _services?.settings
        .setThemeMode(_theme.mode)
        .catchError((Object e) => debugPrint('Theme not saved: ${safeError(e)}')),
  );

  @override
  void dispose() {
    _theme.dispose();
    _session?.dispose();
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
      return AppScope(
        services: s,
        child: Shell(
          mapTab: MapTab(session: _session!),
          statsTab: const PlaceholderTab(title: 'Stats', text: 'Stats come in a later version.'),
          settingsTab: const _SettingsTab(),
        ),
      );
    },
  );

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _theme,
      builder: (context, _) => MaterialApp(
        theme: buildTheme(Brightness.light),
        darkTheme: buildTheme(Brightness.dark),
        themeMode: _theme.mode,
        // ShatterTransition animates the switch; the default theme lerp would fight it.
        themeAnimationDuration: Duration.zero,
        builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
          value: Theme.of(context).brightness == Brightness.dark
              ? SystemUiOverlayStyle.light
              : SystemUiOverlayStyle.dark,
          child: ShatterTransition(
            mode: _theme.mode,
            onModeChanged: _theme.setMode,
            child: child!,
          ),
        ),
        home: widget.home ?? _home(),
      ),
    );
  }
}

/// Settings placeholder until T-020. Non-release builds add a button to the M0 debug screens.
class _SettingsTab extends StatelessWidget {
  const _SettingsTab();

  @override
  Widget build(BuildContext context) {
    return PlaceholderTab(
      title: 'Settings',
      text: 'Settings come in a later version.',
      action: kReleaseMode
          ? null
          : AppButton(
              label: 'Debug screens (M0)',
              icon: Icons.bug_report_outlined,
              variant: AppButtonVariant.secondary,
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const DesignDemoScreen()),
              ),
            ),
    );
  }
}
