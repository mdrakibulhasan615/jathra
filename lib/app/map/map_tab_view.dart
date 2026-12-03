import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:material_ui/material_ui.dart';

import '../../design/components/status_chip.dart';
import '../../design/tokens/colors.dart';
import '../../design/tokens/spacing.dart';
import '../../design/tokens/status.dart';
import '../../design/tokens/typography.dart';
import '../widgets/round_icon_button.dart';

/// Map tab: full-bleed map with a globe toggle, legend and banners on top. No logic.
class MapTabView extends StatefulWidget {
  const MapTabView({
    super.key,
    required this.mapSlot,
    required this.globe,
    required this.onToggleGlobe,
    this.error,
    this.note,
    this.banner,
    this.onSearch,
  });

  final Widget mapSlot;
  final ValueListenable<bool> globe;
  final VoidCallback onToggleGlobe;
  final ValueListenable<String?>? error;
  final ValueListenable<String?>? note;

  /// Bottom slot for the back-up banner (T-021).
  final Widget? banner;

  /// Opens country search. Null: no search button.
  final VoidCallback? onSearch;

  @override
  State<MapTabView> createState() => _MapTabViewState();
}

class _MapTabViewState extends State<MapTabView> {
  bool _legendOpen = true;

  @override
  Widget build(BuildContext context) {
    final pad = Space.screenPadding(MediaQuery.sizeOf(context).width);
    return Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(child: widget.mapSlot),
        SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (widget.error != null) _BannerFor(widget.error!, error: true),
              if (widget.note != null) _BannerFor(widget.note!),
              Padding(
                padding: EdgeInsets.fromLTRB(pad, Space.s8, pad, 0),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Flexible(
                      child: Align(
                        alignment: Alignment.topLeft,
                        child: _Legend(
                          open: _legendOpen,
                          onToggle: () => setState(() => _legendOpen = !_legendOpen),
                        ),
                      ),
                    ),
                    if (widget.onSearch != null) ...[
                      const SizedBox(width: Space.s8),
                      RoundIconButton(
                        floating: true,
                        icon: Icons.search_rounded,
                        label: 'Search countries',
                        onPressed: widget.onSearch,
                      ),
                    ],
                  ],
                ),
              ),
              // Bottom area: globe button, then the banner. At a large text scale
              // the banner shrinks and scrolls inside.
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
              Padding(
                padding: EdgeInsets.fromLTRB(pad, 0, pad, Space.s16),
                child: Align(
                  alignment: Alignment.centerRight,
                  child: ValueListenableBuilder<bool>(
                    valueListenable: widget.globe,
                    builder: (_, globe, _) => RoundIconButton(
                      floating: true,
                      icon: globe ? Icons.map_rounded : Icons.public_rounded,
                      label: globe ? 'Show flat map' : 'Show globe',
                      onPressed: widget.onToggleGlobe,
                    ),
                  ),
                ),
              ),
              if (widget.banner != null) Flexible(child: widget.banner!),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.open, required this.onToggle});

  final bool open;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final toggle = RoundIconButton(
      icon: open ? Icons.expand_less_rounded : Icons.layers_outlined,
      label: open ? 'Hide legend' : 'Show legend',
      onPressed: onToggle,
      floating: !open,
    );
    if (!open) return toggle;
    return Semantics(
      container: true,
      label: 'Map legend',
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: c.surface.withValues(alpha: .94),
          borderRadius: BorderRadius.circular(Radii.lg),
          border: Border.all(color: c.outline),
        ),
        child: Padding(
          padding: const EdgeInsets.only(left: Space.s8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const Flexible(
                child: Wrap(
                  spacing: Space.s4,
                  runSpacing: Space.s4,
                  children: [
                    StatusChip(status: StatusKind.been, label: 'Been'),
                    StatusChip(status: StatusKind.lived, label: 'Lived'),
                    StatusChip(status: StatusKind.wishlist, label: 'Wishlist'),
                  ],
                ),
              ),
              RoundIconButton(
                icon: Icons.expand_less_rounded,
                label: 'Hide legend',
                onPressed: onToggle,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BannerFor extends StatefulWidget {
  const _BannerFor(this.source, {this.error = false});

  final ValueListenable<String?> source;
  final bool error;

  @override
  State<_BannerFor> createState() => _BannerForState();
}

class _BannerForState extends State<_BannerFor> {
  String? _dismissed;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String?>(
      valueListenable: widget.source,
      builder: (_, msg, _) {
        if (msg == null || msg == _dismissed) return const SizedBox.shrink();
        final c = AppColors.of(context);
        final tone = widget.error ? c.error : c.outlineStrong;
        return Semantics(
          liveRegion: true,
          container: true,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxHeight: Space.minTapTarget + 2,
            ),
            child: Container(
              padding: const EdgeInsets.only(left: Space.s12),
              decoration: BoxDecoration(
                color: Color.alphaBlend(tone.withValues(alpha: .12), c.surface),
                border: Border(bottom: BorderSide(color: tone, width: 2)),
              ),
              child: Row(
                children: [
                  Icon(
                    widget.error
                        ? Icons.error_outline_rounded
                        : Icons.info_outline_rounded,
                    size: Space.chipIconSize,
                    color: widget.error ? c.error : c.textMuted,
                  ),
                  const SizedBox(width: Space.s8),
                  Expanded(
                    child: Text(
                      msg,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppType.label.copyWith(color: c.text),
                    ),
                  ),
                  Tooltip(
                    message: 'Close message',
                    excludeFromSemantics: true,
                    child: Semantics(
                      button: true,
                      label: 'Close message',
                      excludeSemantics: true,
                      onTap: () => setState(() => _dismissed = msg),
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => setState(() => _dismissed = msg),
                        child: const SizedBox.square(
                          dimension: Space.minTapTarget,
                          child: Icon(
                            Icons.close_rounded,
                            size: Space.iconSize,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
