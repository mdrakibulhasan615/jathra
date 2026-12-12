import 'dart:math' as math;

import 'package:flutter/semantics.dart' show OrdinalSortKey;
import 'package:material_ui/material_ui.dart';

import '../app/safe_error.dart';
import '../design/design.dart';
import 'photo_store.dart';

/// Runs the whole add pipeline for [placeId] (picker, limit check, codec, store.add).
/// Returns false when the user cancels the picker. Throws the errors in photo_store.dart.
typedef PhotoAdder = Future<bool> Function(String placeId);

/// User message for an add, load or delete error.
String photoErrorMessage(Object e) => switch (e) {
  PhotoLimitReached(kind: PhotoLimitKind.total, :final limit) => 'You have reached your photo limit ($limit).',
  PhotoLimitReached(:final limit) => 'This place has the max photos ($limit).',
  PhotoTooLarge() => 'This photo is too large, also after compression.',
  PhotoUnreadable() => 'This file type is not supported. Pick a JPEG, PNG or HEIC photo.',
  PhotoOffline() => 'No connection. Try again when you are online.',
  _ => 'Upload failed. Try again.',
};

/// Photos section of the country sheet: label + "+" button row, fanned card carousel, inline message.
/// [store] null = guest or signed out: one "Sign in to add photos" line, no fan.
class PhotoGallery extends StatefulWidget {
  const PhotoGallery({super.key, required this.placeId, required this.store, required this.onAdd});

  final String placeId;
  final PhotoStore? store;
  final PhotoAdder onAdd;

  @override
  State<PhotoGallery> createState() => _PhotoGalleryState();
}

class _PhotoGalleryState extends State<PhotoGallery> with TickerProviderStateMixin {
  List<Photo>? _photos; // null = loading
  Map<String, String> _thumbs = const {};
  bool _loadFailed = false, _adding = false;
  final _deleting = <String>{};
  String? _message;

