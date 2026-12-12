import 'dart:async';
import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../photos/photo_adder.dart';
import '../../photos/photo_gallery.dart';
import '../account/sign_in_flow.dart';
import '../account/sync_controller.dart';
import '../app_scope.dart';
import '../bootstrap.dart';
import '../backup/backup_banner.dart';
import '../mountains/mountain_page.dart';
import '../safe_error.dart';
import '../search/country_search.dart';
import '../search/country_search_page.dart';
import 'country_edit.dart';
import 'country_sheet.dart';
import 'map_session.dart';
import 'map_style_sheet.dart';
import 'map_tab_view.dart';
import 'peak_filter.dart';
import 'peak_layer.dart';
import 'peak_preview_card.dart';

/// Map tab: wires the session, the marks stream and the country sheet.
class MapTab extends StatefulWidget {
  const MapTab({super.key, required this.session, this.prepareGreen});

  final MapSession session;

  /// Copies the green tiles to app storage before the first green open (T-024). Null: no copy step.
  final Future<void> Function()? prepareGreen;

  @override
  State<MapTab> createState() => _MapTabState();
}

class _MapTabState extends State<MapTab> {
  StreamSubscription<Object?>? _marks, _taps, _peakTaps;
  bool _sheetOpen = false, _searchOpen = false;

  /// A map tap that closed the sheet also reaches the map (later, from native code): drop that tap (T-030).
  DateTime? _quietUntil;

  /// Live entry count while the back-up banner shows; null = hidden.
  int? _backupEntries;

  /// Drops stale prompt checks: only the newest marks event may set the banner.
  int _backupSeq = 0;

  /// Sign-in state: a change hides or shows the back-up banner. Null: guest-only build.
  SyncController? _account;

  /// Peaks by id for the preview card, and the pin that was tapped (card shows).
  Map<String, MapPeak> _peakById = const {};
  MapPeak? _selected;
  bool _wasVisible = false, _openingPeak = false;

