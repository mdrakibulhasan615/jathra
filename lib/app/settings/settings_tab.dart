import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../account/account_views.dart' show SyncStatus;
import '../account/sign_in_flow.dart';
import '../account/sync_controller.dart';
import '../app_scope.dart';
import '../quick_pick/quick_pick_screen.dart';
import '../safe_error.dart';
import 'credits_sheet.dart';
import 'settings_tab_view.dart';

/// Settings tab: territory switch, bulk add, credits, delete all. The theme switch lives in the view.
class SettingsTab extends StatefulWidget {
  const SettingsTab({super.key});

  @override
  State<SettingsTab> createState() => _SettingsTabState();
}

class _SettingsTabState extends State<SettingsTab> {
  StreamSubscription<bool>? _sub;
  bool? _territories; // null until the first value: the switch stays off
  bool _deleting = false;
  bool _bulkOpen = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sub ??= AppScope.of(context).settings.watchIncludeTerritories().listen(
      (v) => setState(() => _territories = v),
      onError: (Object e) => debugPrint('Territories stream: ${safeError(e)}'),
    );
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  void _snack(String text) => ScaffoldMessenger.maybeOf(context)
      ?.showSnackBar(SnackBar(content: Text(text)));

  Future<void> _setTerritories(bool v) async {
    try {
      await AppScope.of(context).settings.setIncludeTerritories(v);
    } catch (e) {
      debugPrint('Territories not saved: ${safeError(e)}');
      if (mounted) _snack('Not saved. Try again.');
    }
  }

  Future<void> _bulkAdd() async {
    // A fast double tap must not push two pages.
    if (_bulkOpen) return;
    _bulkOpen = true;
    try {
      await openQuickPickAgain(context);
    } finally {
      _bulkOpen = false;
    }
  }

  Future<void> _deleteAll() async {
    if (_deleting) return;
    final repo = AppScope.of(context).repo;
    if (!await confirmDeleteAll(context) || !mounted) return;
    setState(() => _deleting = true);
    try {
      await repo.deleteAll();
      if (mounted) _snack('All marks deleted.');
    } catch (e) {
      // Fixed text only: an error message can hold the user's data.
      debugPrint('Delete all failed: ${safeError(e)}');
      if (mounted) _snack('Not deleted. Try again.');
    } finally {
      if (mounted) setState(() => _deleting = false);
    }
  }

  Future<void> _signOut() async {
    final c = AppScope.of(context).account;
    if (c == null) return;
    if (!await confirmAndSignOut(context, c) && mounted) _snack('Not signed out. Try again.');
  }

  @override
  Widget build(BuildContext context) {
    final account = AppScope.of(context).account;
    if (account == null) return _view(null); // no config: guest-only, no Account card
    return ListenableBuilder(listenable: account, builder: (context, _) => _view(account));
  }

  Widget _view(SyncController? account) => SettingsTabView(
    accountEmail: account?.userId == null ? null : (account!.email ?? 'Signed in'),
    syncStatus: account?.status ?? SyncStatus.synced,
    onSignIn: account == null || account.userId != null ? null : () => unawaited(openSignIn(context, account)),
    onSignOut: account?.userId == null ? null : () => unawaited(_signOut()),
    includeTerritories: _territories ?? false,
    onIncludeTerritories: _territories == null ? null : _setTerritories,
    onBulkAdd: () => unawaited(_bulkAdd()),
    onCredits: () => unawaited(showCreditsSheet(context)),
    onDeleteAll: () => unawaited(_deleteAll()),
    deleting: _deleting,
  );
}