  // Deck: _pos = fractional centre index; _open = 0 collapsed .. 1 expanded (overshoots with the jiggle).
  late final _pos = AnimationController.unbounded(vsync: this);
  late final _open = AnimationController.unbounded(vsync: this);
  bool _expanded = false;
  // Expanded (and while flying back) the deck lives in an overlay above the sheet, pinned to the box.
  final _portal = OverlayPortalController();
  final _link = LayerLink();
  _FanGeometry? _geo; // from the last layout of the box
  double _step = 1; // px per card while dragging

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _pos.dispose();
    _open.dispose();
    super.dispose();
  }

  /// New list: keep the centre in range; no photos = deck down at once.
  void _setPhotos(List<Photo> photos) {
    _photos = photos;
    _pos.value = _pos.value.clamp(0.0, math.max(0, photos.length - 1).toDouble());
    if (photos.isEmpty) {
      _expanded = false;
      _open.value = 0;
      if (_portal.isShowing) _portal.hide();
    }
  }

  Future<void> _load() async {
    final store = widget.store;
    if (store == null) return;
    setState(() => _loadFailed = false);
    try {
      final photos = await store.list(widget.placeId);
      final urls = photos.isEmpty ? const <String, String>{} : await store.signedUrls([for (final p in photos) p.thumbPath]);
      if (!mounted) return;
      setState(() {
        _setPhotos(photos);
        _thumbs = urls;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadFailed = true;
        _message = e is PhotoOffline ? photoErrorMessage(e) : 'Photos could not load.';
      });
    }
  }

  Future<void> _add() async {
    setState(() {
      _adding = true;
      _message = null;
    });
    try {
      if (await widget.onAdd(widget.placeId)) await _load();
    } catch (e) {
      if (mounted) setState(() => _message = photoErrorMessage(e));
    } finally {
      if (mounted) setState(() => _adding = false);
    }
  }

  Future<void> _delete(Photo p) async {
    if (!await confirmPhotoDelete(context)) return;
    setState(() {
      _deleting.add(p.id);
      _message = null;
    });
    try {
      await widget.store!.delete(p);
      if (mounted) setState(() => _setPhotos([...?_photos]..removeWhere((x) => x.id == p.id)));
    } catch (e) {
      if (mounted) setState(() => _message = e is PhotoOffline ? photoErrorMessage(e) : 'Delete failed. Try again.');
    } finally {
      if (mounted) setState(() => _deleting.remove(p.id));
    }
  }

  Future<void> _view(Photo p) async {
    final store = widget.store!;
    final del = await showPhotoViewer(
      context,
      store: store,
      photo: p,
      onVisibility: (v) async {
        await store.setVisibility(p, v);
        if (mounted) setState(() => _setPhotos([for (final x in _photos ?? const <Photo>[]) x.id == p.id ? x.withVisibility(v) : x]));
      },
    );
    if (del && mounted) await _delete(p);
  }

  void _goTo(int i) => _pos.animateTo(
    i.clamp(0, math.max(0, (_photos?.length ?? 1) - 1)).toDouble(),
    duration: Motion.of(context, Motion.fan),
    curve: Motion.fanCurve,
  );

  void _expand() {
    if (_expanded) return;
    setState(() => _expanded = true);
    _portal.show();
    _open.animateTo(1, duration: Motion.of(context, Motion.fan), curve: Motion.fanJiggle);
  }

  void _collapse() {
    if (!_expanded) return;
    setState(() => _expanded = false);
    _open.animateTo(0, duration: Motion.of(context, Motion.fan), curve: Motion.fanJiggle).whenComplete(() {
      if (mounted && !_expanded) setState(_portal.hide); // cards back in the box: clip takes over
    });
  }

  @override
  Widget build(BuildContext context) => OverlayPortal(
    controller: _portal,
    overlayChildBuilder: _floating,
    child: Semantics(container: true, child: _body(context)),
  );

  Widget _body(BuildContext context) {
    final photos = _photos;
    final count = photos == null ? '' : ' · ${photos.length}';
    final canAdd = widget.store != null && !_loadFailed && photos != null;
    final header = Padding(
      padding: const EdgeInsets.only(left: Gap.x4, right: Gap.x1, top: Gap.x1),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: Gap.tap),
        child: Row(
          children: [
            Expanded(
              child: Semantics(header: true, label: 'Photos', excludeSemantics: true, child: Text('PHOTOS$count', style: TextStyles.label)),
            ),
            if (canAdd) _AddTile(busy: _adding, onTap: _add),
          ],
        ),
      ),
    );
    final fan = widget.store != null && !_loadFailed && (photos == null || photos.isNotEmpty);
    final Widget panelBody = fan
        ? CompositedTransformTarget(
            link: _link,
            child: LayoutBuilder(
              builder: (context, c) {
                final g = _geo = _FanGeometry(c.maxWidth);
                _step = g.w * _FanGeometry.spreadOpen;
                // Out of the box (overlay showing): the box keeps its size, empty.
                return SizedBox(
                  height: g.deckClosed,
                  child: _portal.isShowing ? null : AnimatedBuilder(animation: _pos, builder: (context, _) => _deck(context, g, photos, 0)),
                );
              },
            ),
          )
        : Padding(
            padding: const EdgeInsets.fromLTRB(Gap.x4, 0, Gap.x4, Gap.x4),
            child: widget.store == null
                ? Row(
                    children: [
                      ExcludeSemantics(child: Icon(Ph.userCircle, size: IconSize.scaled(context, IconSize.md), color: Palette.ink2)),
                      const SizedBox(width: Gap.x2),
                      const Expanded(child: Text('Sign in to add photos', style: TextStyles.bodySm)),
                    ],
                  )
                : _loadFailed
                ? _retry()
                : const Text('No photos yet. Add one from your gallery.', style: TextStyles.bodySm),
          );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: Palette.fillHover,
            borderRadius: BorderRadius.circular(Corners.card),
            border: Border.all(color: Palette.rim, width: Line.hairline),
          ),
          // Collapsed deck: cut by the box (bottom half and sides hidden).
          child: ClipRRect(
            borderRadius: BorderRadius.circular(Corners.card),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              header,
              if (widget.store != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(Gap.x4, 0, Gap.x4, Gap.x2),
                  child: Row(children: [
                    ExcludeSemantics(child: Icon(Ph.lock, size: IconSize.scaled(context, IconSize.sm, max: 1.3), color: Palette.ink2)),
                    const SizedBox(width: Gap.x2),
                    Text('Private by default', style: TextStyles.bodySm.copyWith(color: Palette.ink2)),
                  ]),
                ),
              panelBody,
            ]),
          ),
        ),
        if (_message != null && !_loadFailed) ...[
          const SizedBox(height: Gap.x3),
          _MessageLine(_message!),
        ],
      ],
    );
  }

  /// Overlay while expanded: transparent full-screen barrier (tap = collapse, nothing under it fires),
  /// and the deck pinned to the box, rising [lift] and fanning wider with t. [_DeckClip] keeps the box
  /// bottom edge, so cards come up out of the box top like out of a pocket and sink back the same way.
  Widget _floating(BuildContext context) {
    final g = _geo, photos = _photos;
    if (g == null || photos == null) return const SizedBox.shrink();
    return Stack(
      children: [
        Positioned.fill(
          child: Semantics(
            label: 'Close photos',
            button: true,
            onTap: _collapse,
            excludeSemantics: true,
            child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: _collapse, excludeFromSemantics: true),
          ),
        ),
        CompositedTransformFollower(
          link: _link,
          showWhenUnlinked: false,
          offset: Offset(0, -g.lift),
          child: SizedBox(
            width: g.width,
            height: g.deckClosed + g.lift,
            child: AnimatedBuilder(
              animation: Listenable.merge([_pos, _open]),
              builder: (context, _) {
                final t = _open.value;
                return ClipRRect(
                  clipper: _DeckClip(t),
                  clipBehavior: Clip.hardEdge,
                  child: _deck(context, g, photos, t, top: Gap.x2 + g.lift * (1 - t)),
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  /// Cards at d = index - pos: rotated, dropped and shrunk around the bottom centre, dimmed with |d|.
  /// t = 0: tight fan (in the box, any tap expands). t = 1: wide fan, drag + snap, side tap = glide to
  /// centre, centre tap = viewer. [top] = card top in the deck box. Only cards inside the fan are built.
  Widget _deck(BuildContext context, _FanGeometry g, List<Photo>? photos, double t, {double top = Gap.x2}) {
    double lerp(double a, double b) => a + (b - a) * t; // t may overshoot: the jiggle
    final spread = lerp(_FanGeometry.spreadClosed, _FanGeometry.spreadOpen) * g.w;
    final tilt = lerp(_FanGeometry.tiltClosed, _FanGeometry.tiltOpen);
    final drop = lerp(_FanGeometry.dropClosed, _FanGeometry.dropOpen);

    Widget place(double d, Widget card) {
      final a = d.abs();
      return Positioned(
        left: (g.width - g.w) / 2,
        top: top,
        width: g.w,
        height: g.h,
        child: Transform.translate(
          offset: Offset(d * spread, a * drop),
          child: Transform.rotate(
            angle: d * tilt,
            alignment: Alignment.bottomCenter,
            child: Transform.scale(scale: 1 - a * _FanGeometry.shrink, alignment: Alignment.bottomCenter, child: card),
          ),
        ),
      );
    }

    if (photos == null) {
      return Stack(clipBehavior: Clip.none, children: [for (final d in [-1.0, 1.0, 0.0]) place(d, _Skeleton(first: d == 0))]);
    }
    final pos = _pos.value, centre = pos.round(), last = (photos.length - 1).toDouble();
    final dpr = MediaQuery.devicePixelRatioOf(context);
    // Far cards first so the centre card paints on top.
    final order = [
      for (var i = 0; i < photos.length; i++)
        if ((i - pos).abs() < g.sides + 0.5) i,
    ]..sort((x, y) => (y - pos).abs().compareTo((x - pos).abs()));
    final stack = Stack(
      clipBehavior: Clip.none,
      children: [
        for (final i in order)
          place(
            i - pos,
            Semantics(
              sortKey: OrdinalSortKey(i.toDouble()),
              child: _Card(
                key: Key('photo-${photos[i].id}'),
                url: _thumbs[photos[i].thumbPath],
                cacheWidth: (g.w * dpr).round(),
                dimAlpha: math.min(1.0, (i - pos).abs()) * _FanGeometry.dim,
                label: 'Photo ${i + 1} of ${photos.length}',
                busy: _deleting.contains(photos[i].id),
                onTap: !_expanded ? _expand : (i == centre ? () => _view(photos[i]) : () => _goTo(i)),
                onDelete: () => _delete(photos[i]),
              ),
            ),
          ),
      ],
    );
    if (!_expanded) return stack;
    return GestureDetector(
      // Horizontal only: vertical drags stay with the sheet (T-030).
      onHorizontalDragStart: (_) => _pos.stop(),
      onHorizontalDragUpdate: (e) => _pos.value = (_pos.value - e.delta.dx / _step).clamp(0.0, last),
      onHorizontalDragEnd: (e) => _goTo((_pos.value - e.velocity.pixelsPerSecond.dx / _step * 0.15).round()),
      child: stack,
    );
  }

  Widget _retry() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _MessageLine(_message ?? 'Photos could not load.'),
      const SizedBox(height: Gap.x2),
      AppButton(label: 'Try again', icon: Ph.arrowsClockwise, variant: AppButtonVariant.secondary, onPressed: _load),
    ],
  );
}

/// Fan numbers for a box [width]. Cards 3:4 portrait, width capped at [maxCard].
class _FanGeometry {
  _FanGeometry(this.width) : inner = width - 2 * Gap.x4, w = math.min(maxCard, ((width - 2 * Gap.x4) * 0.46).floorToDouble()) {
    h = (w * 4 / 3).roundToDouble();
    sides = inner >= w * (1 + 4 * spreadOpen) ? 2 : 1; // 2 a side when the outer card still fits
    deckClosed = Gap.x2 + h * peek;
    // Lowest card bottom at rest (dropped + rotated outer card) + Gap.x4 air above the box bottom.
    final deckOpen = Gap.x2 + h + sides * dropOpen + w / 2 * math.sin(sides * tiltOpen) + Gap.x4;
    lift = deckOpen - deckClosed;
  }
  final double width, inner, w; // box width, deck width inside the box padding, card width
  late final double h, deckClosed, lift;
  late final int sides;

  static const maxCard = 168.0;
  static const peek = 0.55; // collapsed: share of the centre card above the box edge
  static const spreadClosed = 0.42, spreadOpen = 0.62; // centre-to-centre step, in card widths
  static const tiltClosed = 6 * math.pi / 180, tiltOpen = 10 * math.pi / 180; // per step
  static const dropClosed = 10.0, dropOpen = Gap.x4; // per step
  static const shrink = 0.08; // scale loss per step
  static const dim = 0.3; // scrim alpha per step
}

/// Asks before delete. True only on "Delete". Cancel first with the first focus (SPEC §6).
Future<bool> confirmPhotoDelete(BuildContext context) async {
  final ok = await showGlassDialog<bool>(
    context,
    builder: (ctx) => GlassDialog(
      title: 'Delete photo?',
      body: 'The photo leaves your account and this place. You cannot undo this.',
      actions: [
        AppButton(
          label: 'Cancel',
          variant: AppButtonVariant.secondary,
          fullWidth: true,
          autofocus: true,
          onPressed: () => Navigator.of(ctx).pop(false),
        ),
        AppButton(
          key: const Key('photo-delete-confirm'),
          label: 'Delete',
          icon: Ph.trash,
          variant: AppButtonVariant.destructive,
          fullWidth: true,
          onPressed: () => Navigator.of(ctx).pop(true),
        ),
      ],
    ),
  );
  return ok ?? false;
}

/// Full-screen viewer (signed URL of the full image, pinch zoom). True when the user taps Delete.
/// Owner: Delete, plus the share switch when [onVisibility] is set. Friend: [onReport] replaces Delete;
/// it gets the viewer context and returns true when the report is sent.
/// Opaque bg, no glass inside, so the fade is safe. Reduce motion: no fade.
Future<bool> showPhotoViewer(
  BuildContext context, {
  required PhotoStore store,
  required Photo photo,
  Future<void> Function(PhotoVisibility visibility)? onVisibility,
  Future<bool> Function(BuildContext context)? onReport,
}) async {
  final res = await showGeneralDialog<bool>(
    context: context,
    barrierDismissible: false,
    barrierColor: Palette.bg,
    transitionDuration: Motion.of(context, Motion.base),
    pageBuilder: (c, _, _) => _Viewer(store: store, photo: photo, onVisibility: onVisibility, onReport: onReport),
    transitionBuilder: (_, a, _, child) => FadeTransition(opacity: CurvedAnimation(parent: a, curve: Motion.ease), child: child),
  );
  return res ?? false;
}

class _Viewer extends StatefulWidget {
  const _Viewer({required this.store, required this.photo, this.onVisibility, this.onReport});
  final PhotoStore store;
  final Photo photo;
  final Future<void> Function(PhotoVisibility visibility)? onVisibility;
  final Future<bool> Function(BuildContext context)? onReport;

  @override
  State<_Viewer> createState() => _ViewerState();
}

class _ViewerState extends State<_Viewer> {
  late PhotoVisibility _visibility = widget.photo.visibility;
  bool _saving = false, _reported = false;
  String? _error;

  // Errors count as "no URL": the broken placeholder shows, Delete still works.
  late final Future<String?> url = widget.store
      // A friend's link lives shorter: it works until it expires, also after unshare.
      .signedUrls([widget.photo.path], expiresIn: Duration(minutes: widget.onReport == null ? 60 : 15))
      .then<String?>((m) => m[widget.photo.path], onError: (_) => null);

  Future<void> _share(bool on) async {
    final next = on ? PhotoVisibility.friends : PhotoVisibility.private;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.onVisibility!(next);
      _visibility = next;
    } catch (e) {
      debugPrint('Photo visibility: ${safeError(e)}');
      _error = e is PhotoOffline ? photoErrorMessage(e) : 'Not saved. Try again.';
    }
    if (mounted) setState(() => _saving = false);
  }

  Future<void> _report() async {
    final sent = await widget.onReport!(context);
    if (sent && mounted) setState(() => _reported = true);
  }

  @override
  Widget build(BuildContext context) {
    final friend = widget.onReport != null;
    return Material(
      type: MaterialType.transparency,
      child: Semantics(
        scopesRoute: true,
        namesRoute: true,
        label: 'Photo',
        explicitChildNodes: true,
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(Gap.x2, Gap.x2, Gap.x2, 0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _CircleButton(icon: Ph.x, label: 'Close photo', autofocus: true, onTap: () => Navigator.of(context).pop(false)),
                    if (!friend)
                      _CircleButton(
                        key: const Key('photo-viewer-delete'),
                        icon: Ph.trash,
                        label: 'Delete photo',
                        color: Palette.danger,
                        onTap: () => Navigator.of(context).pop(true),
                      )
                    else if (!_reported)
                      _CircleButton(
                        key: const Key('photo-viewer-report'),
                        icon: Ph.flag,
                        label: 'Report photo',
                        onTap: _report,
                      ),
                  ],
                ),
              ),
              Expanded(
                child: FutureBuilder<String?>(
                  future: url,
                  builder: (context, s) {
                    if (s.connectionState != ConnectionState.done) return const Center(child: _Spinner(label: 'Loading photo'));
                    final u = s.data;
                    if (u == null) return const Center(child: _Broken(big: true));
                    return InteractiveViewer(
                      maxScale: 4,
                      child: Center(
                        child: Image.network(
                          u,
                          fit: BoxFit.contain,
                          semanticLabel: 'Photo',
                          loadingBuilder: (_, child, p) => p == null ? child : const _Spinner(label: 'Loading photo'),
                          errorBuilder: (_, _, _) => const _Broken(big: true),
                        ),
                      ),
                    );
                  },
                ),
              ),
              if (_reported)
                Padding(
                  padding: const EdgeInsets.all(Gap.x4),
                  child: Semantics(liveRegion: true, child: const Text('Report sent.', style: TextStyles.body)),
                ),
              if (!friend && widget.onVisibility != null)
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.all(Gap.x4),
                  padding: const EdgeInsets.all(Gap.x4),
                  decoration: BoxDecoration(
                    color: Palette.bgRaised,
                    borderRadius: BorderRadius.circular(Corners.card),
                    border: Border.all(color: Palette.rim, width: Line.hairline),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SwitchRow(
                        value: _visibility == PhotoVisibility.friends,
                        onChanged: _saving ? null : _share,
                        title: 'Share with friends',
                        subtitle: _visibility == PhotoVisibility.friends
                            ? 'Friends can see this photo.'
                            : 'Only you can see this photo.',
                      ),
                      if (_error != null) ...[const SizedBox(height: Gap.x2), _MessageLine(_error!)],
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 48 dp round button on the dark viewer (no glass: nothing to blur).
class _CircleButton extends StatelessWidget {
  const _CircleButton({super.key, required this.icon, required this.label, required this.onTap, this.color = Palette.ink, this.autofocus = false});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color color;
  final bool autofocus;

  @override
  Widget build(BuildContext context) => Press(
    onTap: onTap,
    radius: Corners.full,
    label: label,
    autofocus: autofocus,
    child: Container(
      width: Gap.tap,
      height: Gap.tap,
      decoration: BoxDecoration(
        color: Palette.bgRaised,
        shape: BoxShape.circle,
        border: Border.all(color: Palette.rim, width: Line.hairline),
      ),
      child: Icon(icon, size: IconSize.scaled(context, IconSize.md, max: 1.3), color: color),
    ),
  );
}

/// Pocket clip of the floating deck. Bottom edge = box bottom for the whole ride, so cards rise out
/// over the box top and sink back through it (the jiggle undershoot stays hidden). Sides: box edges
/// (rounded bottom) only at rest in the box; open as soon as the cards move. Top never cut.
/// At t = 1 every card ends above the box bottom ([_FanGeometry.lift]), so nothing is cut at rest.
class _DeckClip extends CustomClipper<RRect> {
  const _DeckClip(this.open);
  final double open;

  @override
  RRect getClip(Size size) {
    final side = open > 0 ? 2000.0 : 0.0;
    final corner = Radius.circular(open > 0 ? 0 : Corners.card);
    return RRect.fromRectAndCorners(
      Rect.fromLTRB(-side, -2000, size.width + side, size.height),
      bottomLeft: corner,
      bottomRight: corner,
    );
  }

  @override
  bool shouldReclip(_DeckClip old) => old.open != open;
}

/// Photo card: image only, rounded, soft shadow. Tap = [onTap] (open or bring to centre), long press deletes
/// (TalkBack: custom long-press action "Delete"). Side cards dim with a scrim box (no Opacity inside glass).
/// No URL or a load error = placeholder, still deletable.
class _Card extends StatelessWidget {
  const _Card({super.key, required this.url, required this.cacheWidth, required this.dimAlpha, required this.label, required this.busy, required this.onTap, required this.onDelete});
  final String? url;
  final int cacheWidth;
  final double dimAlpha;
  final String label;
  final bool busy;
  final VoidCallback onTap, onDelete;

  @override
  Widget build(BuildContext context) {
    final u = url;
    final img = u == null
        ? const _Broken()
        : Image.network(
            u,
            fit: BoxFit.cover,
            cacheWidth: cacheWidth,
            excludeFromSemantics: true,
            loadingBuilder: (_, child, p) => p == null ? child : const SizedBox.shrink(),
            errorBuilder: (_, _, _) => const _Broken(),
          );
    final radius = BorderRadius.circular(Corners.lg);
    return Semantics(
      onLongPressHint: 'delete',
      onLongPress: busy ? null : onDelete,
      child: GestureDetector(
        onLongPress: busy ? null : onDelete,
        excludeFromSemantics: true,
        child: Press(
          onTap: busy ? null : onTap,
          radius: Corners.lg,
          label: busy ? '$label, deleting' : (u == null ? '$label, could not load' : label),
          child: DecoratedBox(
            decoration: BoxDecoration(color: Palette.bgRaised, borderRadius: radius, boxShadow: Shadows.card),
            child: ClipRRect(
              borderRadius: radius,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  const ColoredBox(color: Palette.fillSecondary),
                  img,
                  if (dimAlpha > 0) ColoredBox(color: Palette.bg.withValues(alpha: dimAlpha)),
                  if (busy) const ColoredBox(color: Palette.scrim, child: Center(child: _Spinner())),
                  // Hairline rim keeps the card edge visible on dark photos.
                  DecoratedBox(
                    decoration: BoxDecoration(borderRadius: radius, border: Border.all(color: Palette.rim, width: Line.hairline)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// "+" button in the header row: 48 dp circle, rim + 10% fill. Busy = spinner, taps off, live "Adding photo".
class _AddTile extends StatelessWidget {
  const _AddTile({required this.busy, required this.onTap});
  final bool busy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: busy,
    child: Press(
      key: const Key('photo-add'),
      onTap: busy ? null : onTap,
      radius: Corners.full,
      label: busy ? 'Adding photo' : 'Add photo',
      child: Container(
        width: Gap.tap,
        height: Gap.tap,
        decoration: BoxDecoration(
          color: Palette.fillSecondary,
          shape: BoxShape.circle,
          border: Border.all(color: Palette.rim, width: Line.hairline),
        ),
        child: Center(
          child: busy ? const _Spinner() : Icon(Ph.plus, size: IconSize.scaled(context, IconSize.lg, max: 1.3), color: Palette.ink),
        ),
      ),
    ),
  );
}

class _Skeleton extends StatelessWidget {
  const _Skeleton({required this.first});
  final bool first;

  @override
  Widget build(BuildContext context) => Semantics(
    label: first ? 'Loading photos' : null,
    excludeSemantics: true,
    child: DecoratedBox(
      decoration: BoxDecoration(color: Palette.fillHover, borderRadius: BorderRadius.circular(Corners.lg)),
    ),
  );
}

class _Broken extends StatelessWidget {
  const _Broken({this.big = false});
  final bool big;

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Ph.warningCircle, size: IconSize.lg, color: Palette.ink3),
        if (big) ...[
          const SizedBox(height: Gap.x2),
          const Text('Photo could not load', style: TextStyles.bodySm),
        ],
      ],
    ),
  );
}

/// 20 dp spinner; reduce motion = still hourglass (same as AppButton).
class _Spinner extends StatelessWidget {
  const _Spinner({this.label});
  final String? label;

  @override
  Widget build(BuildContext context) => Semantics(
    label: label,
    child: MediaQuery.disableAnimationsOf(context)
        ? const Icon(Ph.hourglass, size: IconSize.md, color: Palette.ink)
        : const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: Line.icon, color: Palette.ink)),
  );
}

/// Inline warning line: orange icon + text, live region.
class _MessageLine extends StatelessWidget {
  const _MessageLine(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: ExcludeSemantics(child: Icon(Ph.warning, size: IconSize.scaled(context, IconSize.md), color: Palette.warning)),
        ),
        const SizedBox(width: Gap.x2),
        Expanded(child: Text(text, style: TextStyles.bodySm.copyWith(color: Palette.ink))),
      ],
    ),
  );
}
