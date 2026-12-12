// T-049 you and one friend: countries, summits, shared peak wishlist, flat map. Plain data in; nothing is stored.
import 'package:material_ui/material_ui.dart';

import '../../data/data.dart';
import '../../design/design.dart';
import '../../social/friends_remote.dart';
import '../map/map_probe.dart';
import '../map/status_colors.dart';
import '../map/status_filter_chips.dart' show StatusSwatch;
import '../mountains/mountains_tab_view.dart' show fmtInt;
import 'friend_profile_view.dart' show HiddenNote, knownPeaks, peakRows;

/// The signed-in user's own data.
class CompareMine {
  const CompareMine({this.countries = const {}, this.summits = const [], this.wishlist = const []});

  /// Country id -> status.
  final Map<String, PlaceStatus> countries;

  /// Peak ids.
  final Iterable<String> summits, wishlist;
}

enum CompareMode { you, them, both }

/// Both mode shows categories with the three status looks: shared = solid, only you = hatch, only them = dots.
const _shared = Status.been, _onlyYou = Status.lived, _onlyThem = Status.wishlist;

/// Visited = been or lived. A wishlist country is not visited.
Set<String> _visited(Map<String, PlaceStatus> m) => {
      for (final e in m.entries)
        if (e.value == PlaceStatus.been || e.value == PlaceStatus.lived) e.key,
    };

class FriendCompareView extends StatefulWidget {
  const FriendCompareView({
    super.key,
    required this.name,
    required this.them,
    required this.mine,
    required this.peaks,
    required this.countryNames,
    required this.mapFactory,
    this.failed = false,
    this.onRetry,
  });

  /// "@name" of the friend.
  final String name;
  final FriendProfile them;

  /// null = still loading.
  final CompareMine? mine;

  /// Every peak id of both users that this app version knows.
  final Map<String, Peak> peaks;
  final Map<String, String> countryNames;

  /// Called once per screen. The screen disposes the probe.
  final MapProbe Function() mapFactory;

  /// [mine] did not load.
  final bool failed;
  final VoidCallback? onRetry;

  @override
  State<FriendCompareView> createState() => _FriendCompareViewState();
}

class _FriendCompareViewState extends State<FriendCompareView> {
  MapProbe? _probe; // made only when there is data to draw
  late CompareMode _mode = widget.them.countries == null ? CompareMode.you : CompareMode.both;

  @override
  void didUpdateWidget(FriendCompareView old) {
    super.didUpdateWidget(old);
    if (widget.them.countries == null) _mode = CompareMode.you;
    _probe?.setStatuses(_statuses());
  }

  @override
  void dispose() {
    _probe?.dispose();
    super.dispose();
  }

  Map<String, Status> _statuses() {
    final mine = widget.mine?.countries ?? const {}, theirs = widget.them.countries ?? const {};
    if (_mode != CompareMode.both) {
      final m = _mode == CompareMode.you ? mine : theirs;
      return {for (final e in m.entries) e.key: Status.fromPlace(e.value)};
    }
    final a = _visited(mine), b = _visited(theirs);
    return {
      for (final id in a) id: b.contains(id) ? _shared : _onlyYou,
      for (final id in b.difference(a)) id: _onlyThem,
    };
  }

  void _select(CompareMode m) {
    setState(() => _mode = m);
    _probe?.setStatuses(_statuses());
  }

