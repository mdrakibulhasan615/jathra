// T-052 self and friends ranked by countries or summits. Online only: fetched on each open, kept in State only.
import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../design/design.dart';
import '../../social/friends_remote.dart';
import '../account/sync_controller.dart';
import '../safe_error.dart';
import '../support.dart';
import 'friend_profile_view.dart' show HiddenNote;

class FriendLeaderboardView extends StatefulWidget {
  const FriendLeaderboardView({super.key, required this.account, required this.remote});
  final SyncController account;
  final FriendsRemote remote;

  @override
  State<FriendLeaderboardView> createState() => _FriendLeaderboardViewState();
}

class _FriendLeaderboardViewState extends State<FriendLeaderboardView> {
  String? _viewer;
  List<LeaderEntry>? _rows;
  bool _summits = false, _failed = false, _gone = false;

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

  /// Another account must not see this list: drop the screen and any late result.
  void _onAccount() {
    if (_gone || widget.account.userId == _viewer) return;
    _gone = true;
    final route = ModalRoute.of(context);
    if (route != null) Navigator.of(context).removeRoute(route);
  }

  Future<void> _load() async {
    setState(() => _failed = false);
    try {
      final rows = await widget.remote.leaderboard();
      if (!mounted || _gone) return;
      setState(() => _rows = rows);
    } catch (e) {
      debugPrint('Leaderboard: ${safeError(e)}');
      if (!mounted || _gone) return;
      setState(() => _failed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final rows = _rows;
    return AppScaffold(
      title: 'Leaderboard',
      backLabel: 'Back to friends',
      body: rows == null
          ? GlassCard(
              child: _failed
                  ? _error()
                  : Semantics(
                      liveRegion: true,
                      child: SizedBox(width: double.infinity, child: _body('Loading leaderboard…')),
                    ),
            )
          : rows.isEmpty
              ? GlassCard(
                  child: SizedBox(
                    width: double.infinity,
                    child: _body('Your account is suspended. Contact $supportEmail.'),
                  ),
                )
              : _content(rows),
    );
  }

  Widget _body(String text) => Text(text, style: TextStyles.body.copyWith(color: Palette.ink2));

  Widget _error() => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Icon(Ph.cloudSlash, size: IconSize.scaled(context, IconSize.lg), color: Palette.ink2),
          const SizedBox(height: Gap.x4),
          Padding(
            padding: const EdgeInsets.only(bottom: Gap.x4),
            child: Semantics(
              header: true,
              container: true,
              child: const Text('Leaderboard did not load', style: TextStyles.headline),
            ),
          ),
          _body('Check the internet and try again.'),
          const SizedBox(height: Gap.x6),
          AppButton(
            label: 'Try again',
            variant: AppButtonVariant.secondary,
            fullWidth: true,
            onPressed: () => unawaited(_load()),
          ),
        ],
      );

  Widget _content(List<LeaderEntry> rows) {
    int? value(LeaderEntry e) => _summits ? e.summits : e.countries;
    final ranked = [
      for (final e in rows)
        if (value(e) != null) e,
    ]..sort((a, b) {
        final c = value(b)!.compareTo(value(a)!);
        return c != 0 ? c : a.username.compareTo(b.username);
      });
    final hidden = rows.length - ranked.length;
    final what = _summits ? 'summits' : 'map';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.center,
          spacing: Gap.x2,
          children: [
            for (final (summits, word) in const [(false, 'Countries'), (true, 'Summits')])
              PillChip(label: word, selected: _summits == summits, onTap: () => setState(() => _summits = summits)),
          ],
        ),
        const SizedBox(height: Gap.x3),
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: Gap.x4),
                child: Semantics(
                  header: true,
                  container: true,
                  child: Text(_summits ? 'Summits climbed' : 'Countries visited', style: TextStyles.headline),
                ),
              ),
              for (final e in ranked)
                _row(
                  e,
                  value(e)!,
                  // Competition rank: 1, 2, 2, 4.
                  rank: 1 + ranked.where((o) => value(o)! > value(e)!).length,
                  tied: ranked.where((o) => value(o) == value(e)).length > 1,
                ),
              if (hidden > 0) ...[
                const SizedBox(height: Gap.x4),
                HiddenNote(hidden == 1 ? '1 friend hides their $what.' : '$hidden friends hide their $what.'),
              ],
              if (rows.length == 1) ...[
                const SizedBox(height: Gap.x4),
                _body('No friends to compare yet. Add a friend by username.'),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _row(LeaderEntry e, int value, {required int rank, required bool tied}) {
    final own = e.userId == _viewer;
    final (one, many) = _summits ? ('summit', 'summits') : ('country', 'countries');
    final count = '$value ${value == 1 ? one : many}';
    final large = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    final capped = TextStyles.capped(context);
    final name = Text(own ? '@${e.username} (You)' : '@${e.username}', style: TextStyles.body);
    return Semantics(
      key: ValueKey(e.userId),
      container: true,
      excludeSemantics: true,
      label: ['Rank $rank', if (tied) 'tied', if (own) 'you', '@${e.username}', count].join(', '),
      child: Container(
        constraints: const BoxConstraints(minHeight: Gap.x14),
        padding: const EdgeInsets.symmetric(horizontal: Gap.x2),
        decoration: own
            ? BoxDecoration(
                color: Palette.fillActive,
                border: Border.all(color: Palette.rimStrong),
                borderRadius: BorderRadius.circular(Corners.sm),
              )
            : null,
        child: Row(
          children: [
            ConstrainedBox(
              constraints: BoxConstraints(minWidth: capped.scale(Gap.x10)),
              child: Text('$rank', style: TextStyles.numeralMd, textScaler: capped),
            ),
            const SizedBox(width: Gap.x2),
            Expanded(
              child: large
                  ? Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [name, Text(count, style: TextStyles.bodySm)],
                    )
                  : name,
            ),
            if (!large) ...[
              const SizedBox(width: Gap.x2),
              Text('$value', style: TextStyles.numeralMd, textScaler: capped),
            ],
          ],
        ),
      ),
    );
  }
}
