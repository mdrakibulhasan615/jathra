import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../data/data.dart';
import '../app_scope.dart';
import '../safe_error.dart';
import '../share/share_flow.dart';
import 'stats_tab_view.dart';

/// Stats tab: follows the territory switch and the marks (GEO-04, GEO-05).
class StatsTab extends StatefulWidget {
  const StatsTab({super.key});

  @override
  State<StatsTab> createState() => _StatsTabState();
}

class _StatsTabState extends State<StatsTab> {
  StreamSubscription<bool>? _switch;
  StreamSubscription<Stats>? _stats;
  bool _territories = false;
  StatsText? _text;
  String? _error;
  bool _shareOpen = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_switch != null) return;
    final s = AppScope.of(context);
    _switch = s.settings.watchIncludeTerritories().listen((v) {
      // Resubscribe on each switch value: the total depends on it.
      unawaited(_stats?.cancel());
      _stats = s.repo.watchStats(includeTerritories: v).listen(
        (st) => setState(() {
          _territories = v;
          _text = StatsText.build(st);
          _error = null;
        }),
        onError: _onError,
      );
    }, onError: _onError);
  }

  void _onError(Object e) {
    debugPrint('Stats stream: ${safeError(e)}');
    if (mounted) setState(() => _error = 'Stats did not load. Try again later.');
  }

  @override
  void dispose() {
    _switch?.cancel();
    _stats?.cancel();
    super.dispose();
  }

  Future<void> _share() async {
    // A fast double tap must not push two share pages.
    if (_shareOpen) return;
    _shareOpen = true;
    try {
      await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const SharePage()));
    } finally {
      _shareOpen = false;
    }
  }

  @override
  Widget build(BuildContext context) => StatsTabView(
    countries: _text?.countries,
    percent: _text?.percent,
    continents: _text?.continents,
    includeTerritories: _territories,
    error: _error,
    onShare: () => unawaited(_share()),
  );
}
