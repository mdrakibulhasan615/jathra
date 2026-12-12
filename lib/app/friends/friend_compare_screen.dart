// T-049 loads my data for FriendCompareView. Nothing is stored; an account switch removes the screen.
import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../data/data.dart';
import '../../social/friends_remote.dart';
import '../account/sync_controller.dart';
import '../map/maplibre_probe.dart';
import '../safe_error.dart';
import 'friend_compare_view.dart';

class FriendCompareScreen extends StatefulWidget {
  const FriendCompareScreen({
    super.key,
    required this.name,
    required this.them,
    required this.account,
    required this.repo,
    required this.peaks,
    required this.countryNames,
  });

  final String name;
  final FriendProfile them;
  final SyncController account;
  final PlacesRepository repo;
  final PeaksRepository peaks;
  final Map<String, String> countryNames;

  @override
  State<FriendCompareScreen> createState() => _FriendCompareScreenState();
}

class _FriendCompareScreenState extends State<FriendCompareScreen> {
  String? _viewer;
  CompareMine? _mine;
  Map<String, Peak> _peaks = const {};
  bool _failed = false, _gone = false;

  @override
  void initState() {
    super.initState();
    _viewer = widget.account.userId; // read now, not on first use after a switch
    widget.account.addListener(_onAccount);
    unawaited(_load());
  }

  @override
  void dispose() {
    widget.account.removeListener(_onAccount);
    super.dispose();
  }

  /// Another account must not see this comparison: drop the screen and any late result.
  void _onAccount() {
    if (_gone || widget.account.userId == _viewer) return;
    _gone = true;
    final route = ModalRoute.of(context);
    if (route != null) Navigator.of(context).removeRoute(route);
  }

  Future<void> _load() async {
    setState(() {
      _mine = null;
      _failed = false;
    });
    try {
      final countries = {for (final p in await widget.repo.list()) p.countryId: p.status};
      final summits = await widget.peaks.climbedPeakIds();
      final wishlist = await widget.peaks.wishlist();
      final them = widget.them;
      final peaks = await widget.peaks.peaksByIds([
        ...{...summits, ...wishlist, ...?them.summits, ...?them.wishlist},
      ]);
      if (!mounted || _gone) return;
      setState(() {
        _peaks = {for (final k in peaks) k.id: k};
        _mine = CompareMine(countries: countries, summits: summits, wishlist: wishlist);
      });
    } catch (e) {
      debugPrint('Friend compare: ${safeError(e)}');
      if (mounted && !_gone) setState(() => _failed = true);
    }
  }

  @override
  Widget build(BuildContext context) => FriendCompareView(
        name: widget.name,
        them: widget.them,
        mine: _mine,
        peaks: _peaks,
        countryNames: widget.countryNames,
        mapFactory: MapLibreProbe.new,
        failed: _failed,
        onRetry: () => unawaited(_load()),
      );
}
