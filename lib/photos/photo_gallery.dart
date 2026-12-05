import 'package:material_ui/material_ui.dart';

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

/// Photos section of the country sheet: label, 3+ column grid of thumbs, "+" tile, inline message.
/// [store] null = guest or signed out: one "Sign in to add photos" line, no grid.
class PhotoGallery extends StatefulWidget {
  const PhotoGallery({super.key, required this.placeId, required this.store, required this.onAdd});

  final String placeId;
  final PhotoStore? store;
  final PhotoAdder onAdd;

  static const minTile = 104.0;

  @override
  State<PhotoGallery> createState() => _PhotoGalleryState();
}

class _PhotoGalleryState extends State<PhotoGallery> {
  List<Photo>? _photos; // null = loading
  Map<String, String> _thumbs = const {};
  bool _loadFailed = false, _adding = false;
  final _deleting = <String>{};
  String? _message;

  @override
  void initState() {
    super.initState();
    _load();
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
        _photos = photos;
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
      if (mounted) setState(() => _photos = [...?_photos]..removeWhere((x) => x.id == p.id));
    } catch (e) {
      if (mounted) setState(() => _message = e is PhotoOffline ? photoErrorMessage(e) : 'Delete failed. Try again.');
    } finally {
      if (mounted) setState(() => _deleting.remove(p.id));
    }
  }

  Future<void> _open(Photo p) async {
    final del = await showPhotoViewer(context, store: widget.store!, photo: p);
    if (del && mounted) await _delete(p);
  }

  @override
  Widget build(BuildContext context) {
    final photos = _photos;
    final count = photos == null ? '' : ' · ${photos.length}';
    return Semantics(
      container: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: Gap.tap),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Semantics(header: true, label: 'Photos', excludeSemantics: true, child: Text('PHOTOS$count', style: TextStyles.label)),
            ),
          ),
          if (widget.store == null)
            Row(
              children: [
                ExcludeSemantics(child: Icon(Ph.userCircle, size: IconSize.scaled(context, IconSize.md), color: Palette.ink2)),
                const SizedBox(width: Gap.x2),
                const Expanded(child: Text('Sign in to add photos', style: TextStyles.bodySm)),
              ],
            )
          else if (_loadFailed)
            _retry()
          else ...[
            if (photos != null && photos.isEmpty) ...[
              const Text('No photos yet. Add one from your gallery.', style: TextStyles.bodySm),
              const SizedBox(height: Gap.x3),
            ],
            _grid(context, photos),
          ],
          if (_message != null && !_loadFailed) ...[
            const SizedBox(height: Gap.x3),
            _MessageLine(_message!),
          ],
        ],
      ),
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

  Widget _grid(BuildContext context, List<Photo>? photos) => LayoutBuilder(
    builder: (context, c) {
      // 3 columns on a phone, more on wide sheets; whole dp so the Wrap never breaks early.
      final cols = ((c.maxWidth + Gap.x2) ~/ (PhotoGallery.minTile + Gap.x2)).clamp(3, 6);
      final side = ((c.maxWidth - Gap.x2 * (cols - 1)) / cols).floorToDouble();
      // A Wrap, not a GridView: no per-item RepaintBoundary behind the sheet glass.
      return Wrap(
        spacing: Gap.x2,
        runSpacing: Gap.x2,
        children: [
          if (photos == null)
            for (var i = 0; i < 3; i++) _Skeleton(side: side, first: i == 0)
          else ...[
            for (final (i, p) in photos.indexed)
              _Thumb(
                key: Key('photo-${p.id}'),
                side: side,
                url: _thumbs[p.thumbPath],
                label: 'Photo ${i + 1} of ${photos.length}',
                busy: _deleting.contains(p.id),
                onOpen: () => _open(p),
                onDelete: () => _delete(p),
              ),
            _AddTile(side: side, busy: _adding, onTap: _add),
          ],
        ],
      );
    },
  );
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
/// Opaque bg, no glass inside, so the fade is safe. Reduce motion: no fade.
Future<bool> showPhotoViewer(BuildContext context, {required PhotoStore store, required Photo photo}) async {
  final res = await showGeneralDialog<bool>(
    context: context,
    barrierDismissible: false,
    barrierColor: Palette.bg,
    transitionDuration: Motion.of(context, Motion.base),
    pageBuilder: (c, _, _) => _Viewer(store: store, photo: photo),
    transitionBuilder: (_, a, _, child) => FadeTransition(opacity: CurvedAnimation(parent: a, curve: Motion.ease), child: child),
  );
  return res ?? false;
}

