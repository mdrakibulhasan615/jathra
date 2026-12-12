import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/db/app_db.dart' show Peak;
import '../../data/peaks_repository.dart';
import '../../design/design.dart';

/// Title and one-line text of each M2 challenge (D-007), in display order. Keys = challenge ids in the peaks asset.
const challengeText = <String, (String, String)>{
  'seven': ('Seven Summits', 'Highest peak on each continent'),
  '8000': ('The 8,000ers', 'All 14 peaks above 8,000\u00a0m'),
  'hp': ('Country high points', 'Highest point of each country'),
  'my10': ("Malaysia's 10 highest", 'Ten highest peaks in Malaysia'),
};

/// One peak in a challenge list. [sub]: for example "Nepal, China · 8,849 m".
typedef ChallengeEntry = ({String peakId, String name, String sub, bool climbed});

/// One challenge card + its ticked list (D-007: count + ring + list with ticks).
class ChallengeItem {
  const ChallengeItem({
    required this.id,
    required this.title,
    required this.blurb,
    required this.done,
    required this.total,
    required this.complete,
    required this.entries,
    this.note,
  });
  final String id, title, blurb;
  final int done, total;
  final bool complete;

  /// Every peak of the list, in list order, climbed ones ticked.
  final List<ChallengeEntry> entries;

  /// Extra rule line in the list sheet, for example the Seven Summits versions.
  final String? note;
}

/// Continents of the peaks asset (rank scope `continent:<name>`).
// shortcut: fixed list, same names as tool/geo/peaks.mjs; read them from peak_ranks if the asset adds one.
const peakContinents = ['Africa', 'Antarctica', 'Asia', 'Europe', 'North America', 'Oceania', 'South America'];

/// Mountains tab, view only (T-035, MTN-01/03/04). Peaks | Challenges segments.
/// Peaks: one scope list from [loadScope] (unfiltered: N = its length); search, height and range filter in memory.
/// Rows: rank, name, countries · range, height, climbed tick. Text says "in Jathra", never "world" (D-003).
class MountainsTabView extends StatefulWidget {
  const MountainsTabView({
    super.key,
    required this.loadScope,
    required this.countriesOf,
    required this.countryNames,
    required this.climbed,
    required this.onOpenPeak,
    this.challenges,
    this.onRetryChallenges,
    this.onRequestPeak,
  });

  /// All ranked peaks of a scope, rank order, no filters (`PeaksRepository.rankedPeaks(scope)`).
  final Future<List<RankedPeak>> Function(PeakScope scope) loadScope;

  /// Peak id -> ISO3 codes of its countries.
  final Map<String, List<String>> countriesOf;

  /// ISO3 -> country name (AppServices.countryNames).
  final Map<String, String> countryNames;

  /// Ids of peaks with at least one climb.
  final Set<String> climbed;

  /// Row tap: opens the mountain page (T-036).
  final ValueChanged<String> onOpenPeak;

  /// Null: still loading.
  final List<ChallengeItem>? challenges;

  /// Non-null while [challenges] is null: the load failed; shows "Challenges did not load." + Try again.
  final VoidCallback? onRetryChallenges;

  /// Empty search: "Request this peak" with the search text. Null: row shows, disabled (T-038 wires it).
  final ValueChanged<String>? onRequestPeak;

  @override
  State<MountainsTabView> createState() => _MountainsTabViewState();
}

/// Typed height filter check. Limits [lo]..[hi] = lowest and highest peak of the scope list.
/// Empty text = no bound. Out of range or min > max = error text, bound not valid.
({int? min, int? max, String? minError, String? maxError}) heightInput(String minText, String maxText, int lo, int hi) {
  final min = int.tryParse(minText), max = int.tryParse(maxText);
  String? err(int? v) => v == null
      ? null
      : v < lo
          ? 'Lowest here is ${fmtInt(lo)}'
          : v > hi
              ? 'Highest here is ${fmtInt(hi)}'
              : null;
  final minError = err(min);
  final maxError = err(max) ?? (min != null && max != null && min > max ? 'Must be at least min' : null);
  return (min: min, max: max, minError: minError, maxError: maxError);
}

