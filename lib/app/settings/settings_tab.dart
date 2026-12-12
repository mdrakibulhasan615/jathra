import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../account/account_views.dart' show SyncStatus;
import '../account/export.dart';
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
  bool _exporting = false;
  bool _deletingAccount = false;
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

  /// SAFE-03: all marks, settings and (signed in) email + photo metadata as one JSON file in the share sheet.
  Future<void> _export() async {
    if (_exporting) return;
    final s = AppScope.of(context);
    final signedIn = s.account?.userId != null;
    setState(() => _exporting = true);
    try {
      final now = DateTime.now();
      final json = buildExport(
        exportedAt: now,
        places: await s.repo.list(),
        areaMarks: await s.db.select(s.db.areaMarks).get(),
        settings: {
          'include_territories': await s.settings.includeTerritories,
          'map_look': (await s.settings.mapLook).name,
        },
        email: signedIn ? s.account!.email : null,
        photos: signedIn ? await s.photos?.listAll() : null,
        climbs: await s.db.select(s.db.climbs).get(),
        wishlist: await s.db.select(s.db.wishlist).get(),
        social: signedIn ? await s.friendsRemote?.exportSocial() : null,
      );
      final day = now.toIso8601String().substring(0, 10);
      await SharePlus.instance.share(ShareParams(files: [
        XFile.fromData(
          utf8.encode(const JsonEncoder.withIndent('  ').convert(json)),
          mimeType: 'application/json',
          name: 'jathra-export-$day.json',
        ),
      ], fileNameOverrides: ['jathra-export-$day.json'])); // share_plus ignores XFile.fromData name
    } catch (e) {
      debugPrint('Export failed: ${safeError(e)}');
      if (mounted) _snack('Not exported. Try again.');
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  /// SAFE-04: photos, server account, local data, then sign-out (SyncController.deleteAccount).
  Future<void> _deleteAccount() async {
    if (_deletingAccount) return;
    final c = AppScope.of(context).account;
    if (c == null) return;
    if (!await confirmDeleteAccount(context) || !mounted) return;
    setState(() => _deletingAccount = true);
    try {
      await c.deleteAccount();
      if (mounted) _snack('Account deleted.');
    } catch (e) {
      // Fixed text only: an error message can hold the user's data.
      debugPrint('Delete account failed: ${safeError(e)}');
      if (mounted) _snack('Not deleted. Try again.');
    } finally {
      if (mounted) setState(() => _deletingAccount = false);
    }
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
    onDeleteAccount: account?.userId == null ? null : () => unawaited(_deleteAccount()),
    deletingAccount: _deletingAccount,
    onExport: () => unawaited(_export()),
    exporting: _exporting,
    includeTerritories: _territories ?? false,
    onIncludeTerritories: _territories == null ? null : _setTerritories,
    onBulkAdd: () => unawaited(_bulkAdd()),
    onCredits: () => unawaited(showCreditsSheet(context)),
    onDeleteAll: () => unawaited(_deleteAll()),
    deleting: _deleting,
  );
}