class _Viewer extends StatefulWidget {
  const _Viewer({required this.store, required this.photo});
  final PhotoStore store;
  final Photo photo;

  @override
  State<_Viewer> createState() => _ViewerState();
}

class _ViewerState extends State<_Viewer> {
  // Errors count as "no URL": the broken placeholder shows, Delete still works.
  late final Future<String?> url = widget.store
      .signedUrls([widget.photo.path])
      .then<String?>((m) => m[widget.photo.path], onError: (_) => null);

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: Semantics(
        scopesRoute: true,
        namesRoute: true,
        label: 'Photo',
        explicitChildNodes: true,
        child: SafeArea(
          child: Stack(
            children: [
              Positioned.fill(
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
              Positioned(
                top: Gap.x2,
                left: Gap.x2,
                child: _CircleButton(icon: Ph.x, label: 'Close photo', autofocus: true, onTap: () => Navigator.of(context).pop(false)),
              ),
              Positioned(
                top: Gap.x2,
                right: Gap.x2,
                child: _CircleButton(
                  key: const Key('photo-viewer-delete'),
                  icon: Ph.trash,
                  label: 'Delete photo',
                  color: Palette.danger,
                  onTap: () => Navigator.of(context).pop(true),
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

/// Thumb tile: tap opens, long press deletes (TalkBack: custom long-press action "Delete").
/// No URL or a load error = placeholder, still deletable.
class _Thumb extends StatelessWidget {
  const _Thumb({super.key, required this.side, required this.url, required this.label, required this.busy, required this.onOpen, required this.onDelete});
  final double side;
  final String? url;
  final String label;
  final bool busy;
  final VoidCallback onOpen, onDelete;

  @override
  Widget build(BuildContext context) {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final u = url;
    final img = u == null
        ? const _Broken()
        : Image.network(
            u,
            fit: BoxFit.cover,
            cacheWidth: (side * dpr).round(),
            excludeFromSemantics: true,
            loadingBuilder: (_, child, p) => p == null ? child : const SizedBox.shrink(),
            errorBuilder: (_, _, _) => const _Broken(),
          );
    return Semantics(
      onLongPressHint: 'delete',
      onLongPress: busy ? null : onDelete,
      child: GestureDetector(
        onLongPress: busy ? null : onDelete,
        excludeFromSemantics: true,
        child: Press(
          onTap: busy ? null : onOpen,
          radius: Corners.sm,
          label: busy ? '$label, deleting' : (u == null ? '$label, could not load' : label),
          child: SizedBox.square(
            dimension: side,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(Corners.sm),
              child: DecoratedBox(
                decoration: const BoxDecoration(color: Palette.fillSecondary),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    img,
                    if (busy) const ColoredBox(color: Palette.scrim, child: Center(child: _Spinner())),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// "+" tile: rim + 10% fill. Busy = spinner, taps off, live "Adding photo".
class _AddTile extends StatelessWidget {
  const _AddTile({required this.side, required this.busy, required this.onTap});
  final double side;
  final bool busy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: busy,
    child: Press(
      key: const Key('photo-add'),
      onTap: busy ? null : onTap,
      radius: Corners.sm,
      label: busy ? 'Adding photo' : 'Add photo',
      child: Container(
        width: side,
        height: side,
        decoration: BoxDecoration(
          color: Palette.fillSecondary,
          borderRadius: BorderRadius.circular(Corners.sm),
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
  const _Skeleton({required this.side, required this.first});
  final double side;
  final bool first;

  @override
  Widget build(BuildContext context) => Semantics(
    label: first ? 'Loading photos' : null,
    excludeSemantics: true,
    child: Container(
      width: side,
      height: side,
      decoration: BoxDecoration(color: Palette.fillHover, borderRadius: BorderRadius.circular(Corners.sm)),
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
