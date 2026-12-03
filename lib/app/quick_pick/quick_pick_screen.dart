import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../data/data.dart';
import '../app_scope.dart';
import '../safe_error.dart';
import 'quick_pick_logic.dart';
import 'quick_pick_page.dart';

/// First run: the quick pick until it is done or skipped, then [shell]. Needs an [AppScope] above.
class FirstRunGate extends StatefulWidget {
  const FirstRunGate({super.key, required this.quickPickDone, required this.shell});

  /// The `quick_pick_done` flag at start.
  final bool quickPickDone;
  final WidgetBuilder shell;

  @override
  State<FirstRunGate> createState() => _FirstRunGateState();
}

class _FirstRunGateState extends State<FirstRunGate> {
  late bool _done = widget.quickPickDone;

  @override
  Widget build(BuildContext context) => _done
      ? widget.shell(context)
      : QuickPickScreen(onFinished: () => setState(() => _done = true));
}

/// Quick pick (GEO-06): loads the counted countries and the marks, saves the ticks as Been.
class QuickPickScreen extends StatefulWidget {
  const QuickPickScreen({super.key, required this.onFinished});

  /// Called after Skip or Done. The flag is saved before (a save failure is only logged).
  final VoidCallback onFinished;

  @override
  State<QuickPickScreen> createState() => _QuickPickScreenState();
}

class _QuickPickScreenState extends State<QuickPickScreen> {
  List<QuickPickSection> _sections = const [];
  Map<String, PlaceStatus> _existing = const {};
  final _picked = <String>{};
  bool _busy = false, _loading = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loading) return;
    _loading = true;
    unawaited(_load());
  }

  Future<void> _load() async {
    final s = AppScope.of(context);
    try {
      final countries = await s.db.select(s.db.countries).get();
      final existing = await s.repo.watchStatuses().first;
      if (!mounted) return;
      setState(() {
        _sections = quickPickSections(countries);
        _existing = existing;
      });
    } catch (e) {
      // No list to show: go on to the app. The flag stays false, so the page shows next start.
      debugPrint('Quick pick not loaded: ${safeError(e)}');
      if (mounted) widget.onFinished();
    }
  }

  Future<void> _finish() async {
    try {
      await AppScope.of(context).settings.setQuickPickDone(true);
    } catch (e) {
      debugPrint('Quick pick flag not saved: ${safeError(e)}');
    }
    if (mounted) widget.onFinished();
  }

  Future<void> _done() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await applyQuickPick(AppScope.of(context).repo, _picked);
    } catch (e) {
      debugPrint('Quick pick not saved: ${safeError(e)}');
      if (!mounted) return;
      setState(() => _busy = false);
      // Fixed text only: an error message can hold the user's data.
      ScaffoldMessenger.maybeOf(context)
          ?.showSnackBar(const SnackBar(content: Text('Not saved. Try again.')));
      return;
    }
    if (mounted) await _finish();
  }

  @override
  Widget build(BuildContext context) => QuickPickView(
    sections: _sections,
    existing: _existing,
    picked: _picked,
    busy: _busy,
    onToggle: (id) => setState(() => _picked.contains(id) ? _picked.remove(id) : _picked.add(id)),
    onSkip: () => unawaited(_finish()),
    onDone: () => unawaited(_done()),
  );
}
