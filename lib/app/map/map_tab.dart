import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../app_scope.dart';
import '../backup/backup_banner.dart';
import '../safe_error.dart';
import '../search/country_search.dart';
import '../search/country_search_page.dart';
import 'country_edit.dart';
import 'country_sheet.dart';
import 'map_session.dart';
import 'map_tab_view.dart';

/// Map tab: wires the session, the marks stream and the country sheet.
class MapTab extends StatefulWidget {
  const MapTab({super.key, required this.session});

  final MapSession session;

  @override
  State<MapTab> createState() => _MapTabState();
}

class _MapTabState extends State<MapTab> {
  StreamSubscription<Object?>? _marks, _taps;
  bool _sheetOpen = false, _searchOpen = false;

  /// Live entry count while the back-up banner shows; null = hidden.
  int? _backupEntries;

  /// Drops stale prompt checks: only the newest marks event may set the banner.
  int _backupSeq = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_marks != null) return;
    // The DB is the one shared state: each change repaints every probe (D17).
    _marks = AppScope.of(context).repo.watchStatuses().listen(
      (m) {
        widget.session.setMarks(m);
        unawaited(_checkBackup());
      },
      onError: (Object e) => debugPrint('Marks stream: ${safeError(e)}'),
    );
    _taps = widget.session.onTap.listen(_open);
  }

  @override
  void dispose() {
    _marks?.cancel();
    _taps?.cancel();
    super.dispose();
  }

  Future<void> _open(String iso3) async {
    if (_sheetOpen) return;
    _sheetOpen = true;
    try {
      final s = AppScope.of(context);
      final place = await s.repo.get(iso3);
      if (!mounted) return;
      final edit = CountryEdit(s.repo, iso3, place?.status, onError: _onError);
      var open = true;
      // Close after a clear: the map shows the cleared country, and the sheet's
      // old year and visits cannot be saved again. The sheet is the top route here.
      void clearAndClose() => edit.clear().then((ok) {
        if (ok && open && mounted) Navigator.of(context).pop();
      });
      await showCountrySheet(
        context,
        iso3: iso3,
        name: s.countryNames[iso3] ?? iso3,
        status: edit.status,
        year: place?.year,
        visits: place?.visitCount ?? 0,
        notes: place?.notes ?? '',
        onStatus: edit.setStatus,
        onClear: clearAndClose,
        onDetails: edit.details,
      );
      open = false;
    } catch (e) {
      _onError(e);
    } finally {
      _sheetOpen = false;
    }
  }

  Future<void> _search() async {
    // A fast double tap must not push two search pages.
    if (_sheetOpen || _searchOpen) return;
    _searchOpen = true;
    try {
      final s = AppScope.of(context);
      final iso3 = await pushCountrySearch(
        context,
        search: (q) => searchCountries(s.countryNames, q),
      );
      if (iso3 == null || !mounted) return;
      // No centre (asset not loaded): open the sheet with no camera move.
      if (s.centers[iso3] case final c?) widget.session.focus(c.lon, c.lat, c.zoom);
      await _open(iso3);
    } finally {
      _searchOpen = false;
    }
  }

  Future<void> _checkBackup() async {
    final seq = ++_backupSeq;
    final guest = AppScope.of(context).guest;
    int? entries;
    try {
      // shortcut: signedIn is false until T-011 sign-in; pass the real state then.
      if (await guest.shouldPromptBackup(signedIn: false)) entries = await guest.entryCount;
    } catch (e) {
      debugPrint('Back-up prompt check: ${safeError(e)}');
    }
    if (mounted && seq == _backupSeq) setState(() => _backupEntries = entries);
  }

  Future<void> _dismissBackup() async {
    ++_backupSeq; // a check in flight must not show the banner again
    setState(() => _backupEntries = null);
    try {
      await AppScope.of(context).guest.dismissBackupPrompt();
    } catch (e) {
      debugPrint('Back-up prompt not dismissed: ${safeError(e)}');
    }
  }

  void _onError(Object e) {
    debugPrint('Save failed: ${safeError(e)}');
    if (!mounted) return;
    // Fixed text only: an error message can hold the user's data.
    final msg = e is ArgumentError
        ? 'Not saved. A value is out of range.'
        : 'Not saved. Try again.';
    ScaffoldMessenger.maybeOf(context)
        ?.showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    final session = widget.session;
    return MapTabView(
      // IndexedStack keeps the flat map alive under the globe. The globe is built
      // only after the first toggle. probe.build() returns the same widget each time.
      mapSlot: ListenableBuilder(
        listenable: session,
        builder: (context, _) => IndexedStack(
          index: session.globe.value ? 1 : 0,
          children: [
            session.flat.build(context),
            if (session.globeProbe case final g?) g.build(context),
          ],
        ),
      ),
      globe: session.globe,
      // TODO(builder): T-024 opens the map style sheet here.
      onMapChoice: session.toggleGlobe,
      onZoomIn: () => session.zoomBy(1),
      onZoomOut: () => session.zoomBy(-1),
      onSearch: () => unawaited(_search()),
      error: session.error,
      banner: _backupEntries == null
          ? null
          : BackupBanner(entries: _backupEntries!, onNotNow: () => unawaited(_dismissBackup())),
    );
  }
}