/// Lower case without accents, for name search ("Côte" matches "cote").
String foldName(String s) {
  const from = 'àáâãäåāăąçćčďđèéêëēėęěğìíîïīįıłñńňòóôõöøōőřśšşșťțùúûüūůűųýÿžźż', to = 'aaaaaaaaacccddeeeeeeeegiiiiiiilnnnoooooooorssssttuuuuuuuuyyzzz';
  final b = StringBuffer();
  for (final ch in s.toLowerCase().split('')) {
    final i = from.indexOf(ch);
    b.write(i < 0 ? ch : to[i]);
  }
  return b.toString();
}

/// Name search: the whole name starts with [q] (already folded; case and accents ignored).
bool nameMatches(String name, String q) => foldName(name).startsWith(q);

/// Country chip: "Country", one name, "Albania +2" (2-3 picked), "5 countries" (4+). [names] sorted.
String countryChipLabel(List<String> names) => switch (names.length) {
      0 => 'Country',
      1 => names[0],
      2 || 3 => '${names[0]} +${names.length - 1}',
      final n => '$n countries',
    };

/// Ranks for several countries at once (D-003, same as peak_ranks): border peaks once; order height desc,
/// prominence desc (nulls last), name; equal whole-metre heights share a rank, the next rank skips (1, 2, 2, 4).
List<RankedPeak> mergeRanks(List<List<RankedPeak>> lists) {
  final peaks = {for (final l in lists) for (final r in l) r.peak.id: r.peak}.values.toList()
    ..sort((a, b) {
      if (b.height != a.height) return b.height.compareTo(a.height);
      final c = switch ((a.prominence, b.prominence)) {
        (null, null) => 0,
        (null, _) => 1,
        (_, null) => -1,
        (final x?, final y?) => y.compareTo(x),
      };
      return c != 0 ? c : a.name.compareTo(b.name);
    });
  final out = <RankedPeak>[];
  for (var i = 0; i < peaks.length; i++) {
    out.add(RankedPeak(peaks[i], i > 0 && peaks[i].height == peaks[i - 1].height ? out[i - 1].rank : i + 1));
  }
  return out;
}

/// "How ranks work" sheet (tab and mountain page).
void showRankInfo(BuildContext context) => showGlassSheet<void>(
      context,
      title: 'How ranks work',
      builder: (_) => SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final t in const [
              'Ranks count only the peaks in Jathra: a checked list of notable peaks, not every summit on Earth.',
              'Peaks with the same height in whole metres share a rank. Two peaks at 2,000 m are both #5; the next peak is #7.',
              'A peak on a border has a rank in each of its countries.',
              'We add peaks over time, so a rank can change.',
            ]) ...[
              Text(t, style: TextStyles.body.copyWith(color: Palette.ink2)),
              const SizedBox(height: Gap.x3),
            ],
          ],
        ),
      ),
    );

String fmtInt(int n) => n.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');

class _MountainsTabViewState extends State<MountainsTabView> {
  int _segment = 0;
  String? _continent; // null and no countries = World
  List<(String, String)> _picked = const []; // picked countries (ISO3, name), sorted by name
  late Future<List<RankedPeak>> _load = _loadScope();
  final _search = TextEditingController();
  final _minCtl = TextEditingController(), _maxCtl = TextEditingController();
  int? _minHeight, _maxHeight; // applied height filter: last valid typed values
  String? _range;

  @override
  void dispose() {
    _search.dispose();
    _minCtl.dispose();
    _maxCtl.dispose();
    super.dispose();
  }

  /// One country: its stored ranks. Several: merged and ranked here ([mergeRanks]).
  Future<List<RankedPeak>> _loadScope() => switch (_picked) {
        [] => widget.loadScope(_continent == null ? const PeakScope.world() : PeakScope.continent(_continent!)),
        [(final c, _)] => widget.loadScope(PeakScope.country(c)),
        final cs => Future.wait([for (final (c, _) in cs) widget.loadScope(PeakScope.country(c))]).then(mergeRanks),
      };

