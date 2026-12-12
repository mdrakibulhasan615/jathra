// T-050 photos a friend shares. Loads on its own: a failure never fails the profile.
import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../data/data.dart';
import '../../design/design.dart';
import '../../photos/photo_store.dart';
import '../safe_error.dart';

class FriendPhotosCard extends StatefulWidget {
  const FriendPhotosCard({
    super.key,
    required this.store,
    required this.userId,
    required this.who,
    required this.peaks,
    required this.countryNames,
    required this.onOpen,
  });

  final PhotoStore store;

  /// The friend, and "@name" (or "This friend").
  final String userId, who;
  final PeaksRepository peaks;
  final Map<String, String> countryNames;
  final void Function(Photo photo) onOpen;

  @override
  State<FriendPhotosCard> createState() => _FriendPhotosCardState();
}

class _FriendPhotosCardState extends State<FriendPhotosCard> {
  List<Photo>? _photos; // null = loading
  Map<String, String> _thumbs = const {}, _peakNames = const {};
  String? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    setState(() {
      _photos = null;
      _error = null;
    });
    try {
      final photos = await widget.store.listShared(widget.userId);
      final urls = photos.isEmpty
          ? const <String, String>{}
          // Short life: a link works until it expires, also after unshare.
          : await widget.store.signedUrls([for (final p in photos) p.thumbPath], expiresIn: const Duration(minutes: 15));
      final peaks = await widget.peaks.peaksByIds([
        ...{for (final p in photos) if (p.placeId.startsWith('peak:')) p.placeId},
      ]);
      if (!mounted) return;
      setState(() {
        _photos = photos;
        _thumbs = urls;
        _peakNames = {for (final k in peaks) k.id: k.name};
      });
    } catch (e) {
      debugPrint('Friend photos: ${safeError(e)}');
      if (!mounted) return;
      setState(() => _error = e is PhotoOffline
          ? 'No connection. Try again when you are online.'
          : 'Photos did not load.');
    }
  }

  String? _placeName(String placeId) => placeId.startsWith('peak:')
      ? _peakNames[placeId]
      : widget.countryNames[placeId.substring(placeId.indexOf(':') + 1)];

  @override
  Widget build(BuildContext context) {
    final photos = _photos, error = _error;
    final body = TextStyles.body.copyWith(color: Palette.ink2);
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: Gap.x4),
            child: Semantics(
              header: true,
              container: true,
              child: Text(photos == null ? 'Photos' : 'Photos (${photos.length})', style: TextStyles.headline),
            ),
          ),
          if (error != null) ...[
            Semantics(liveRegion: true, child: Text(error, style: body)),
            const SizedBox(height: Gap.x4),
            AppButton(
              label: 'Try again',
              icon: Ph.arrowsClockwise,
              variant: AppButtonVariant.secondary,
              fullWidth: true,
              onPressed: () => unawaited(_load()),
            ),
          ] else if (photos == null)
            Semantics(liveRegion: true, child: Text('Loading photos…', style: body))
          else if (photos.isEmpty)
            Text('${widget.who} has not shared any photos yet.', style: body)
          else
            _grid(photos),
        ],
      ),
    );
  }

  Widget _grid(List<Photo> photos) {
    final columns = MediaQuery.sizeOf(context).width >= 600 ? 5 : 3;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    return LayoutBuilder(
      builder: (_, c) {
        final cacheWidth = ((c.maxWidth - (columns - 1) * Gap.x2) / columns * dpr).round();
        return GridView.count(
          crossAxisCount: columns,
          mainAxisSpacing: Gap.x2,
          crossAxisSpacing: Gap.x2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          addRepaintBoundaries: false, // none behind Glass
          children: [for (final (i, p) in photos.indexed) _thumb(i, photos.length, p, cacheWidth)],
        );
      },
    );
  }

  Widget _thumb(int i, int n, Photo p, int cacheWidth) {
    final url = _thumbs[p.thumbPath];
    final name = _placeName(p.placeId);
    const broken = Center(child: Icon(Ph.warningCircle, size: IconSize.lg, color: Palette.ink3));
    final radius = BorderRadius.circular(Corners.lg);
    return Press(
      key: Key('friend-photo-${p.id}'),
      onTap: () => widget.onOpen(p),
      radius: Corners.lg,
      label: 'Photo ${i + 1} of $n${name == null ? '' : ', $name'}${url == null ? ', could not load' : ''}',
      child: ClipRRect(
        borderRadius: radius,
        child: Stack(
          fit: StackFit.expand,
          children: [
            const ColoredBox(color: Palette.fillSecondary),
            if (url == null)
              broken
            else
              Image.network(
                url,
                fit: BoxFit.cover,
                cacheWidth: cacheWidth,
                excludeFromSemantics: true,
                errorBuilder: (_, _, _) => broken,
              ),
            DecoratedBox(
              decoration: BoxDecoration(borderRadius: radius, border: Border.all(color: Palette.rim, width: Line.hairline)),
            ),
          ],
        ),
      ),
    );
  }
}
