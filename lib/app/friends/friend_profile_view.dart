// T-048 one friend's countries, summits and peak wishlist. Online only: fetched on each open, kept in State only.
import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../data/data.dart';
import '../../design/design.dart';
import '../../photos/photo_gallery.dart';
import '../../photos/photo_store.dart';
import '../../social/friends_remote.dart';
import '../account/sync_controller.dart';
import '../mountains/mountains_tab_view.dart' show fmtInt;
import '../safe_error.dart';
import 'friend_photos_card.dart';
import 'report_dialog.dart';

class FriendProfileView extends StatefulWidget {
  const FriendProfileView({
    super.key,
    required this.userId,
    required this.username,
    required this.account,
    required this.remote,
    required this.peaks,
    required this.countryNames,
    this.photos,
    this.onCompare,
  });

  /// The friend, and the name from the friend list (title until the profile loads).
  final String userId, username;
  final SyncController account;
  final FriendsRemote remote;
  final PeaksRepository peaks;
  final Map<String, String> countryNames;

  /// null = no photo card.
  final PhotoStore? photos;

  /// Opens the comparison (T-049). [who] = "@name". null = no button.
  final void Function(FriendProfile profile, String who)? onCompare;

  @override
  State<FriendProfileView> createState() => _FriendProfileViewState();
}

class _FriendProfileViewState extends State<FriendProfileView> {
  String? _viewer;
  FriendProfile? _profile;
  Map<String, Peak> _peaks = const {};
  bool _notFound = false, _failed = false, _gone = false, _viewing = false;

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

  /// Another account must not see this profile: drop the screen and any late result.
  void _onAccount() {
    if (_gone || widget.account.userId == _viewer) return;
    _gone = true;
    final route = ModalRoute.of(context);
    if (route == null) return;
    final nav = Navigator.of(context);
    // The photo viewer and its report dialog are above this screen: close them too.
    if (_viewing) nav.popUntil((r) => r == route);
    nav.removeRoute(route);
  }

  Future<void> _openPhoto(Photo photo) async {
    _viewing = true;
    await showPhotoViewer(context, store: widget.photos!, photo: photo, onReport: (c) => _reportPhoto(c, photo.id));
    _viewing = false;
  }

  Future<bool> _reportPhoto(BuildContext viewer, String photoId) async {
    final sent = await showGlassDialog<bool>(
      viewer,
      builder: (_) => ReportDialog(
        title: 'Report photo',
        body: 'We check the report. This user is not blocked.',
        action: 'Report',
        notFound: 'This photo is not available.',
        send: (reason, note) async {
          // An account switch reports nothing.
          if (widget.account.userId == _viewer) await widget.remote.reportPhoto(photoId, reason, note: note);
        },
      ),
    );
    return sent == true;
  }

  Future<void> _load() async {
    setState(() {
      _profile = null;
      _notFound = _failed = false;
    });
    try {
      final p = await widget.remote.profile(widget.userId);
      final peaks = await widget.peaks.peaksByIds([...{...?p.summits, ...?p.wishlist}]);
      if (!mounted || _gone) return;
      setState(() {
        _peaks = {for (final k in peaks) k.id: k};
        _profile = p;
      });
    } catch (e) {
      debugPrint('Friend profile: ${safeError(e)}');
      if (!mounted || _gone) return;
      setState(() {
        if (e is FriendRequestException && e.error == FriendRequestError.notFound) {
          _notFound = true;
        } else {
          _failed = true;
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = _profile;
    final name = p == null ? widget.username : p.username;
    return AppScaffold(
      title: name == null ? 'Friend' : '@$name',
      backLabel: 'Back to friends',
      body: p != null
          ? _content(p, name == null ? 'This friend' : '@$name')
          : GlassCard(
              child: _notFound
                  ? _message(Ph.users, 'Profile not available', 'You cannot see this profile.', 'Back to friends',
                      () => unawaited(Navigator.maybePop(context)))
                  : _failed
                      ? _message(Ph.cloudSlash, 'Profile did not load', 'Check the internet and try again.',
                          'Try again', () => unawaited(_load()))
                      : Semantics(
                          liveRegion: true,
                          child: SizedBox(width: double.infinity, child: _body('Loading profile…')),
                        ),
            ),
    );
  }

  Widget _message(IconData icon, String title, String text, String button, VoidCallback onPressed) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Icon(icon, size: IconSize.scaled(context, IconSize.lg), color: Palette.ink2),
          const SizedBox(height: Gap.x4),
          _title(title),
          _body(text),
          const SizedBox(height: Gap.x6),
          AppButton(label: button, variant: AppButtonVariant.secondary, fullWidth: true, onPressed: onPressed),
        ],
      );

  Widget _title(String text) => Padding(
        padding: const EdgeInsets.only(bottom: Gap.x4),
        child: Semantics(header: true, container: true, child: Text(text, style: TextStyles.headline)),
      );

  Widget _body(String text) => Text(text, style: TextStyles.body.copyWith(color: Palette.ink2));

  Widget _card(String title, List<Widget> children) => GlassCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [_title(title), ...children]),
      );

  Widget _hidden(String text) => HiddenNote(text);

