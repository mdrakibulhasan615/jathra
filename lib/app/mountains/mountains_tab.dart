import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../data/data.dart';
import '../app_scope.dart';
import '../safe_error.dart';
import 'mountain_page.dart';
import 'mountains_tab_view.dart';
import 'peak_report_flow.dart';
import 'peak_report_sheet.dart' show PeakReportType;

/// Mountains tab: feeds [MountainsTabView] from [AppServices.peaks] (T-035).
/// Climbed ticks and challenges reload each time the tab is shown and after the mountain page closes.
class MountainsTab extends StatefulWidget {
  const MountainsTab({super.key});

  @override
  State<MountainsTab> createState() => _MountainsTabState();
}

class _MountainsTabState extends State<MountainsTab> {
  Map<String, List<String>> _countries = const {};
  Set<String> _climbed = const {};
  List<ChallengeItem>? _challenges;
  bool _challengesFailed = false;
  bool _shown = false;
  bool _opening = false;

  PeaksRepository get _repo => AppScope.of(context).peaks;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Shown = tickers on (Shell turns them off on the map tab) and selected in the Shell IndexedStack.
    final shown = TickerMode.valuesOf(context).enabled && Visibility.of(context);
    if (shown && !_shown) unawaited(_reload());
    _shown = shown;
  }

  Future<void> _reload() async {
    final repo = _repo;
    final names = AppScope.of(context).countryNames;
    try {
      final climbed = await repo.climbedPeakIds();
      final countries = _countries.isEmpty ? await repo.peakCountries() : _countries;
      if (mounted) {
        setState(() {
          _climbed = climbed;
          _countries = countries;
        });
      }
      final items = <ChallengeItem>[];
      for (final MapEntry(key: id, value: (title, blurb)) in challengeText.entries) {
        final p = await repo.challengeProgress(id);
        final peaks = await repo.peaksByIds(await repo.challengePeakIds(id));
        items.add(ChallengeItem(
          id: id,
          title: title,
          blurb: blurb,
          done: p.done,
          total: p.total,
          complete: p.complete,
          note: id == 'seven' ? 'Two lists exist (Bass, Messner); the one with more climbs counts' : null,
          entries: [
            for (final k in peaks)
              (
                peakId: k.id,
                name: k.name,
                sub: [
                  if (countries[k.id] case final cs? when cs.isNotEmpty) [for (final c in cs) names[c] ?? c].join(', '),
                  '${fmtInt(k.height)} m',
                ].join(' · '),
                climbed: climbed.contains(k.id),
              ),
          ],
        ));
      }
      if (mounted) {
        setState(() {
          _challenges = items;
          _challengesFailed = false;
        });
      }
    } catch (e) {
      debugPrint('Mountains tab: ${safeError(e)}');
      // Error only when nothing loaded yet; a failed refresh keeps the last good list.
      if (mounted && _challenges == null) setState(() => _challengesFailed = true);
    }
  }

  Future<void> _open(String id) async {
    // A fast double tap must not push two pages.
    if (_opening) return;
    _opening = true;
    try {
      final name = (await _repo.peaksByIds([id])).firstOrNull?.name;
      if (!mounted) return;
      await Navigator.of(context).push(MountainPage.route(id, name: name));
      if (mounted) unawaited(_reload());
    } catch (e) {
      debugPrint('Mountains tab: open peak: ${safeError(e)}');
    } finally {
      _opening = false;
    }
  }

  @override
  Widget build(BuildContext context) => MountainsTabView(
        loadScope: (scope) => _repo.rankedPeaks(scope),
        countriesOf: _countries,
        countryNames: AppScope.of(context).countryNames,
        climbed: _climbed,
        challenges: _challenges,
        onRetryChallenges: _challengesFailed
            ? () {
                setState(() => _challengesFailed = false);
                unawaited(_reload());
              }
            : null,
        onOpenPeak: (id) => unawaited(_open(id)),
        onRequestPeak: (q) => unawaited(openPeakReport(context, type: PeakReportType.missing, prefillName: q)),
      );
}
