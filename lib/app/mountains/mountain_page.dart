import 'dart:async';
import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/data.dart';
import '../../design/design.dart';
import '../../photos/photo_adder.dart';
import '../../photos/photo_gallery.dart';
import '../app_scope.dart';
import '../bootstrap.dart' show AppServices;
import '../safe_error.dart';
import 'climb_format.dart';
import 'climb_sheet.dart';
import 'mountain_page_view.dart';
import 'mountains_tab_view.dart' show challengeText;
import 'peak3d.dart';
import 'peak_report_flow.dart';
import 'peak_report_sheet.dart' show PeakReportType;

/// Mountain page (T-036): feeds [MountainPageView] from [AppServices.peaks] and the places repo.
class MountainPage extends StatefulWidget {
  const MountainPage({super.key, required this.peakId, this.name});

  final String peakId;
  final String? name;

  static Route<void> route(String peakId, {String? name}) =>
      MaterialPageRoute<void>(builder: (_) => MountainPage(peakId: peakId, name: name));

  @override
  State<MountainPage> createState() => _MountainPageState();
}

class _MountainPageState extends State<MountainPage> {
  MountainPageData? _data;
  bool _failed = false;
  bool _started = false;
  String? _photoError;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      unawaited(_load());
    }
  }

  Future<void> _load() async {
    final s = AppScope.of(context);
    final peaks = s.peaks, id = widget.peakId;
    try {
      final peak = (await peaks.peaksByIds([id])).firstOrNull;
      if (peak == null) throw ArgumentError('unknown peak id');
      final countryIds = (await peaks.peakCountries())[id] ?? const <String>[];
      int? rankIn(List<RankedPeak> list) => list.where((r) => r.peak.id == id).firstOrNull?.rank;
      final countries = <PeakCountryRank>[
        for (final c in countryIds)
          (id: c, name: s.countryNames[c] ?? c, rank: rankIn(await peaks.rankedPeaks(PeakScope.country(c)))),
      ];
      final world = await peaks.rankedPeaks(const PeakScope.world());
      final challenges = [
        for (final c in challengeText.keys)
          if ((await peaks.challengePeakIds(c)).contains(id)) c,
      ];
      final statuses = <String, PlaceStatus>{
        for (final c in countryIds) c: ?(await s.repo.get(c))?.status,
      };
      // Photo counts per climb (online only; no store or a failed list = no counts, delete re-lists).
      final photoCounts = <String, int>{};
      final store = s.account?.userId != null ? s.photos : null;
      if (store != null) {
        try {
          for (final p in await store.list(id)) {
            if (p.climbId != null) photoCounts[p.climbId!] = (photoCounts[p.climbId!] ?? 0) + 1;
          }
        } catch (e) {
          debugPrint('Mountain page: photo counts: ${safeError(e)}');
        }
      }
      final data = MountainPageData(
        peak: peak,
        countries: countries,
        jathraRank: rankIn(world),
        jathraTotal: world.length,
        challenges: challenges,
        climbs: await peaks.climbsFor(id),
        wishlisted: await peaks.isWishlisted(id),
        photoCounts: photoCounts,
        offer: [for (final c in countryOfferTargets(countryIds, statuses)) (c, s.countryNames[c] ?? c)],
      );
      if (mounted) {
        setState(() {
          _data = data;
          _failed = false;
        });
      }
    } catch (e) {
      debugPrint('Mountain page: ${safeError(e)}');
      // Error state only when nothing loaded yet; a failed refresh keeps the last good data.
      if (mounted && _data == null) setState(() => _failed = true);
    }
  }

  Future<void> _toggleWishlist() async {
    final peaks = AppScope.of(context).peaks;
    try {
      _data?.wishlisted == true ? await peaks.removeFromWishlist(widget.peakId) : await peaks.addToWishlist(widget.peakId);
    } catch (e) {
      debugPrint('Mountain page: wishlist: ${safeError(e)}');
    }
    await _load();
  }

  // Throws on error: the sheet shows it inline and stays open.
  Future<void> _save(ClimbInput v, Climb? editing) async {
    final peaks = AppScope.of(context).peaks;
    if (editing == null) {
      await peaks.addClimb(widget.peakId,
          year: v.year, month: v.month, day: v.day, route: v.route, partners: v.partners, notes: v.notes);
    } else {
      await peaks.updateClimb(editing.id,
          year: v.year, month: v.month, day: v.day, route: v.route, partners: v.partners, notes: v.notes);
    }
    await _load();
  }

  Future<void> _delete(Climb c) async {
    final s = AppScope.of(context);
    if (_photoError != null) setState(() => _photoError = null);
    try {
      final store = s.account?.userId != null ? s.photos : null;
      if (store != null) {
        // Photos first (store removes objects, then the row); any error keeps the climb.
        try {
          for (final p in await store.list(widget.peakId)) {
            if (p.climbId == c.id) await store.delete(p);
          }
        } catch (e) {
          debugPrint('Mountain page: delete photos: ${safeError(e)}');
          if (mounted) setState(() => _photoError = 'Could not delete photos. Try again.');
          await _load();
          return;
        }
      }
      await s.peaks.deleteClimb(c.id);
    } catch (e) {
      debugPrint('Mountain page: delete climb: ${safeError(e)}');
    }
    await _load();
  }

  Future<void> _markBeen(String countryId) async {
    await AppScope.of(context).repo.setStatus(countryId, PlaceStatus.been);
    await _load();
  }

  static Future<Uint8List?> _pickPhoto() async {
    final f = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 2048, maxHeight: 2048, imageQuality: 90);
    return f?.readAsBytes();
  }

  /// Photos row; null in a guest-only build. New photos link to the latest climb (list is newest first).
  Widget? _photos(AppServices s) {
    final store = s.photos;
    if (store == null) return null;
    final add = makePhotoAdder(store: store, pick: _pickPhoto, climbId: _data?.climbs.firstOrNull?.id);
    return PhotoGallery(
      placeId: widget.peakId,
      store: s.account?.userId != null ? store : null,
      onAdd: (id) async {
        final added = await add(id);
        if (added) unawaited(_load()); // refresh counts for the delete warning
        return added;
      },
    );
  }

  @override
  Widget build(BuildContext context) => Stack(children: [
        Positioned.fill(child: _view(context)),
        if (_photoError != null)
          Positioned(
            left: Gap.x4,
            right: Gap.x4,
            top: MediaQuery.paddingOf(context).top + Gap.x2,
            child: GlassBanner(title: _photoError!, closeLabel: 'Close message', onClose: () => setState(() => _photoError = null)),
          ),
      ]);

  Widget _view(BuildContext context) => MountainPageView(
        hero: peak3dIds.containsKey(widget.peakId)
            ? Peak3dView(peakId: widget.peakId, name: _data?.peak.name ?? widget.name ?? 'this mountain')
            : null,
        photos: _photos(AppScope.of(context)),
        data: _data,
        name: widget.name,
        onRetry: _failed
            ? () {
                setState(() => _failed = false);
                unawaited(_load());
              }
            : null,
        onToggleWishlist: () => unawaited(_toggleWishlist()),
        onSaveClimb: _save,
        onDeleteClimb: _delete,
        onMarkBeen: _markBeen,
        onReportError: () => unawaited(openPeakReport(context, type: PeakReportType.error, peak: _data?.peak)),
      );
}