  Widget _content(FriendProfile p, String who) {
    final countries = p.countries, summits = p.summits;
    // Hidden summits hide the wishlist too.
    final wishlist = summits == null ? null : p.wishlist;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.onCompare != null) ...[
          AppButton(
            label: 'Compare',
            fullWidth: true,
            onPressed: () => widget.onCompare!(p, who),
          ),
          const SizedBox(height: Gap.x3),
        ],
        _card('Countries', [
          if (countries == null)
            _hidden('$who hides their map.')
          else if (countries.isEmpty)
            _body('$who has not marked any countries yet.')
          else
            for (final (status, word) in const [
              (PlaceStatus.been, 'Been'),
              (PlaceStatus.lived, 'Lived'),
              (PlaceStatus.wishlist, 'Wishlist'),
            ])
              ..._group(status, word, countries),
        ]),
        const SizedBox(height: Gap.x3),
        _card('Summits', [
          if (summits == null)
            _hidden('$who hides their summits and peak wishlist.')
          else if (summits.isEmpty)
            _body('$who has not logged any summits yet.')
          else
            ..._summits(summits),
        ]),
        if (wishlist != null) ...[
          const SizedBox(height: Gap.x3),
          _card('Peak wishlist (${wishlist.length})', [
            if (wishlist.isEmpty) _body('No peaks on the wishlist yet.') else ...peakRows(wishlist, _peaks),
          ]),
        ],
        if (widget.photos case final store?) ...[
          const SizedBox(height: Gap.x3),
          FriendPhotosCard(
            store: store,
            userId: widget.userId,
            who: who,
            peaks: widget.peaks,
            countryNames: widget.countryNames,
            onOpen: _openPhoto,
          ),
        ],
      ],
    );
  }

  List<Widget> _group(PlaceStatus status, String word, Map<String, PlaceStatus> countries) {
    final names = [
      for (final e in countries.entries)
        if (e.value == status) widget.countryNames[e.key] ?? e.key,
    ]..sort();
    final style = StatusStyle.of(StatusKind.values.byName(status.name));
    return [
      Semantics(
        container: true,
        label: '$word, ${names.length} ${names.length == 1 ? 'country' : 'countries'}',
        excludeSemantics: true,
        child: Row(
          children: [
            Icon(style.icon, size: IconSize.scaled(context, IconSize.md), color: style.color0),
            const SizedBox(width: Gap.x2),
            Expanded(child: Text(word, style: TextStyles.body)),
            Text('${names.length}', style: TextStyles.numeralMd, textScaler: TextStyles.capped(context)),
          ],
        ),
      ),
      const SizedBox(height: Gap.x1),
      _body(names.isEmpty ? 'None yet.' : names.join(', ')),
      const SizedBox(height: Gap.x4),
    ];
  }

  List<Peak> _known(List<String> ids) => knownPeaks(ids, _peaks);

  List<Widget> _summits(List<String> ids) {
    final top = _known(ids).firstOrNull;
    final count = NumeralBlock(label: 'Summits', head: '${ids.length}', tail: '', style: TextStyles.numeralLg);
    final highest = top == null
        ? null
        : NumeralBlock(
            label: 'Highest',
            head: fmtInt(top.height),
            tail: ' m',
            caption: top.name,
            style: TextStyles.numeralLg,
          );
    return [
      if (highest == null)
        count
      else if (MediaQuery.textScalerOf(context).scale(1) > 1.3) ...[
        count,
        const SizedBox(height: Gap.x4),
        highest,
      ] else
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [Expanded(child: count), Expanded(child: highest)],
        ),
      const SizedBox(height: Gap.x4),
      ...peakRows(ids, _peaks),
    ];
  }
}

/// "They hide this" line: eye-slash icon plus text.
class HiddenNote extends StatelessWidget {
  const HiddenNote(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(
            child: Icon(Ph.eyeSlash, size: IconSize.scaled(context, IconSize.md), color: Palette.ink2),
          ),
          const SizedBox(width: Gap.x2),
          Expanded(child: Text(text, style: TextStyles.body.copyWith(color: Palette.ink2))),
        ],
      );
}

/// Known peaks of [ids], highest first.
List<Peak> knownPeaks(Iterable<String> ids, Map<String, Peak> peaks) =>
    [for (final id in ids) ?peaks[id]]..sort((a, b) => b.height.compareTo(a.height));

/// One row per known peak, then one line that counts the unknown ids.
List<Widget> peakRows(List<String> ids, Map<String, Peak> peaks) {
  final known = knownPeaks(ids, peaks);
  final unknown = ids.length - known.length;
  return [
    for (final k in known)
      Semantics(
        container: true,
        label: '${k.name}, ${fmtInt(k.height)} metres',
        excludeSemantics: true,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: Gap.x1),
          child: Row(
            children: [
              Expanded(child: Text(k.name, style: TextStyles.body)),
              const SizedBox(width: Gap.x2),
              Text('${fmtInt(k.height)} m', style: TextStyles.bodySm),
            ],
          ),
        ),
      ),
    if (unknown > 0)
      Text(
        unknown == 1 ? '1 peak is not in this version of Jathra.' : '$unknown peaks are not in this version of Jathra.',
        style: TextStyles.body.copyWith(color: Palette.ink2),
      ),
  ];
}