  /// Green tiles copy state for the map style sheet.
  final _prep = ValueNotifier(GreenPrep.idle);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Climbs and wishlist change on other tabs: reload the pins each time the map tab shows again.
    final visible = MapChrome.visibleOf(context);
    if (visible && !_wasVisible) unawaited(_loadPeaks());
    _wasVisible = visible;
    if (_marks != null) return;
    _account = AppScope.of(context).account?..addListener(_onAccount);
    // The DB is the one shared state: each change repaints every probe (D17).
    _marks = AppScope.of(context).repo.watchStatuses().listen(
      (m) {
        widget.session.setMarks(m);
        unawaited(_checkBackup());
      },
      onError: (Object e) => debugPrint('Marks stream: ${safeError(e)}'),
    );
    final settings = AppScope.of(context).settings;
    unawaited(
      settings.peakFilter.then(widget.session.setPeakFilter).catchError((Object e) {
        debugPrint('Peak filter not loaded: ${safeError(e)}');
      }),
    );
    _peakTaps = widget.session.onPeakTap.listen(_onPeakTap);
    _taps = widget.session.onTap.listen((iso3) {
      if (_selected != null) setState(() => _selected = null);
      final quiet = _quietUntil;
      _quietUntil = null;
      if (quiet != null && DateTime.now().isBefore(quiet)) return;
      _open(iso3);
    });
  }

  @override
  void dispose() {
    _account?.removeListener(_onAccount);
    _marks?.cancel();
    _taps?.cancel();
    _peakTaps?.cancel();
    _prep.dispose();
    super.dispose();
  }

  Future<void> _loadPeaks() async {
    try {
      final peaks = await loadMapPeaks(AppScope.of(context).peaks);
      if (!mounted) return;
      _peakById = {for (final p in peaks) p.id: p};
      widget.session.setPeaks(peaks);
      // The tapped peak may have changed (climbed): show its new state.
      final sel = _selected;
      if (sel != null) setState(() => _selected = _peakById[sel.id]);
    } catch (e) {
      debugPrint('Peaks not loaded: ${safeError(e)}');
    }
  }

  void _onPeakTap(Object? id) {
    final p = _peakById[id];
    if (p != null) setState(() => _selected = p);
  }

  void _setPeakFilter(PeakFilter f) {
    widget.session.setPeakFilter(f);
    if (_selected != null) setState(() => _selected = null);
    unawaited(
      AppScope.of(context).settings.setPeakFilter(f).catchError((Object e) {
        debugPrint('Peak filter not saved: ${safeError(e)}');
      }),
    );
  }

  Future<void> _openPeak(MapPeak p) async {
    // A fast double tap must not push two pages.
    if (_openingPeak) return;
    _openingPeak = true;
    try {
      await Navigator.of(context).push(MountainPage.route(p.id, name: p.name));
      if (mounted) unawaited(_loadPeaks());
    } finally {
      _openingPeak = false;
    }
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
        // shortcut: drops the first map tap within 800 ms even if the closing tap hit the ocean
        // (no event); pass the tap point through the probes if that ever bites.
        onMapTap: _quietMapTap,
        photos: _photos(s, iso3),
      );
      open = false;
    } catch (e) {
      _onError(e);
    } finally {
      _sheetOpen = false;
    }
  }

  /// Photos section; store null while signed out (guest line). Null: guest-only build, no section.
  Widget? _photos(AppServices s, String iso3) {
    final store = s.photos;
    if (store == null) return null;
    final signedIn = s.account?.userId != null;
    return PhotoGallery(
      placeId: 'place:$iso3',
      store: signedIn ? store : null,
      onAdd: makePhotoAdder(store: store, pick: _pickPhoto),
    );
  }

  static Future<Uint8List?> _pickPhoto() async {
    final f = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 2048, maxHeight: 2048, imageQuality: 90);
    return f?.readAsBytes();
  }

  void _quietMapTap() => _quietUntil = DateTime.now().add(const Duration(milliseconds: 800));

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

  void _chooseMap() => unawaited(
    showMapStyleSheet(context, look: widget.session.look, prep: _prep, onSelect: _selectLook, onMapTap: _quietMapTap),
  );

  /// Saves and switches. Returns true when the sheet closes. The first green open copies the tiles;
  /// the sheet stays open while it runs, and a closed sheet does not stop the copy.
  Future<bool> _selectLook(MapLook l) async {
    final session = widget.session;
    if (_prep.value == GreenPrep.preparing) return false;
    if (l != MapLook.green) _prep.value = GreenPrep.idle; // a failed copy note goes away on another look
    if (l == session.look.value) return true;
    final prepare = widget.prepareGreen;
    if (l == MapLook.green && session.greenProbe == null && prepare != null) {
      _prep.value = GreenPrep.preparing;
      try {
        await prepare();
      } catch (e) {
        debugPrint('Green map tiles: ${safeError(e)}');
        if (mounted) _prep.value = GreenPrep.failed;
        return false;
      }
      if (!mounted) return false;
      _prep.value = GreenPrep.idle;
    }
    session.setLook(l);
    final settings = AppScope.of(context).settings;
    unawaited(
      settings.setMapLook(l).catchError((Object e) => debugPrint('Map look not saved: ${safeError(e)}')),
    );
    return true;
  }

  void _onAccount() => unawaited(_checkBackup());

  Future<void> _checkBackup() async {
    final seq = ++_backupSeq;
    final guest = AppScope.of(context).guest;
    int? entries;
    try {
      if (await guest.shouldPromptBackup(signedIn: _account?.userId != null)) entries = await guest.entryCount;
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
    return ListenableBuilder(
      // The look decides if the pins and their button exist (none on the globe).
      listenable: session,
      builder: (context, _) => _view(context, session),
    );
  }

  Widget _view(BuildContext context, MapSession session) {
    final pins = session.look.value != MapLook.globe;
    final sel = _selected;
    return MapTabView(
      // IndexedStack in MapLook order keeps flat and green alive under the shown one; the globe is freed on leave (T-014). The globe and
      // the green map are built only after their first open. probe.build() returns the same widget each time.
      mapSlot: ListenableBuilder(
        listenable: session,
        builder: (context, _) => IndexedStack(
          index: session.look.value.index,
          children: [
            session.flat.build(context),
            session.globeProbe?.build(context) ?? const SizedBox.shrink(),
            session.greenProbe?.build(context) ?? const SizedBox.shrink(),
          ],
        ),
      ),
      look: session.look,
      shown: session.shown,
      onToggle: session.toggleStatus,
      onMapChoice: _chooseMap,
      peakFilter: pins ? session.peakFilter : null,
      onPeakFilter: _setPeakFilter,
      peakCard: pins && sel != null
          ? PeakPreviewCard(
              key: ValueKey(sel.id),
              name: sel.name,
              height: sel.height,
              rankLine: '#${sel.rank} in Jathra',
              climbed: sel.climbed,
              onOpen: () => unawaited(_openPeak(sel)),
              onClose: () => setState(() => _selected = null),
            )
          : null,
      onZoomIn: () => session.zoomBy(1),
      onZoomOut: () => session.zoomBy(-1),
      onSearch: () => unawaited(_search()),
      error: session.error,
      banner: _backupEntries == null
          ? null
          : BackupBanner(
              entries: _backupEntries!,
              onNotNow: () => unawaited(_dismissBackup()),
              onBackUp: _account == null ? null : () => unawaited(openSignIn(context, _account!)),
            ),
    );
  }
}
