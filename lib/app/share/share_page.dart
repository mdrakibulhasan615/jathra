import 'package:material_ui/material_ui.dart';

import '../../design/design.dart';
import '../map/peak_filter.dart';
import '../map/peak_filter_dropdown.dart';
import '../map/status_colors.dart' show Status;
import '../map/status_filter_chips.dart';
import 'share_card.dart';

/// Share page, view only. [card] null and [error] null = loading.
/// The card sits in a `RepaintBoundary` with [captureKey]; the preview scales it to fit.
class ShareView extends StatelessWidget {
  const ShareView({
    super.key,
    required this.captureKey,
    required this.card,
    required this.onShare,
    this.shown = defaultShown,
    this.onToggle = _noToggle,
    this.error,
    this.busy = false,
    this.peakFilter,
    this.onPeakFilter,
  });

  /// Key of the `RepaintBoundary` around the card. `captureCard` reads it.
  final GlobalKey captureKey;
  final ShareCard? card;

  /// Null turns the button off. The view also turns it off while there is no card.
  final VoidCallback? onShare;

  /// Statuses on the shared map (filter chips, T-027). Default from the flow: Been + Lived.
  final Set<Status> shown;

  /// Filter chip tap: hides or shows that status on the card. The share flow always sets it.
  final ValueChanged<Status> onToggle;

  static void _noToggle(Status _) {}

  /// Share filter at each open: Been + Lived (Wishlist is not a visit).
  static const defaultShown = {Status.been, Status.lived};

  /// Fixed, user-safe text. Never the raw exception.
  final String? error;

  /// True while the image is made and the share sheet opens.
  final bool busy;

  /// Mountains on the card (T-039). The flow starts it at Climbed. Null: no dropdown.
  final PeakFilter? peakFilter;
  final ValueChanged<PeakFilter>? onPeakFilter;

  @override
  Widget build(BuildContext context) {
    final ready = card != null && error == null;
    return AppScaffold(
      title: 'Share my map',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'This image shows your marks and stats. It has no names or places of yours.',
            style: TextStyles.body.copyWith(color: Palette.ink2),
          ),
          const SizedBox(height: Gap.x2),
          // Pull back the chip's inner padding so the first swatch aligns with the intro text.
          Transform.translate(
            offset: const Offset(-Gap.x2, 0),
            child: StatusFilterChips(shown: shown, onToggle: onToggle, solid: true),
          ),
          if (peakFilter != null && onPeakFilter != null) PeakFilterField(value: peakFilter!, onSelect: onPeakFilter!),
          const SizedBox(height: Gap.x2),
          AspectRatio(
            aspectRatio: ShareCard.size.aspectRatio,
            child: DecoratedBox(
              key: const Key('share-preview'),
              position: DecorationPosition.foreground,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(Corners.lg),
                border: Border.all(color: Palette.rim, width: Line.hairline),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(Corners.lg),
                child: ready
                    ? FittedBox(child: RepaintBoundary(key: captureKey, child: card))
                    : _Placeholder(error: error),
              ),
            ),
          ),
          const SizedBox(height: Gap.x6),
          AppButton(
            key: const Key('share-button'),
            label: 'Share image',
            icon: Ph.shareNetwork,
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
    final still = MediaQuery.disableAnimationsOf(context);
    final icon = IconSize.scaled(context, IconSize.lg);
    return ColoredBox(
      color: Palette.bgRaised,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(Gap.x6),
          child: Semantics(
            liveRegion: true,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (error != null)
                  Icon(Ph.warningCircle, size: icon, color: Palette.warning)
                else if (still)
                  Icon(Ph.hourglass, size: icon, color: Palette.ink2)
                else
                  const SizedBox.square(
                    dimension: IconSize.lg,
                    child: CircularProgressIndicator(strokeWidth: Line.icon, color: Palette.ink),
                  ),
                const SizedBox(height: Gap.x3),
                Text(error ?? 'Making your map image…', textAlign: TextAlign.center, style: TextStyles.body),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