  void _setScope({String? continent, List<(String, String)> countries = const []}) => setState(() {
        _continent = continent;
        _picked = countries;
        _range = null; // a range rarely spans scopes
        // Height limits come from the scope list: a new scope has new limits.
        _minHeight = _maxHeight = null;
        _minCtl.clear();
        _maxCtl.clear();
        _load = _loadScope();
      });

  String _region(Peak p) {
    final names = [for (final c in widget.countriesOf[p.id] ?? const <String>[]) widget.countryNames[c] ?? c];
    return [if (names.isNotEmpty) names.join(', '), ?p.range].join(' · ');
  }

  List<(String, String)> get _countries {
    final codes = {for (final l in widget.countriesOf.values) ...l};
    return [for (final c in codes) (c, widget.countryNames[c] ?? c)]..sort((a, b) => a.$2.compareTo(b.$2));
  }

  @override
  Widget build(BuildContext context) {
    final n = widget.challenges?.length ?? challengeText.length;
    return AppScaffold(
      title: 'Mountains',
      background: const Color(0x00000000), // the shell shows the dimmed map behind
      scroll: false,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Segments(
            labels: ['Peaks', 'Challenges · $n'],
            index: _segment,
            onChanged: (i) => setState(() => _segment = i),
          ),
          const SizedBox(height: Gap.x3),
          Expanded(
            child: IndexedStack(
              index: _segment,
              sizing: StackFit.expand,
              children: [_peaks(context), _challenges(context)],
            ),
          ),
        ],
      ),
    );
  }

  // ---------------- Peaks ----------------

  Widget _peaks(BuildContext context) => FutureBuilder<List<RankedPeak>>(
        future: _load,
        builder: (context, snap) {
          final all = snap.data;
          final q = foldName(_search.text.trim());
          final shown = all == null
              ? const <RankedPeak>[]
              : [
                  for (final r in all)
                    if ((_minHeight == null || r.peak.height >= _minHeight!) &&
                        (_maxHeight == null || r.peak.height <= _maxHeight!) &&
                        (_range == null || r.peak.range == _range) &&
                        nameMatches(r.peak.name, q))
                      r,
                ];
          final climbedHere = all == null ? 0 : all.where((r) => widget.climbed.contains(r.peak.id)).length;
          final total = all?.length;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _SearchField(
                controller: _search,
                hint: total == null ? 'Search peaks' : 'Search ${fmtInt(total)} peaks',
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: Gap.x2),
              _chips(context, all),
              const SizedBox(height: Gap.x1),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      total == null
                          ? ' '
                          : [
                              switch ((_continent, _picked)) {
                                (null, []) => 'Rank of ${fmtInt(total)} peaks in Jathra',
                                (final c?, []) => '$c rank, of ${fmtInt(total)} peaks in Jathra',
                                (_, [(_, final n)]) => '$n rank, of ${fmtInt(total)} peaks in Jathra',
                                (_, final cs) => 'Rank across ${cs.length} countries, of ${fmtInt(total)} peaks in Jathra',
                              },
                              if (climbedHere > 0) '$climbedHere climbed',
                            ].join(' · '),
                      style: TextStyles.bodySm,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Press(
                    onTap: () => showRankInfo(context),
                    radius: Corners.full,
                    label: 'How ranks work',
                    child: SizedBox.square(
                      dimension: Gap.tap,
                      child: Icon(Ph.info, size: IconSize.scaled(context, IconSize.md, max: 1.3), color: Palette.ink2),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: Gap.x1),
              Expanded(
                child: Glass(
                  radius: Corners.card,
                  child: switch (snap) {
                    AsyncSnapshot(hasError: true) => _Message(
                        text: 'Peaks did not load.',
                        action: 'Try again',
                        onAction: () => setState(() => _load = _loadScope()),
                      ),
                    AsyncSnapshot(data: null) => const _Message(text: 'Loading peaks…'),
                    _ when all!.isEmpty => const _Message(text: 'No peaks yet. Restart Jathra to load the peak list.'),
                    _ when shown.isEmpty && q.isNotEmpty => _NoMatch(
                        query: _search.text.trim(),
                        onRequest: widget.onRequestPeak == null ? null : () => widget.onRequestPeak!(_search.text.trim()),
                      ),
                    _ when shown.isEmpty => const _Message(text: 'No peaks match these filters.'),
                    _ => _list(context, shown),
                  },
                ),
              ),
            ],
          );
        },
      );

  Widget _list(BuildContext context, List<RankedPeak> shown) {
    // Rank column fits the widest rank in this list: measured with the row's own style and text scale
    // (tabular figures: the largest rank is the widest). +1 rounds up sub-pixel widths.
    final maxRank = shown.fold(0, (m, r) => math.max(m, r.rank));
    final tp = TextPainter(
      text: TextSpan(text: fmtInt(maxRank), style: _PeakRow.rankStyle),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final rankW = tp.width.ceilToDouble() + 1;
    tp.dispose();
    return ListView.builder(
      // Fixed row height (follows text scale) keeps 3.4k rows cheap to scroll and jump.
      prototypeItem: _PeakRow(rankW: rankW, rank: 3324, name: 'Mount', region: 'Region', height: 8849, climbed: true, onTap: () {}),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.symmetric(vertical: Gap.x2),
      itemCount: shown.length,
      itemBuilder: (_, i) {
        final r = shown[i];
        return _PeakRow(
          rankW: rankW,
          rank: r.rank,
          name: r.peak.name,
          region: _region(r.peak),
          height: r.peak.height,
          climbed: widget.climbed.contains(r.peak.id),
          onTap: () => widget.onOpenPeak(r.peak.id),
        );
      },
    );
  }

  Widget _chips(BuildContext context, List<RankedPeak>? all) {
    final filters = [
      switch ((_minHeight, _maxHeight)) {
        (null, null) => null,
        (final lo?, null) => '${fmtInt(lo)} m+',
        (null, final hi?) => 'Up to ${fmtInt(hi)} m',
        (final lo?, final hi?) => '${fmtInt(lo)}–${fmtInt(hi)} m',
      },
      _range,
    ].nonNulls.toList();
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          PillChip(
            label: 'World',
            icon: Ph.globe,
            selected: _continent == null && _picked.isEmpty,
            onTap: () => _setScope(),
          ),
          const SizedBox(width: Gap.x2),
          PillChip(
            label: _continent ?? 'Continent',
            selected: _continent != null,
            onTap: () async {
              final pick = await _pickFrom(context, 'Continent', [for (final c in peakContinents) (c, c)],
                  selected: _continent);
              if (pick != null) _setScope(continent: pick.$1);
            },
          ),
          const SizedBox(width: Gap.x2),
          PillChip(
            label: countryChipLabel([for (final (_, n) in _picked) n]),
            selected: _picked.isNotEmpty,
            onTap: () async {
              final pick = await showGlassSheet<List<(String, String)>>(
                context,
                title: 'Countries',
                builder: (sheet) => _CountrySheet(items: _countries, picked: {for (final (c, _) in _picked) c}),
              );
              // Done with nothing ticked = World.
              if (pick != null) _setScope(countries: pick);
            },
          ),
          const SizedBox(width: Gap.x2),
          PillChip(
            label: filters.isEmpty ? 'Height, range' : filters.join(' · '),
            icon: Ph.funnelSimple,
            selected: filters.isNotEmpty,
            onTap: all == null ? null : () => _showFilters(context, all),
          ),
        ],
      ),
    );
  }

  /// One-choice list sheet. Returns (key, name) or null.
  Future<(String, String)?> _pickFrom(BuildContext context, String title, List<(String, String)> items, {String? selected}) =>
      showGlassSheet<(String, String)>(
        context,
        title: title,
        builder: (sheet) => ListView.builder(
          shrinkWrap: true,
          padding: EdgeInsets.zero, // no inherited safe-area gap inside sheets
          itemCount: items.length,
          itemBuilder: (_, i) => _ChoiceRow(
            label: items[i].$2,
            selected: items[i].$2 == selected,
            onTap: () => Navigator.pop(sheet, items[i]),
          ),
        ),
      );

  void _showFilters(BuildContext context, List<RankedPeak> all) {
    final ranges = {for (final r in all) ?r.peak.range}.toList()..sort();
    // Typed height limits = lowest and highest peak of this scope list (no repo call).
    final lo = all.fold<int>(all.first.peak.height, (m, r) => math.min(m, r.peak.height));
    final hi = all.fold<int>(all.first.peak.height, (m, r) => math.max(m, r.peak.height));
    showGlassSheet<void>(
      context,
      title: 'Filter peaks',
      builder: (sheet) => StatefulBuilder(
        builder: (sheet, set) {
          void apply(VoidCallback f) {
            setState(f);
            set(() {});
          }

          final v = heightInput(_minCtl.text, _maxCtl.text, lo, hi);
          void typed(String _) {
            final n = heightInput(_minCtl.text, _maxCtl.text, lo, hi);
            // A bound with an error is not applied (no stale value from half-typed input).
            apply(() {
              _minHeight = n.minError == null ? n.min : null;
              _maxHeight = n.maxError == null ? n.max : null;
            });
          }

          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _HeightField(
                      label: 'Min height (m)',
                      hint: 'From ${fmtInt(lo)}',
                      controller: _minCtl,
                      error: v.minError,
                      onChanged: typed,
                    ),
                  ),
                  const SizedBox(width: Gap.x3),
                  Expanded(
                    child: _HeightField(
                      label: 'Max height (m)',
                      hint: 'To ${fmtInt(hi)}',
                      controller: _maxCtl,
                      error: v.maxError,
                      onChanged: typed,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: Gap.x4),
              Text('Range', style: TextStyles.bodySm),
              const SizedBox(height: Gap.x1),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  padding: EdgeInsets.zero, // no inherited safe-area gap inside sheets
                  itemCount: ranges.length + 1,
                  itemBuilder: (_, i) => _ChoiceRow(
                    label: i == 0 ? 'Any range' : ranges[i - 1],
                    selected: i == 0 ? _range == null : _range == ranges[i - 1],
                    onTap: () => apply(() => _range = i == 0 ? null : ranges[i - 1]),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  // ---------------- Challenges ----------------

  Widget _challenges(BuildContext context) {
    final list = widget.challenges;
    if (list == null) {
      final retry = widget.onRetryChallenges;
      return Glass(
        radius: Corners.card,
        child: retry == null
            ? const _Message(text: 'Loading challenges…')
            : _Message(text: 'Challenges did not load.', action: 'Try again', onAction: retry),
      );
    }
    return ListView.separated(
      padding: EdgeInsets.zero,
      itemCount: list.length,
      separatorBuilder: (_, _) => const SizedBox(height: Gap.x3),
      itemBuilder: (_, i) {
        final c = list[i];
        return Press(
          onTap: () => _showChallenge(context, c),
          radius: Corners.card,
          label: '${c.title}, ${c.done} of ${c.total} climbed${c.complete ? ', complete' : ''}. Open list',
          child: GlassCard(
            child: Row(
              children: [
                _Ring(done: c.done, total: c.total, complete: c.complete),
                const SizedBox(width: Gap.x4),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(c.title, style: TextStyles.headline),
                      Text(c.complete ? 'Complete · ${c.blurb}' : c.blurb, style: TextStyles.bodySm),
                    ],
                  ),
                ),
                const SizedBox(width: Gap.x2),
                Container(
                  width: Gap.x10,
                  height: Gap.x10,
                  decoration: BoxDecoration(
                    color: Palette.fillSecondary,
                    shape: BoxShape.circle,
                    border: Border.all(color: Palette.rim, width: Line.hairline),
                  ),
                  child: Icon(Ph.arrowUpRight, size: IconSize.scaled(context, IconSize.md, max: 1.3), color: Palette.ink),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showChallenge(BuildContext context, ChallengeItem c) => showGlassSheet<void>(
        context,
        title: c.title,
        builder: (sheet) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('${c.done} of ${c.total} climbed${c.note == null ? '' : '. ${c.note}'}', style: TextStyles.bodySm),
            const SizedBox(height: Gap.x2),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                padding: EdgeInsets.zero, // no inherited safe-area gap inside sheets
                itemCount: c.entries.length,
                itemBuilder: (_, i) {
                  final e = c.entries[i];
                  return ListRow(
                    title: e.name,
                    subtitle: e.sub,
                    semantics: '${e.name}, ${e.sub}, ${e.climbed ? 'climbed' : 'not climbed'}',
                    icon: e.climbed ? Ph.checkCircle : Ph.mountains,
                    iconColor: e.climbed ? Palette.been : Palette.ink3,
                    onTap: () {
                      Navigator.pop(sheet);
                      widget.onOpenPeak(e.peakId);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      );
}

// ---------------- Parts ----------------

/// Two-segment control: rim track, active segment = lighter glass (same look as an active PillChip).
class _Segments extends StatelessWidget {
  const _Segments({required this.labels, required this.index, required this.onChanged});
  final List<String> labels;
  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(Gap.x1),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(Corners.full),
          border: Border.all(color: Palette.rim, width: Line.hairline),
        ),
        child: Row(
          children: [
            for (var i = 0; i < labels.length; i++)
              Expanded(
                child: Press(
                  onTap: () => onChanged(i),
                  radius: Corners.full,
                  selected: i == index,
                  label: labels[i],
                  child: AnimatedContainer(
                    duration: Motion.of(context, Motion.base),
                    curve: Motion.ease,
                    constraints: const BoxConstraints(minHeight: Gap.x10),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: i == index ? Palette.fillActive : const Color(0x00FFFFFF),
                      borderRadius: BorderRadius.circular(Corners.full),
                      border: Border.all(color: i == index ? Palette.rimStrong : const Color(0x00FFFFFF), width: Line.hairline),
                    ),
                    child: Text(labels[i],
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyles.chip.copyWith(color: i == index ? Palette.ink : Palette.ink2)),
                  ),
                ),
              ),
          ],
        ),
      );
}

class _SearchField extends StatelessWidget {
  const _SearchField({required this.controller, required this.hint, required this.onChanged, this.label = 'Search peaks'});
  final TextEditingController controller;
  final String hint, label;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    OutlineInputBorder b(Color c, double w) =>
        OutlineInputBorder(borderRadius: BorderRadius.circular(Corners.full), borderSide: BorderSide(color: c, width: w));
    return Semantics(
      label: label,
      textField: true,
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        textInputAction: TextInputAction.search,
        style: TextStyles.body,
        cursorColor: Palette.ink,
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyles.body.copyWith(color: Palette.ink3),
          filled: true,
          fillColor: Palette.fillSecondary,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(vertical: Gap.x3),
          constraints: const BoxConstraints(minHeight: Gap.tap),
          prefixIcon: Icon(Ph.magnifyingGlass, size: IconSize.scaled(context, IconSize.md, max: 1.3), color: Palette.ink2),
          suffixIcon: controller.text.isEmpty
              ? null
              : IconButton(
                  tooltip: 'Clear search',
                  icon: Icon(Ph.x, size: IconSize.scaled(context, IconSize.md, max: 1.3), color: Palette.ink2),
                  onPressed: () {
                    controller.clear();
                    onChanged('');
                  },
                ),
          enabledBorder: b(Palette.rim, Line.hairline),
          focusedBorder: b(Palette.focus, Line.focus),
        ),
      ),
    );
  }
}

/// Digits-only height field for the filter sheet. Label above (wraps at 1.3x), limit as hint, error below.
class _HeightField extends StatelessWidget {
  const _HeightField({required this.label, required this.hint, required this.controller, required this.error, required this.onChanged});
  final String label, hint;
  final TextEditingController controller;
  final String? error;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    OutlineInputBorder b(Color c, double w) =>
        OutlineInputBorder(borderRadius: BorderRadius.circular(Corners.md), borderSide: BorderSide(color: c, width: w));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(label, style: TextStyles.bodySm),
        const SizedBox(height: Gap.x1),
        TextField(
          controller: controller,
          onChanged: onChanged,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(5)],
          textInputAction: TextInputAction.done,
          style: TextStyles.body,
          cursorColor: Palette.ink,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyles.body.copyWith(color: Palette.ink3),
            hintMaxLines: 1,
            errorText: error,
            errorMaxLines: 3,
            errorStyle: TextStyles.bodySm.copyWith(color: Palette.danger),
            filled: true,
            fillColor: Palette.fillSecondary,
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(horizontal: Gap.x3, vertical: Gap.x3),
            constraints: const BoxConstraints(minHeight: Gap.tap),
            enabledBorder: b(Palette.rim, Line.hairline),
            focusedBorder: b(Palette.focus, Line.focus),
            errorBorder: b(Palette.danger, Line.hairline),
            focusedErrorBorder: b(Palette.danger, Line.focus),
          ),
        ),
      ],
    );
  }
}

/// Ranked row: rank | name (+ climbed tick) over countries · range | height m.
class _PeakRow extends StatelessWidget {
  const _PeakRow({
    required this.rankW,
    required this.rank,
    required this.name,
    required this.region,
    required this.height,
    required this.climbed,
    required this.onTap,
  });
  final int rank, height;
  final double rankW;
  final String name, region;
  final bool climbed;
  final VoidCallback onTap;

  static final rankStyle = TextStyles.numeralMd.copyWith(fontSize: 20, color: Palette.ink2);

  @override
  Widget build(BuildContext context) {
    return Press(
      onTap: onTap,
      radius: Corners.sm,
      label: '$name, $region, ${fmtInt(height)} metres, rank $rank${climbed ? ', climbed' : ''}',
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Gap.x4, vertical: Gap.x2),
        child: Row(
          children: [
            SizedBox(
              width: rankW,
              child: Text(fmtInt(rank), maxLines: 1, style: rankStyle),
            ),
            const SizedBox(width: Gap.x3),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(child: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyles.body)),
                      if (climbed) ...[
                        const SizedBox(width: Gap.x1),
                        Icon(Ph.checkCircle, size: IconSize.scaled(context, IconSize.sm), color: Palette.been),
                      ],
                    ],
                  ),
                  Text(region.isEmpty ? ' ' : region, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyles.bodySm),
                ],
              ),
            ),
            const SizedBox(width: Gap.x2),
            Text.rich(
              TextSpan(children: [
                TextSpan(text: fmtInt(height), style: TextStyles.numeralMd.copyWith(fontSize: 20)),
                TextSpan(text: ' m', style: TextStyles.bodySm.copyWith(color: Palette.ink3)),
              ]),
              maxLines: 1,
            ),
          ],
        ),
      ),
    );
  }
}