  @override
  Widget build(BuildContext context) {
    final mine = widget.mine;
    return AppScaffold(
      title: 'Compare',
      backLabel: 'Back to profile',
      scroll: false,
      body: widget.failed || mine == null
          ? Align(
              alignment: Alignment.topCenter,
              child: GlassCard(
                child: widget.failed
                    ? Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Semantics(header: true, child: const Text('Your data did not load', style: TextStyles.headline)),
                          const SizedBox(height: Gap.x6),
                          AppButton(
                              label: 'Try again',
                              variant: AppButtonVariant.secondary,
                              fullWidth: true,
                              onPressed: widget.onRetry),
                        ],
                      )
                    : Semantics(
                        liveRegion: true,
                        child: SizedBox(width: double.infinity, child: _body('Loading comparison…')),
                      ),
              ),
            )
          // The map stays outside the scroll view, so a map drag never scrolls the page.
          : LayoutBuilder(
              builder: (context, c) {
                final details = SingleChildScrollView(child: _details(mine));
                if (c.maxWidth > c.maxHeight) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: Column(children: [_modes(), Expanded(child: _map()), _legend()]),
                      ),
                      const SizedBox(width: Gap.x3),
                      Expanded(child: details),
                    ],
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _modes(),
                    const SizedBox(height: Gap.x2),
                    SizedBox(height: (c.maxHeight * 0.38).clamp(160, 360), child: _map()),
                    const SizedBox(height: Gap.x2),
                    _legend(),
                    const SizedBox(height: Gap.x3),
                    Expanded(child: details),
                  ],
                );
              },
            ),
    );
  }

  Widget _body(String text) => Text(text, style: TextStyles.body.copyWith(color: Palette.ink2));

  Widget _modes() => Wrap(
        alignment: WrapAlignment.center,
        spacing: Gap.x2,
        children: [
          for (final (m, word) in const [
            (CompareMode.you, 'You'),
            (CompareMode.them, 'Them'),
            (CompareMode.both, 'Both'),
          ])
            PillChip(
              label: word,
              selected: _mode == m,
              onTap: m != CompareMode.you && widget.them.countries == null ? null : () => _select(m),
            ),
        ],
      );

  Widget _map() {
    final probe = _probe ??= widget.mapFactory()..setStatuses(_statuses());
    return ClipRRect(
      borderRadius: BorderRadius.circular(Corners.sm),
      child: ValueListenableBuilder<String?>(
        valueListenable: probe.error,
        builder: (context, error, _) => error != null
            ? Center(
                child: SingleChildScrollView(
                  child: Semantics(liveRegion: true, child: _body('$error The lists still work.')),
                ),
              )
            : Stack(
                fit: StackFit.expand,
                children: [
                  Semantics(
                    container: true,
                    label: 'Map of ${switch (_mode) {
                      CompareMode.you => 'your countries',
                      CompareMode.them => 'the countries of ${widget.name}',
                      CompareMode.both => 'your countries and the countries of ${widget.name}',
                    }}',
                    child: probe.build(context),
                  ),
                  Positioned(
                    right: Gap.x2,
                    bottom: Gap.x2,
                    child: ZoomCapsule(onIn: () => probe.zoomBy(1), onOut: () => probe.zoomBy(-1)),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _legend() {
    final items = _mode == CompareMode.both
        ? const [(_shared, 'Shared'), (_onlyYou, 'Only you'), (_onlyThem, 'Only them')]
        : const [(Status.been, 'Been'), (Status.lived, 'Lived'), (Status.wishlist, 'Wishlist')];
    if (_statuses().isEmpty) {
      return Center(child: _body('No countries on this map yet.'));
    }
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: Gap.x4,
      runSpacing: Gap.x1,
      children: [
        for (final (s, word) in items)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _swatch(s),
              const SizedBox(width: Gap.x2),
              Text(word, style: TextStyles.chip.copyWith(color: Palette.ink2)),
            ],
          ),
      ],
    );
  }

  Widget _swatch(Status s) => ExcludeSemantics(
        child: CustomPaint(size: Size.square(IconSize.scaled(context, IconSize.sm)), painter: StatusSwatch(s.kind)),
      );

  Widget _card(String title, List<Widget> children) => GlassCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(header: true, container: true, child: Text(title, style: TextStyles.headline)),
            const SizedBox(height: Gap.x4),
            ...children,
          ],
        ),
      );

  Widget _details(CompareMine mine) {
    final them = widget.them, who = widget.name;
    final countries = them.countries, summits = them.summits;
    // Hidden summits hide the wishlist too.
    final shared = summits == null ? null : mine.wishlist.toSet().intersection({...?them.wishlist}).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _card('You and $who', [
          if (countries == null) HiddenNote('$who hides their map. Only your map shows.') else ..._groups(mine.countries, countries),
        ]),
        const SizedBox(height: Gap.x3),
        _card('Summits', [
          if (summits == null) ...[
            _side('You', mine.summits),
            const SizedBox(height: Gap.x4),
            HiddenNote('$who hides their summits and peak wishlist.'),
          ] else if (MediaQuery.textScalerOf(context).scale(1) > 1.3) ...[
            _side('You', mine.summits),
            const SizedBox(height: Gap.x4),
            _side('Them', summits),
          ] else
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: _side('You', mine.summits)),
                const SizedBox(width: Gap.x3),
                Expanded(child: _side('Them', summits)),
              ],
            ),
        ]),
        if (shared != null) ...[
          const SizedBox(height: Gap.x3),
          _card('Shared peak wishlist (${shared.length})', [
            if (shared.isEmpty) _body('No peak is on both wishlists yet.') else ...peakRows(shared, widget.peaks),
          ]),
        ],
      ],
    );
  }

  /// Shared / only you / only them: swatch, word, count, names.
  List<Widget> _groups(Map<String, PlaceStatus> mine, Map<String, PlaceStatus> theirs) {
    final a = _visited(mine), b = _visited(theirs);
    final groups = [
      (_shared, 'Shared', a.intersection(b)),
      (_onlyYou, 'Only you', a.difference(b)),
      (_onlyThem, 'Only them', b.difference(a)),
    ];
    return [
      for (final (i, (s, word, ids)) in groups.indexed) ...[
        if (i > 0) const SizedBox(height: Gap.x4),
        Semantics(
          container: true,
          label: '$word, ${ids.length} ${ids.length == 1 ? 'country' : 'countries'}',
          excludeSemantics: true,
          child: Row(
            children: [
              _swatch(s),
              const SizedBox(width: Gap.x2),
              Expanded(child: Text(word, style: TextStyles.body)),
              Text('${ids.length}', style: TextStyles.numeralMd, textScaler: TextStyles.capped(context)),
            ],
          ),
        ),
        const SizedBox(height: Gap.x1),
        _body(ids.isEmpty ? 'None yet.' : ([for (final id in ids) widget.countryNames[id] ?? id]..sort()).join(', ')),
      ],
    ];
  }

  /// Summit count and highest summit of one user.
  Widget _side(String who, Iterable<String> ids) {
    final top = knownPeaks(ids, widget.peaks).firstOrNull;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        NumeralBlock(
          label: who,
          head: '${ids.length}',
          tail: ids.length == 1 ? ' summit' : ' summits',
          style: TextStyles.numeralLg,
        ),
        if (top != null) ...[
          const SizedBox(height: Gap.x1),
          Text('Highest: ${top.name}, ${fmtInt(top.height)} m', style: TextStyles.bodySm),
        ],
      ],
    );
  }
}
