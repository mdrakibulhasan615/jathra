// T-045 Friends tab: sign-in gate, 13+ check box, username. T-046 requests and friends. No friend data goes to drift.
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/data.dart';
import '../../design/design.dart';
import '../../photos/photo_store.dart';
import '../../social/friends_remote.dart';
import '../../social/profile_remote.dart';
import '../../sync/sync.dart';
import '../account/account_views.dart';
import '../account/sign_in_flow.dart';
import '../account/sync_controller.dart';
import '../app_scope.dart';
import '../safe_error.dart';
import '../support.dart';
import 'friend_compare_screen.dart';
import 'friend_leaderboard_view.dart';
import 'friend_profile_view.dart';
import 'friend_qr_views.dart';
import 'report_dialog.dart';

class FriendsTab extends StatelessWidget {
  const FriendsTab({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final account = s.account, remote = s.profileRemote, friends = s.friendsRemote;
    return AppScaffold(
      title: 'Friends',
      background: Colors.transparent,
      body: GlassCard(
        child: account == null || remote == null || friends == null
            ? const _Column([_Body('Friends is not available in this version.')])
            : ListenableBuilder(
                listenable: account,
                // Keyed by user: an account switch drops all state and late results of the previous user.
                builder: (_, _) => account.userId == null
                    ? _Guest(account)
                    : _Profile(
                        key: ValueKey(account.userId),
                        remote: remote,
                        list: (stale) => _Friends(
                          account: account,
                          repo: s.repo,
                          peaks: s.peaks,
                          countryNames: s.countryNames,
                          photos: s.photos,
                          remote: friends,
                          badge: s.friendRequests,
                          onProfileStale: stale,
                        ),
                      ),
              ),
      ),
    );
  }
}

class _Column extends StatelessWidget {
  const _Column(this.children);
  final List<Widget> children;

  @override
  Widget build(BuildContext context) =>
      Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: children);
}

class _Title extends StatelessWidget {
  const _Title(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: Gap.x4),
        child: Semantics(header: true, container: true, child: Text(text, style: TextStyles.headline)),
      );
}

class _Body extends StatelessWidget {
  const _Body(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Text(text, style: TextStyles.body.copyWith(color: Palette.ink2));
}

class _StateIcon extends StatelessWidget {
  const _StateIcon(this.icon);
  final IconData icon;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: Gap.x4),
        child: Icon(icon, size: IconSize.scaled(context, IconSize.lg), color: Palette.ink2),
      );
}

class _Guest extends StatelessWidget {
  const _Guest(this.account);
  final SyncController account;

  @override
  Widget build(BuildContext context) => _Column([
        const _StateIcon(Ph.users),
        const _Title('Add your friends'),
        const _Body('Sign in to choose a username and add friends.'),
        const SizedBox(height: Gap.x6),
        AppButton(label: 'Sign in', fullWidth: true, onPressed: () => unawaited(openSignIn(context, account))),
      ]);
}

/// Loads the signed-in user's profile and shows the next step.
class _Profile extends StatefulWidget {
  const _Profile({super.key, required this.remote, required this.list});
  final ProfileRemote remote;

  /// The friend sections, shown once the username is set.
  final Widget Function(VoidCallback onProfileStale) list;

  @override
  State<_Profile> createState() => _ProfileState();
}