/// Empty search: message + "Request this peak" (T-038).
class _NoMatch extends StatelessWidget {
  const _NoMatch({required this.query, required this.onRequest});
  final String query;
  final VoidCallback? onRequest;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(Gap.x4),
      children: [
        Text('No peak named "$query" in Jathra.', style: TextStyles.body),
        const SizedBox(height: Gap.x2),
        ListRow(
          title: 'Request this peak',
          subtitle: 'Ask us to add "$query"',
          icon: Ph.listPlus,
          onTap: onRequest,
        ),
      ],
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.text, this.action, this.onAction});
  final String text;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(Gap.x6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(text, textAlign: TextAlign.center, style: TextStyles.body.copyWith(color: Palette.ink2)),
              if (action != null) ...[
                const SizedBox(height: Gap.x4),
                AppButton(label: action!, onPressed: onAction, variant: AppButtonVariant.secondary),
              ],
            ],
          ),
        ),
      );
}

class _ChoiceRow extends StatelessWidget {
  const _ChoiceRow({required this.label, required this.selected, required this.onTap, this.multi = false});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  /// Many-choice list: an empty ring shows on rows not ticked.
  final bool multi;

  @override
  Widget build(BuildContext context) {
    final size = IconSize.scaled(context, IconSize.md);
    return ListRow(
      title: label,
      onTap: onTap,
      semantics: selected ? '$label, selected' : multi ? '$label, not selected' : label,
      trailing: selected
          ? Icon(Ph.checkCircle, size: size, color: Palette.ink)
          : multi
              ? Padding(
                  padding: EdgeInsets.all(size / 12), // the glyph's own inset, so both states line up
                  child: Container(
                    width: size * 5 / 6,
                    height: size * 5 / 6,
                    decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Palette.ink3, width: Line.hairline)),
                  ),
                )
              : const SizedBox.shrink(),
    );
  }
}

