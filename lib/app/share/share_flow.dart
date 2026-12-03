import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../data/data.dart';
import '../app_scope.dart';
import '../safe_error.dart';
import 'share_card.dart';
import 'share_page.dart';

const worldShapesAsset = 'assets/geo/world_simple.v1.json';

/// Sends a PNG to the system share sheet. Test seam.
typedef ShareFn = Future<void> Function(Uint8List png);

/// Captures the `RepaintBoundary` with [key] as PNG bytes, [width] pixels wide.
Future<Uint8List> captureCard(GlobalKey key, {double width = 1080}) async {
  final boundary = key.currentContext?.findRenderObject();
  if (boundary is! RenderRepaintBoundary) throw StateError('share card: no boundary');
  final image = await boundary.toImage(pixelRatio: width / ShareCard.size.width);
  try {
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    if (data == null) throw StateError('share card: no PNG data');
    return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  } finally {
    image.dispose();
  }
}

/// Default [ShareFn]: the Android share sheet via share_plus. A closed sheet is not an error.
Future<void> shareCard(Uint8List png) async {
  await SharePlus.instance.share(
    ShareParams(files: [XFile.fromData(png, mimeType: 'image/png', name: 'my-map.png')]),
  );
}

/// Share page (GEO-04): loads the shapes, the marks and the stats, then shares the card.
class SharePage extends StatefulWidget {
  const SharePage({super.key, this.loadShapes, this.share = shareCard});

  /// Test seam. Default: the bundled asset.
  final Future<String> Function()? loadShapes;
  final ShareFn share;

  @override
  State<SharePage> createState() => _SharePageState();
}

class _SharePageState extends State<SharePage> {
  final _key = GlobalKey();
  ShareCard? _card;
  String? _error;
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
      final shapes = parseWorldShapes(
        await (widget.loadShapes ?? () => rootBundle.loadString(worldShapesAsset))(),
      );
      final statuses = await s.repo.watchStatuses().first;
      final stats = await s.repo
          .watchStats(includeTerritories: await s.settings.includeTerritories)
          .first;
      if (!mounted) return;
      setState(() => _card = ShareCard(shapes: shapes, statuses: statuses, text: StatsText.build(stats)));
    } catch (e) {
      debugPrint('Share card not loaded: ${safeError(e)}');
      if (mounted) setState(() => _error = 'Map image not made. Try again later.');
    }
  }

  Future<void> _share() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await widget.share(await captureCard(_key));
    } catch (e) {
      debugPrint('Share failed: ${safeError(e)}');
      if (mounted) {
        // Fixed text only: an error message can hold the user's data.
        ScaffoldMessenger.maybeOf(context)
            ?.showSnackBar(const SnackBar(content: Text('Image not shared. Try again.')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => ShareView(
    captureKey: _key,
    card: _card,
    error: _error,
    busy: _busy,
    onShare: () => unawaited(_share()),
  );
}