class _ProfileState extends State<_Profile> {
  final _name = TextEditingController();
  SocialProfile? _profile;
  bool _loadFailed = false, _checked = false, _busy = false, _savingHides = false;
  String? _error, _hidesError;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _profile = null;
      _loadFailed = false;
    });
    try {
      final p = await widget.remote.load();
      if (mounted) setState(() => _profile = p);
    } catch (e) {
      debugPrint('Friends load: ${safeError(e)}');
      if (mounted) setState(() => _loadFailed = true);
    }
  }

  /// One save at a time. A null [next] reloads the profile after success.
  /// [failText] gives the fixed text for an error; null reloads the profile.
  Future<void> _save(Future<void> Function() call, SocialProfile? next, String? Function(Object) failText) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await call();
      if (!mounted) return;
      setState(() {
        _busy = false;
        _profile = next ?? _profile;
      });
      if (next == null) await _load();
    } catch (e) {
      debugPrint('Friends save: ${safeError(e)}');
      if (!mounted) return;
      final text = failText(e);
      setState(() {
        _busy = false;
        _error = text;
      });
      if (text == null) await _load();
    }
  }

  // Reload: the account can already have a username (set before the age check).
  void _confirmAge() => unawaited(_save(widget.remote.confirmAge, null, (_) => 'Not saved. Try again.'));

  void _saveName() {
    final name = _name.text;
    if (name.isEmpty) return;
    unawaited(_save(
      () => widget.remote.setUsername(name),
      SocialProfile(
        username: name,
        ageConfirmed: true,
        hideMap: _profile?.hideMap ?? false,
        hideSummits: _profile?.hideSummits ?? false,
      ),
      (e) => switch (e) {
        UsernameException(error: UsernameError.invalid) => 'Use 3 to 30 characters: a-z, 0-9 or _.',
        UsernameException(error: UsernameError.taken) => 'That username is taken. Try another one.',
        UsernameException(error: UsernameError.blocked) => 'You cannot use that username. Choose another one.',
        UsernameException(error: UsernameError.ageNotConfirmed) => null,
        _ => mapAuthError(e) == AuthErrorKind.network ? AuthErrorText.offline : AuthErrorText.unknown,
      },
    ));
  }

  /// Optimistic. Taps during a save are ignored; an error puts the old value back.
  Future<void> _setHides({bool? map, bool? summits}) async {
    final old = _profile;
    if (old == null || _savingHides) return;
    final next = SocialProfile(
      username: old.username,
      ageConfirmed: old.ageConfirmed,
      hideMap: map ?? old.hideMap,
      hideSummits: summits ?? old.hideSummits,
    );
    setState(() {
      _profile = next;
      _savingHides = true;
      _hidesError = null;
    });
    try {
      await widget.remote.setHides(hideMap: next.hideMap, hideSummits: next.hideSummits);
    } catch (e) {
      debugPrint('Friends hide switches: ${safeError(e)}');
      if (!mounted) return;
      _profile = old;
      _hidesError = 'Not saved. ${failText(e)}';
    }
    if (mounted) setState(() => _savingHides = false);
  }

  @override
  Widget build(BuildContext context) {
    final p = _profile;
    if (_loadFailed) {
      return _Column([
        const _StateIcon(Ph.cloudSlash),
        const _Title('Friends did not load'),
        const _Body('Check the internet and try again.'),
        const SizedBox(height: Gap.x6),
        AppButton(
          label: 'Try again',
          variant: AppButtonVariant.secondary,
          fullWidth: true,
          onPressed: () => unawaited(_load()),
        ),
      ]);
    }
    if (p == null) {
      return Semantics(liveRegion: true, child: const _Column([_Body('Loading friends…')]));
    }
    if (!p.ageConfirmed) {
      return _Column([
        const _Title('Before you add friends'),
        const _Body('You must be 13 or older to use friends.'),
        const SizedBox(height: Gap.x4),
        Material(
          type: MaterialType.transparency,
          child: CheckboxListTile(
            value: _checked,
            onChanged: _busy ? null : (v) => setState(() => _checked = v ?? false),
            controlAffinity: ListTileControlAffinity.leading,
            contentPadding: EdgeInsets.zero,
            title: const Text('I am 13 or older', style: TextStyles.body),
          ),
        ),
        ErrorLine(_error),
        AppButton(label: 'Continue', fullWidth: true, loading: _busy, onPressed: _checked ? _confirmAge : null),
      ]);
    }
    final name = p.username;
    if (name == null) {
      return _Column([
        const _Title('Choose a username'),
        const _Body('Friends use this name to find you.'),
        const SizedBox(height: Gap.x6),
        AppTextField(
          label: 'Username',
          controller: _name,
          helperText: '3 to 30 characters: a-z, 0-9 and _',
          keyboardType: TextInputType.visiblePassword, // no autocorrect or capitals
          textInputAction: TextInputAction.done,
          inputFormatters: [
            TextInputFormatter.withFunction((_, v) => v.copyWith(text: v.text.toLowerCase())),
            LengthLimitingTextInputFormatter(30),
          ],
          onChanged: (_) => setState(() => _error = null),
          onSubmitted: (_) => _saveName(),
        ),
        ErrorLine(_error),
        AppButton(label: 'Save username', fullWidth: true, loading: _busy, onPressed: _name.text.isEmpty ? null : _saveName),
      ]);
    }
    return _Column([
      const _Title('Your username'),
      Semantics(
        container: true,
        child: Text('@$name', semanticsLabel: 'Your username: $name', style: TextStyles.pageTitle),
      ),
      const SizedBox(height: Gap.x2),
      AppButton(
        label: 'My QR code',
        icon: Ph.qrCode,
        variant: AppButtonVariant.secondary,
        fullWidth: true,
        onPressed: () => unawaited(showMyQr(context, name)),
      ),
      widget.list(() => unawaited(_load())),
      const SizedBox(height: Gap.x6),
      const _Title('What friends see'),
      SwitchRow(
        value: p.hideMap,
        onChanged: (v) => unawaited(_setHides(map: v)),
        title: 'Hide my map',
        subtitle: 'Friends do not see your countries.',
      ),
      const SizedBox(height: Gap.x2),
      SwitchRow(
        value: p.hideSummits,
        onChanged: (v) => unawaited(_setHides(summits: v)),
        title: 'Hide my summits',
        subtitle: 'Friends do not see your summits or peak wishlist.',
      ),
      if (_hidesError != null) ErrorLine(_hidesError),
    ]);
  }
}