/// Country sheet: search (case and accent blind), tick many, Clear + Done. Pops the picked list sorted by name.
class _CountrySheet extends StatefulWidget {
  const _CountrySheet({required this.items, required this.picked});
  final List<(String, String)> items; // (ISO3, name), sorted by name
  final Set<String> picked;

  @override
  State<_CountrySheet> createState() => _CountrySheetState();
}

class _CountrySheetState extends State<_CountrySheet> {
  late final _picked = {...widget.picked};
  final _q = TextEditingController();

  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final q = foldName(_q.text.trim());
    final shown = [for (final it in widget.items) if (nameMatches(it.$2, q)) it];
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SearchField(controller: _q, hint: 'Search countries', label: 'Search countries', onChanged: (_) => setState(() {})),
        const SizedBox(height: Gap.x2),
        Flexible(
          child: shown.isEmpty
              ? Padding(
                  padding: const EdgeInsets.symmetric(vertical: Gap.x4),
                  child: Text('No country named "${_q.text.trim()}" has peaks in Jathra.', style: TextStyles.body.copyWith(color: Palette.ink2)),
                )
              : ListView.builder(
                  shrinkWrap: true,
                  padding: EdgeInsets.zero,
                  keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                  itemCount: shown.length,
                  itemBuilder: (_, i) => _ChoiceRow(
                    label: shown[i].$2,
                    multi: true,
                    selected: _picked.contains(shown[i].$1),
                    onTap: () => setState(() => _picked.contains(shown[i].$1) ? _picked.remove(shown[i].$1) : _picked.add(shown[i].$1)),
                  ),
                ),
        ),
        const SizedBox(height: Gap.x3),
        Row(
          children: [
            Expanded(
              child: AppButton(
                label: 'Clear',
                variant: AppButtonVariant.secondary,
                onPressed: _picked.isEmpty ? null : () => setState(_picked.clear),
              ),
            ),
            const SizedBox(width: Gap.x3),
            Expanded(
              child: AppButton(
                label: 'Done',
                onPressed: () => Navigator.pop(context, [for (final it in widget.items) if (_picked.contains(it.$1)) it]),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Progress ring: hairline track, ink arc ([Palette.been] when complete), "5/14" inside.
/// The arc grows once on first show (280 ms ease out); reduce motion: drawn at once.
class _Ring extends StatelessWidget {
  const _Ring({required this.done, required this.total, required this.complete});
  final int done, total;
  final bool complete;

  static const size = Gap.x14;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: total == 0 ? 0 : done / total),
          duration: Motion.of(context, Motion.entrance),
          curve: Motion.ease,
          builder: (_, v, child) => CustomPaint(painter: _RingPainter(v, complete ? Palette.been : Palette.ink), child: child),
          child: SizedBox.square(
            dimension: size,
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Padding(
                  padding: const EdgeInsets.all(Gap.x2),
                  child: Text('$done/$total', style: TextStyles.chip),
                ),
              ),
            ),
          ),
        ),
      );
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.value, this.color);
  final double value;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const w = 3.0;
    final rect = (Offset.zero & size).deflate(w / 2);
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w;
    canvas.drawArc(rect, 0, 2 * math.pi, false, p..color = Palette.rim);
    if (value > 0) {
      canvas.drawArc(rect, -math.pi / 2, 2 * math.pi * value, false, p
        ..color = color
        ..strokeCap = StrokeCap.round);
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.value != value || old.color != color;
}
