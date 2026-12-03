import 'package:material_ui/material_ui.dart';

import '../../design/design.dart';
import 'share_card.dart';

/// Share page, view only. [card] null and [error] null = loading.
/// The card sits in a `RepaintBoundary` with [captureKey]; the preview scales it to fit.
class ShareView extends StatelessWidget {
  const ShareView({
    super.key,
    required this.captureKey,
    required this.card,
    required this.onShare,
    this.error,
    this.busy = false,
  });

  /// Key of the `RepaintBoundary` around the card. `captureCard` reads it.
  final GlobalKey captureKey;
  final ShareCard? card;

  /// Null turns the button off. The view also turns it off while there is no card.
  final VoidCallback? onShare;

  /// Fixed, user-safe text. Never the raw exception.
  final String? error;

  /// True while the image is made and the share sheet opens.
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final ready = card != null && error == null;
    return AppScaffold(
      title: 'Share my map',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'This image shows your marks and stats. It has no names or places of yours.',
            style: AppType.body.copyWith(color: c.textMuted),
          ),
          const SizedBox(height: Space.s16),
          AspectRatio(
            aspectRatio: ShareCard.size.aspectRatio,
            child: DecoratedBox(
              key: const Key('share-preview'),
              position: DecorationPosition.foreground,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(Radii.lg),
                border: Border.all(color: c.outline),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(Radii.lg),
                child: ready
                    ? FittedBox(child: RepaintBoundary(key: captureKey, child: card))
                    : _Placeholder(error: error),
              ),
            ),
          ),
          const SizedBox(height: Space.s24),
          AppButton(
            key: const Key('share-button'),
            label: 'Share image',
            icon: Icons.share_rounded,
            fullWidth: true,
            loading: busy,
            onPressed: ready ? onShare : null,
          ),
        ],
      ),
    );
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder({this.error});

  final String? error;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final still = MediaQuery.disableAnimationsOf(context);
    return ColoredBox(
      color: c.surface,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(Space.s24),
          child: Semantics(
            liveRegion: true,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (error != null)
                  Icon(Icons.error_outline_rounded, size: Space.iconSize, color: c.error)
                else if (still)
                  Icon(Icons.hourglass_empty_rounded, size: Space.iconSize, color: c.textMuted)
                else
                  SizedBox.square(
                    dimension: Space.iconSize,
                    child: CircularProgressIndicator(strokeWidth: 2, color: c.text),
                  ),
                const SizedBox(height: Space.s12),
                Text(
                  error ?? 'Making your map image…',
                  textAlign: TextAlign.center,
                  style: AppType.body.copyWith(color: c.text),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