const _suspendedText = 'Your account is suspended. Contact $supportEmail.';

/// Requests, the add form, sent requests and friends. Reloads on open, on app resume and after each action.
class _Friends extends StatefulWidget {
  const _Friends({
    required this.account,
    required this.remote,
    required this.repo,
    required this.peaks,
    required this.countryNames,
    required this.photos,
    required this.badge,
    required this.onProfileStale,
  });
  final PlacesRepository repo;
  final PeaksRepository peaks;
  final Map<String, String> countryNames;
  final PhotoStore? photos;
  final SyncController account;
  final FriendsRemote remote;
  final ValueNotifier<int> badge;

  /// The server says the age check or the username is missing.
  final VoidCallback onProfileStale;

  @override
  State<_Friends> createState() => _FriendsState();
}

class _FriendsState extends State<_Friends> {
  late final String? _uid = widget.account.userId;
  late final AppLifecycleListener _lifecycle;
  final _name = TextEditingController();
  List<FriendEntry>? _list;
  List<BlockedUser> _blocked = const [];
  bool _failed = false, _shown = true;
  int _loads = 0;

  /// The one action that runs: user id ('' for send) and button label. Other taps are ignored.
  (String, String)? _busy;

  /// Text under the add field, and whether it is a success.
  (String, bool)? _status;

  /// User id and text of a failed row action.
  (String, String)? _rowError;

  /// False once this user's view is gone: late results are dropped.
  bool get _current => mounted && widget.account.userId == _uid;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: () => unawaited(_reload()));
    unawaited(_reload());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // The shell keeps this tab alive: reload when the user opens it again.
    final shown = Visibility.of(context);
    if (shown && !_shown) unawaited(_reload());
    _shown = shown;
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _name.dispose();
    super.dispose();
  }

  /// Keeps the old list while it loads. Only the newest call counts.
  Future<void> _reload() async {
    final load = ++_loads;
    try {
      final list = await widget.remote.list();
      if (!_current || load != _loads) return;
      final blocked = await widget.remote.blocked();
      if (!_current || load != _loads) return;
      setState(() {
        _list = list;
        _blocked = blocked;
        _failed = false;
      });
      widget.badge.value = list.where((e) => e.state == FriendState.incoming).length;
    } catch (e) {
      debugPrint('Friend list: ${safeError(e)}');
      if (_current && load == _loads) setState(() => _failed = true);
    }
  }

  Future<void> _openProfile(FriendEntry e) async {
    if (_busy != null) return;
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => FriendProfileView(
        userId: e.userId,
        username: e.username,
        account: widget.account,
        remote: widget.remote,
        peaks: widget.peaks,
        countryNames: widget.countryNames,
        photos: widget.photos,
        onCompare: _openCompare,
      ),
    ));
    if (_current) await _reload();
  }

  void _openCompare(FriendProfile them, String who) {
    unawaited(Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => FriendCompareScreen(
        name: who,
        them: them,
        account: widget.account,
        repo: widget.repo,
        peaks: widget.peaks,
        countryNames: widget.countryNames,
      ),
    )));
  }

  Future<void> _send() async {
    final name = _name.text;
    if (name.isEmpty || _busy != null) return;
    setState(() {
      _busy = ('', 'send');
      _status = null;
    });
    try {
      final state = await widget.remote.send(name);
      if (!_current) return;
      if (_name.text == name) _name.clear();
      setState(() => _status =
          (state == FriendState.friend ? 'You and @$name are friends.' : 'Request sent to @$name.', true));
      await _reload();
    } catch (e) {
      debugPrint('Friend request: ${safeError(e)}');
      if (!_current) return;
      final text = switch (e) {
        FriendRequestException(error: FriendRequestError.notFound) => 'No user has that username.',
        FriendRequestException(error: FriendRequestError.self) => 'That is your own username.',
        FriendRequestException(error: FriendRequestError.limit) =>
          'You reached 20 requests in 24 hours. Try again later.',
        FriendRequestException(error: FriendRequestError.suspended) => _suspendedText,
        FriendRequestException() => null,
        _ => failText(e),
      };
      if (text == null) return widget.onProfileStale();
      setState(() => _status = (text, false));
    }
    if (mounted) setState(() => _busy = null);
  }

  /// Scan, confirm, then the same [_send] as a typed username.
  Future<void> _scan() async {
    if (_busy != null) return;
    final name = await Navigator.of(context).push(MaterialPageRoute<String>(builder: (_) => const ScanQrScreen()));
    if (name == null || !mounted || !_current) return;
    final ok = await showGlassDialog<bool>(
      context,
      builder: (ctx) => GlassDialog(
        title: 'Send request to @$name?',
        body: 'They must accept before you are friends.',
        actions: [
          AppButton(
            label: 'Cancel',
            variant: AppButtonVariant.secondary,
            fullWidth: true,
            autofocus: true,
            onPressed: () => Navigator.of(ctx).pop(false),
          ),
          AppButton(label: 'Send request', fullWidth: true, onPressed: () => Navigator.of(ctx).pop(true)),
        ],
      ),
    );
    if (ok != true || !_current) return;
    _name.text = name;
    await _send();
  }

  /// [done] is the success line under the add field.
  Future<void> _act(String userId, String label, Future<void> Function(String id) call, {String? done}) async {
    if (_busy != null) return;
    setState(() {
      _busy = (userId, label);
      _rowError = null;
      _status = null;
    });
    try {
      await call(userId);
      if (done != null && _current) setState(() => _status = (done, true));
    } catch (e) {
      final suspended = e is FriendRequestException && e.error == FriendRequestError.suspended;
      // Any other FriendRequestException here means the request is gone: only reload.
      if (suspended || e is! FriendRequestException) {
        debugPrint('Friend action: ${safeError(e)}');
        if (!_current) return;
        setState(() {
          _rowError = (userId, suspended ? _suspendedText : failText(e));
          _busy = null;
        });
        return;
      }
    }
    if (!_current) return;
    await _reload();
    if (mounted) setState(() => _busy = null);
  }

  /// More button: sheet (Block or Report), then the matching dialog.
  Future<void> _more(FriendEntry entry) async {
    if (_busy != null) return;
    final name = '@${entry.username}';
    final report = await showGlassSheet<bool>(
      context,
      title: name,
      builder: (ctx) => SingleChildScrollView(
        child: Column(
          children: [
            ListRow(
              icon: Ph.lock,
              title: 'Block $name',
              subtitle: 'You will not see each other.',
              onTap: () => Navigator.of(ctx).pop(false),
            ),
            ListRow(
              icon: Ph.flag,
              title: 'Report $name',
              subtitle: 'Report and block this user.',
              onTap: () => Navigator.of(ctx).pop(true),
            ),
          ],
        ),
      ),
    );
    if (report == null || !_current) return;
    await (report ? _report(entry) : _confirmBlock(entry));
  }

  Future<void> _confirmBlock(FriendEntry entry) async {
    final ok = await showGlassDialog<bool>(
      context,
      builder: (ctx) => GlassDialog(
        title: 'Block @${entry.username}?',
        body: 'You will not see each other or send requests. You are no longer friends. '
            'Unblock does not restore the friendship.',
        actions: [
          AppButton(
            label: 'Cancel',
            variant: AppButtonVariant.secondary,
            fullWidth: true,
            autofocus: true,
            onPressed: () => Navigator.of(ctx).pop(false),
          ),
          AppButton(
            label: 'Block',
            icon: Ph.lock,
            variant: AppButtonVariant.destructive,
            fullWidth: true,
            onPressed: () => Navigator.of(ctx).pop(true),
          ),
        ],
      ),
    );
    if (ok == true && _current) {
      await _act(entry.userId, 'Block', widget.remote.block, done: 'Blocked @${entry.username}.');
    }
  }

  Future<void> _report(FriendEntry entry) async {
    final sent = await showGlassDialog<bool>(
      context,
      builder: (_) => ReportDialog(
        title: 'Report @${entry.username}',
        body: 'This user is also blocked.',
        action: 'Report and block',
        notFound: 'No user has that username.',
        send: (reason, note) async {
          // An account switch with the dialog open reports nothing.
          if (_current) await widget.remote.report(entry.userId, reason, note: note);
        },
      ),
    );
    if (sent != true || !_current) return;
    setState(() => _status = ('Report sent. @${entry.username} is blocked.', true));
    await _reload();
  }

  Future<void> _confirmRemove(FriendEntry entry) async {
    if (_busy != null) return;
    final ok = await showGlassDialog<bool>(
      context,
      builder: (ctx) => GlassDialog(
        title: 'Remove @${entry.username}?',
        body: 'Remove cuts access at once. To be friends again, send a new request.',
        actions: [
          AppButton(
            label: 'Cancel',
            variant: AppButtonVariant.secondary,
            fullWidth: true,
            autofocus: true,
            onPressed: () => Navigator.of(ctx).pop(false),
          ),
          AppButton(
            label: 'Remove',
            icon: Ph.trash,
            variant: AppButtonVariant.destructive,
            fullWidth: true,
            onPressed: () => Navigator.of(ctx).pop(true),
          ),
        ],
      ),
    );
    if (ok == true && _current) await _act(entry.userId, 'Remove', widget.remote.remove);
  }

  Widget _moreButton(FriendEntry e) {
    if (_busy == (e.userId, 'Block')) {
      return SizedBox.square(
        dimension: Gap.tap,
        child: Center(
          child: MediaQuery.disableAnimationsOf(context)
              ? Icon(Ph.hourglass, size: IconSize.md, color: Palette.ink2, semanticLabel: 'Blocking @${e.username}')
              : SizedBox.square(
                  dimension: IconSize.md,
                  child: CircularProgressIndicator(
                      strokeWidth: Line.icon, color: Palette.ink2, semanticsLabel: 'Blocking @${e.username}'),
                ),
        ),
      );
    }
    return Press(
      key: Key('friend-more-${e.userId}'),
      onTap: () => unawaited(_more(e)),
      radius: Corners.full,
      label: 'More options for @${e.username}',
      child: SizedBox.square(
        dimension: Gap.tap,
        child: Icon(Ph.dotsThree, size: IconSize.scaled(context, IconSize.lg, max: 1.3), color: Palette.ink2),
      ),
    );
  }

  /// Large text: side buttons squeeze the name, so they go below it.
  bool get _stacked => MediaQuery.textScalerOf(context).scale(1) > 1.3;

  Widget _blockedRow(BlockedUser b) {
    final name = b.username == null ? 'User without a username' : '@${b.username}';
    final done = b.username == null ? 'Unblocked.' : 'Unblocked $name.';
    final error = _rowError;
    final text = Text(name, style: TextStyles.body);
    final unblock = AppButton(
      label: 'Unblock',
      semanticsLabel: b.username == null ? 'Unblock user without a username' : 'Unblock $name',
      variant: AppButtonVariant.text,
      loading: _busy == (b.userId, 'Unblock'),
      onPressed: () => unawaited(_act(b.userId, 'Unblock', widget.remote.unblock, done: done)),
    );
    return Column(
      key: ValueKey('blocked-${b.userId}'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_stacked) ...[
          text,
          Align(alignment: Alignment.centerRight, child: unblock),
        ] else
          Row(children: [Expanded(child: text), unblock]),
        if (error != null && error.$1 == b.userId) ErrorLine(error.$2),
        const SizedBox(height: Gap.x2),
      ],
    );
  }

  Widget _button(FriendEntry e, String label, VoidCallback onPressed,
          [AppButtonVariant variant = AppButtonVariant.text]) =>
      AppButton(
        label: label,
        semanticsLabel: '$label @${e.username}',
        variant: variant,
        loading: _busy == (e.userId, label),
        onPressed: onPressed,
      );

  Widget _row(FriendEntry e) {
    final text = Text('@${e.username}', style: TextStyles.body);
    final name = e.state != FriendState.friend
        ? text
        : Align(
            alignment: Alignment.centerLeft,
            child: Press(
              key: Key('friend-open-${e.userId}'),
              onTap: () => unawaited(_openProfile(e)),
              radius: Corners.sm,
              label: 'View profile of @${e.username}',
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: Gap.tap),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(child: text),
                    const SizedBox(width: Gap.x1),
                    Icon(Ph.caretRight, size: IconSize.scaled(context, IconSize.sm), color: Palette.ink3),
                  ],
                ),
              ),
            ),
          );
    final error = _rowError;
    final incoming = e.state == FriendState.incoming;
    final buttons = [
      if (incoming) ...[
        _button(e, 'Decline', () => unawaited(_act(e.userId, 'Decline', widget.remote.remove))),
        _button(e, 'Accept', () => unawaited(_act(e.userId, 'Accept', widget.remote.accept)),
            AppButtonVariant.secondary),
      ] else if (e.state == FriendState.outgoing)
        _button(e, 'Cancel', () => unawaited(_act(e.userId, 'Cancel', widget.remote.remove)))
      else
        _button(e, 'Remove', () => unawaited(_confirmRemove(e))),
    ];
    return Column(
      key: ValueKey(e.userId),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (incoming || _stacked) ...[
          Row(children: [Expanded(child: name), _moreButton(e)]),
          const SizedBox(height: Gap.x1),
          Align(
            alignment: Alignment.centerRight,
            child: Wrap(spacing: Gap.x2, runSpacing: Gap.x2, alignment: WrapAlignment.end, children: buttons),
          ),
        ] else
          Row(children: [Expanded(child: name), ...buttons, _moreButton(e)]),
        if (error != null && error.$1 == e.userId) ErrorLine(error.$2),
        const SizedBox(height: Gap.x2),
      ],
    );
  }

  static const _header = Padding(padding: EdgeInsets.only(top: Gap.x6));

  @override
  Widget build(BuildContext context) {
    final list = _list;
    List<FriendEntry> of(FriendState s) => [...?list?.where((e) => e.state == s)];
    final incoming = of(FriendState.incoming), sent = of(FriendState.outgoing), friends = of(FriendState.friend);
    final status = _status;
    return _Column([
      if (incoming.isNotEmpty) ...[
        _header,
        _Title('Requests (${incoming.length})'),
        for (final e in incoming) _row(e),
      ],
      _header,
      const _Title('Add a friend'),
      AppTextField(
        label: 'Username',
        controller: _name,
        keyboardType: TextInputType.visiblePassword, // no autocorrect or capitals
        textInputAction: TextInputAction.send,
        inputFormatters: [
          FilteringTextInputFormatter.deny('@'),
          TextInputFormatter.withFunction((_, v) => v.copyWith(text: v.text.toLowerCase())),
          LengthLimitingTextInputFormatter(30),
        ],
        onChanged: (_) => setState(() => _status = null),
        onSubmitted: (_) => unawaited(_send()),
      ),
      if (status != null && status.$2) _Success(status.$1) else ErrorLine(status?.$1),
      AppButton(
        label: 'Send request',
        fullWidth: true,
        loading: _busy == ('', 'send'),
        onPressed: _name.text.isEmpty ? null : () => unawaited(_send()),
      ),
      const SizedBox(height: Gap.x2),
      AppButton(
        label: 'Scan QR code',
        icon: Ph.camera,
        variant: AppButtonVariant.secondary,
        fullWidth: true,
        onPressed: _busy == null ? () => unawaited(_scan()) : null,
      ),
      if (sent.isNotEmpty) ...[
        _header,
        _Title('Sent (${sent.length})'),
        for (final e in sent) _row(e),
      ],
      if (_failed) ...[
        _header,
        Semantics(
          liveRegion: true,
          child: const _Body('Friend list did not load. Check the internet and try again.'),
        ),
        const SizedBox(height: Gap.x4),
        AppButton(
          label: 'Try again',
          variant: AppButtonVariant.secondary,
          fullWidth: true,
          onPressed: () {
            setState(() => _failed = false);
            unawaited(_reload());
          },
        ),
      ],
      if (list != null) ...[
        _header,
        _Title('Friends (${friends.length})'),
        AppButton(
          label: 'Leaderboard',
          icon: _stacked ? null : Ph.trophy,
          variant: AppButtonVariant.secondary,
          fullWidth: true,
          onPressed: () => unawaited(Navigator.of(context).push(MaterialPageRoute<void>(
            builder: (_) => FriendLeaderboardView(account: widget.account, remote: widget.remote),
          ))),
        ),
        const SizedBox(height: Gap.x4),
        if (friends.isEmpty) const _Body('No friends yet. Add one by username.'),
        for (final e in friends) _row(e),
      ] else if (!_failed) ...[
        _header,
        Semantics(liveRegion: true, child: const _Body('Loading friend list…')),
      ],
      if (_blocked.isNotEmpty) ...[
        _header,
        _Title('Blocked (${_blocked.length})'),
        for (final b in _blocked) _blockedRow(b),
      ],
    ]);
  }
}

class _Success extends StatelessWidget {
  const _Success(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
        liveRegion: true,
        container: true,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: Gap.x4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ExcludeSemantics(
                child: Icon(Ph.checkCircle, size: IconSize.scaled(context, IconSize.md), color: Palette.ink),
              ),
              const SizedBox(width: Gap.x2),
              Expanded(child: Text(text, style: TextStyles.body)),
            ],
          ),
        ),
      );
}
