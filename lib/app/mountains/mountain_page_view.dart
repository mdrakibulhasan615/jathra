import 'package:material_ui/material_ui.dart';

import '../../data/db/app_db.dart' show Climb, Peak;
import '../../design/design.dart';
import 'climb_format.dart';
import 'climb_sheet.dart';
import 'mountains_tab_view.dart' show challengeText, fmtInt, showRankInfo;

/// One country of a peak and the peak's rank there (null = no stored rank).
typedef PeakCountryRank = ({String id, String name, int? rank});

/// Everything the mountain page shows. Plain data: tests pump [MountainPageView] without a DB.
class MountainPageData {
  const MountainPageData({
    required this.peak,
    required this.countries,
    required this.jathraRank,
    required this.jathraTotal,
    this.challenges = const [],
    this.climbs = const [],
    this.wishlisted = false,
    this.photoCounts = const {},
    this.offer = const [],
  });
  final Peak peak;

  /// The peak's countries, display order; one rank tile line each.
  final List<PeakCountryRank> countries;

  /// World rank "in Jathra" and the peak count it is out of (D-003: never "world").
  final int? jathraRank;
  final int jathraTotal;

  /// Ids of challenges that hold this peak (keys of [challengeText]).
  final List<String> challenges;

  /// Newest first.
  final List<Climb> climbs;
  final bool wishlisted;

  /// Climb id -> photo count (T-037). Delete warns when > 0.
  final Map<String, int> photoCounts;

  /// Countries to offer "Mark as Been?" after a new climb: [countryOfferTargets] with names, (id, name).
  final List<(String, String)> offer;
}

/// Mountain page, view only (T-036, MTN-02/03/06, D-011). Order: hero, name + region, height, rank tiles,
/// challenge chips, your climbs, photos slot, "Report an error". Buttons fixed at the bottom over a fade.
/// [data] null: loading; with [onRetry] set: the load failed.
class MountainPageView extends StatelessWidget {
  const MountainPageView({
    super.key,
    required this.data,
    required this.onToggleWishlist,
    required this.onSaveClimb,
    required this.onDeleteClimb,
    this.name,
    this.onRetry,
    this.onMarkBeen,
    this.onReportError,
    this.hero,
    this.photos,
  });

  final MountainPageData? data;

  /// Title while [data] loads.
  final String? name;
  final VoidCallback? onRetry;
  final VoidCallback onToggleWishlist;

  /// New climb ([editing] null) or changed climb. A throw keeps the sheet open with an error.
  final Future<void> Function(ClimbInput values, Climb? editing) onSaveClimb;

  /// Runs after the user confirms. Also deletes its photos (T-037).
  final Future<void> Function(Climb climb) onDeleteClimb;

  /// Marks a country Been (offer step of the climb sheet). Null: no offer.
  final Future<void> Function(String countryId)? onMarkBeen;

  /// "Report an error" link (T-038). Null: hidden.
  final VoidCallback? onReportError;

  /// Hero content (T-041 3D model or newest climb photo). Null: plain glass area.
  final Widget? hero;

  /// Photos row (T-037). Null: no section.
  final Widget? photos;

  @override
  Widget build(BuildContext context) {
    final d = data;
    if (d == null) {
      return AppScaffold(
        title: name ?? 'Mountain',
        scroll: false,
        body: Center(
          child: onRetry == null
              ? Text('Loading the mountain…', style: TextStyles.body.copyWith(color: Palette.ink2))
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('The mountain did not load.', style: TextStyles.body.copyWith(color: Palette.ink2)),
                    const SizedBox(height: Gap.x4),
                    AppButton(label: 'Try again', variant: AppButtonVariant.secondary, onPressed: onRetry),
                  ],
                ),
        ),
      );
    }
    final pad = Gap.edgeFor(MediaQuery.sizeOf(context).width);
    final safe = MediaQuery.paddingOf(context);
    return Scaffold(
      backgroundColor: Palette.bg,
      body: Stack(
        children: [
          SingleChildScrollView(
            physics: const ClampingScrollPhysics(),
            // Bottom: room for the fixed buttons (52) + fade + safe inset.
            padding: EdgeInsets.fromLTRB(pad, safe.top + Gap.x2, pad, safe.bottom + 52 + Gap.x14),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: Gap.maxContent),
                child: _body(context, d),
              ),
            ),
          ),
          Positioned(left: 0, right: 0, bottom: 0, child: _actions(context, d, pad, safe.bottom)),
        ],
      ),
    );
  }

  Future<void> _logClimb(BuildContext context, MountainPageData d, [Climb? editing]) => showClimbSheet(
        context,
        peakName: d.peak.name,
        height: d.peak.height,
        initial: editing,
        onSave: (v) => onSaveClimb(v, editing),
        offer: d.offer,
        onMarkBeen: onMarkBeen,
      );

  Widget _body(BuildContext context, MountainPageData d) {
    final p = d.peak;
    final region = [if (d.countries.isNotEmpty) d.countries.map((c) => c.name).join(', '), ?p.range].join(' · ');
    final ranked = [for (final c in d.countries) if (c.rank != null) c];
    final sizeOf = rankSizer([for (final c in ranked) c.rank!], d.jathraRank);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Hero(hero: hero),
        const SizedBox(height: Gap.x5),
        Semantics(header: true, child: Text(p.name, style: TextStyles.pageTitle)),
        if (region.isNotEmpty) Text(region, style: TextStyles.bodySm),
        const SizedBox(height: Gap.x3),
        Semantics(
          label: 'Height ${fmtInt(p.height)} metres',
          excludeSemantics: true,
          child: Text.rich(
            TextSpan(children: [
              TextSpan(text: fmtInt(p.height), style: TextStyles.numeralXl),
              TextSpan(text: ' m', style: TextStyles.numeralXl.copyWith(fontSize: 26, color: Palette.inkTail, letterSpacing: 0)),
            ]),
            textScaler: TextStyles.capped(context),
            maxLines: 1,
          ),
        ),
        const SizedBox(height: Gap.x5),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (ranked.isNotEmpty) ...[
                Expanded(child: _CountryRanks(ranked, sizeOf)),
                const SizedBox(width: Gap.x3),
              ],
              Expanded(child: _JathraRank(rank: d.jathraRank, total: d.jathraTotal, sizeOf: sizeOf)),
            ],
          ),
        ),
        if (d.challenges.isNotEmpty) ...[
          const SizedBox(height: Gap.x6),
          Text('PART OF', style: TextStyles.label),
          const SizedBox(height: Gap.x2),
          Wrap(
            spacing: Gap.x2,
            runSpacing: Gap.x2,
            children: [for (final id in d.challenges) _Tag(icon: Ph.trophy, label: challengeText[id]?.$1 ?? id)],
          ),
        ],
        const SizedBox(height: Gap.x6),
        Text(d.climbs.isEmpty ? 'YOUR CLIMBS' : 'YOUR CLIMBS · ${d.climbs.length}', style: TextStyles.label),
        const SizedBox(height: Gap.x2),
        if (d.climbs.isEmpty)
          Text('No climbs logged here yet.', style: TextStyles.body.copyWith(color: Palette.ink2))
        else
          for (final c in d.climbs)
            Padding(
              padding: const EdgeInsets.only(bottom: Gap.x3),
              child: _ClimbCard(
                climb: c,
                onEdit: () => _logClimb(context, d, c),
                onDelete: () => _confirmDelete(context, c, d.photoCounts[c.id] ?? 0),
              ),
            ),
        if (photos != null) ...[const SizedBox(height: Gap.x6), photos!],
        if (onReportError != null) ...[
          const SizedBox(height: Gap.x4),
          ListRow(
            title: 'Report an error',
            subtitle: 'Wrong name, height or country',
            icon: Ph.flag,
            onTap: onReportError,
          ),
        ],
      ],
    );
  }

  Future<void> _confirmDelete(BuildContext context, Climb c, int photoCount) async {
    final yes = await showGlassDialog<bool>(
      context,
      builder: (dc) => GlassDialog(
        title: 'Delete this climb?',
        body: photoCount > 0
            ? 'This also deletes its ${photoCount == 1 ? 'photo' : '$photoCount photos'}. You cannot undo this.'
            : 'You cannot undo this.',
        actions: [
          AppButton(
              label: 'Cancel', variant: AppButtonVariant.secondary, fullWidth: true, autofocus: true, onPressed: () => Navigator.pop(dc)),
          AppButton(
              label: 'Delete climb', variant: AppButtonVariant.destructive, fullWidth: true, onPressed: () => Navigator.pop(dc, true)),
        ],
      ),
    );
    if (yes == true) await onDeleteClimb(c);
  }

  Widget _actions(BuildContext context, MountainPageData d, double pad, double safeBottom) => Stack(
        children: [
          // Fade: the page scrolls under the buttons; it takes no touches.
          const Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: [0, .45],
                    colors: [Color(0x000B0D10), Palette.bg],
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(pad, Gap.x8, pad, safeBottom + Gap.x4),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: Gap.maxContent),
                // First climb clears the wishlist (D-005): then one full-width button.
                child: d.climbs.isNotEmpty
                    ? AppButton(label: 'Log another climb', fullWidth: true, onPressed: () => _logClimb(context, d))
                    : Row(
                        children: [
                          _WishlistButton(on: d.wishlisted, onTap: onToggleWishlist),
                          const SizedBox(width: Gap.x3),
                          Expanded(child: AppButton(label: 'Log a climb', fullWidth: true, onPressed: () => _logClimb(context, d))),
                        ],
                      ),
              ),
            ),
          ),
        ],
      );
}

// ---------------- Parts ----------------

/// Hero without content: a plain glass area (peaks without a 3D model, or a model that did not load).
class HeroPlaceholder extends StatelessWidget {
  const HeroPlaceholder({super.key});

  @override
  Widget build(BuildContext context) => const Glass(
        radius: Corners.card,
        child: ExcludeSemantics(child: Center(child: Icon(Ph.mountains, size: Gap.x14, color: Palette.ink3))),
      );
}

/// Hero slot: [hero] or [HeroPlaceholder]. Back button on top.
class _Hero extends StatelessWidget {
  const _Hero({required this.hero});
  final Widget? hero;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 320),
        child: AspectRatio(
          aspectRatio: 4 / 3,
          child: Stack(
            fit: StackFit.expand,
            children: [
              hero ?? const HeroPlaceholder(),
              Positioned(
                top: Gap.x2,
                left: Gap.x2,
                child: Press(
                  onTap: () => Navigator.maybePop(context),
                  radius: Corners.full,
                  label: MaterialLocalizations.of(context).backButtonTooltip,
                  child: Container(
                    width: Gap.tap,
                    height: Gap.tap,
                    decoration: BoxDecoration(
                      color: Palette.scrim, // readable over the 3D model's snow
                      shape: BoxShape.circle,
                      border: Border.all(color: Palette.rim, width: Line.hairline),
                    ),
                    child: Icon(Ph.arrowLeft, size: IconSize.scaled(context, IconSize.md, max: 1.3), color: Palette.ink),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
}

/// "#1 in Malaysia" lines, one per country (border peak: several, smaller numerals).
class _CountryRanks extends StatelessWidget {
  const _CountryRanks(this.ranks, this.sizeOf);
  final List<PeakCountryRank> ranks;
  final double Function(int rank, {required bool jathra}) sizeOf;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: ranks.map((r) => 'Rank ${r.rank} in ${r.name}').join(', '),
      excludeSemantics: true,
      child: GlassCard(
        // Number on top, caption below; border peak: one column per country.
        // Bottom pad: the numeral has empty line space above its glyphs; this evens the visible gap.
        child: Padding(
          padding: const EdgeInsets.only(bottom: 3),
          child: Align(
            alignment: Alignment.bottomLeft,
            child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (final r in ranks)
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text('#${fmtInt(r.rank!)}',
                          style: TextStyles.numeralLg.copyWith(fontSize: sizeOf(r.rank!, jathra: false)), textScaler: TextStyles.capped(context), maxLines: 1),
                    ),
                    Text('in ${r.name}', style: TextStyles.bodySm, maxLines: 1, overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
          ],
        ),
          ),
        ),
      ),
    );
  }
}

/// Numeral size: the Jathra rank is the top tier; every country rank shares the next one.
double Function(int rank, {required bool jathra}) rankSizer(List<int> countryRanks, int? jathraRank) =>
    (rank, {required jathra}) => jathra ? 52.0 : 42.0;

/// "#412 of 3,412 peaks in Jathra" + info button (how ranks work).
class _JathraRank extends StatelessWidget {
  const _JathraRank({required this.rank, required this.total, required this.sizeOf});
  final int? rank;
  final int total;

  final double Function(int rank, {required bool jathra}) sizeOf;

  @override
  Widget build(BuildContext context) => GlassCard(
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Semantics(
              label: rank == null ? 'No rank in Jathra yet' : 'Rank ${fmtInt(rank!)} of ${fmtInt(total)} peaks in Jathra',
              excludeSemantics: true,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(rank == null ? '–' : '#${fmtInt(rank!)}',
                        style: rank == null ? TextStyles.numeralLg : TextStyles.numeralLg.copyWith(fontSize: sizeOf(rank!, jathra: true)),
                        textScaler: TextStyles.capped(context), maxLines: 1),
                  ),
                  Text('of ${fmtInt(total)} in Jathra', style: TextStyles.bodySm, maxLines: 1, overflow: TextOverflow.ellipsis),
                ],
              ),
              ),
            ),
            // 48 dp target reaching into the card padding.
            Positioned(
              top: -Gap.x4,
              right: -Gap.x4,
              child: Press(
                onTap: () => showRankInfo(context),
                radius: Corners.full,
                label: 'How ranks work',
                child: SizedBox.square(
                  dimension: Gap.tap,
                  child: Icon(Ph.info, size: IconSize.scaled(context, IconSize.md, max: 1.3), color: Palette.ink2),
                ),
              ),
            ),
          ],
        ),
      );
}

/// Read-only pill: hairline rim, icon + label.
class _Tag extends StatelessWidget {
  const _Tag({required this.label, this.icon});
  final String label;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Container(
        constraints: const BoxConstraints(minHeight: Gap.x10),
        padding: const EdgeInsets.symmetric(horizontal: Gap.x4),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(Corners.full),
          border: Border.all(color: Palette.rim, width: Line.hairline),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: IconSize.scaled(context, IconSize.sm, max: 1.3), color: Palette.ink2),
              const SizedBox(width: Gap.x2),
            ],
            Flexible(child: Text(label, style: TextStyles.chip)),
          ],
        ),
      );
}

/// One climb: Climbed tick, Self-reported chip, menu; date · route; partners; notes preview (3 lines).
class _ClimbCard extends StatelessWidget {
  const _ClimbCard({required this.climb, required this.onEdit, required this.onDelete});
  final Climb climb;
  final VoidCallback onEdit, onDelete;

  @override
  Widget build(BuildContext context) {
    final c = climb;
    final date = formatPartialDate(c.year, c.month, c.day);
    final title = [date, ?c.route].join(' · ');
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Ph.checkCircle, size: IconSize.scaled(context, IconSize.md, max: 1.3), color: Palette.been),
              const SizedBox(width: Gap.x2),
              Expanded(child: Text('Climbed', style: TextStyles.body.copyWith(color: Palette.been))),
              const _Chip('Self-reported'),
              // Pulls the 48 dp target into the card padding so the dots line up with the text edge.
              Transform.translate(
                offset: const Offset(Gap.x3, 0),
                child: Press(
                  onTap: () => _menu(context, date),
                  radius: Corners.full,
                  label: 'Climb options, $date',
                  child: SizedBox.square(
                    dimension: Gap.tap,
                    child: Icon(Ph.dotsThree, size: IconSize.scaled(context, IconSize.lg, max: 1.3), color: Palette.ink2),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: Gap.x1),
          Text(title, style: TextStyles.headline),
          if (c.partners != null) Text('With ${c.partners}', style: TextStyles.bodySm),
          if (c.notes != null) ...[
            const SizedBox(height: Gap.x2),
            Text(c.notes!, maxLines: 3, overflow: TextOverflow.ellipsis, style: TextStyles.body.copyWith(color: Palette.ink2)),
          ],
        ],
      ),
    );
  }

  void _menu(BuildContext context, String date) => showGlassSheet<void>(
        context,
        title: date,
        builder: (sheet) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ListRow(
              title: 'Edit climb',
              icon: Ph.pencilSimple,
              onTap: () {
                Navigator.pop(sheet);
                onEdit();
              },
            ),
            ListRow(
              title: 'Delete climb',
              icon: Ph.trash,
              iconColor: Palette.danger,
              onTap: () {
                Navigator.pop(sheet);
                onDelete();
              },
            ),
          ],
        ),
      );
}

class _Chip extends StatelessWidget {
  const _Chip(this.label);
  final String label;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: Gap.x3, vertical: Gap.x1),
        decoration: BoxDecoration(
          color: Palette.fillSecondary,
          borderRadius: BorderRadius.circular(Corners.full),
          border: Border.all(color: Palette.rim, width: Line.hairline),
        ),
        child: Text(label, style: TextStyles.bodySm.copyWith(fontSize: 12)),
      );
}

/// Wishlist toggle: star + "Wishlist"; on = amber star + "On Wishlist" (colour and word, not colour only).
class _WishlistButton extends StatelessWidget {
  const _WishlistButton({required this.on, required this.onTap});
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = on ? Palette.wishlist : Palette.ink;
    return Press(
      onTap: onTap,
      radius: Corners.full,
      label: 'Wishlist',
      toggled: on,
      child: AnimatedContainer(
        duration: Motion.of(context, Motion.base),
        curve: Motion.ease,
        constraints: const BoxConstraints(minHeight: 52, minWidth: Gap.tap),
        padding: const EdgeInsets.symmetric(horizontal: Gap.x5),
        decoration: BoxDecoration(
          color: on ? Palette.wishlist.withValues(alpha: .12) : Palette.fillSecondary,
          borderRadius: BorderRadius.circular(Corners.full),
          border: Border.all(color: on ? Palette.wishlist.withValues(alpha: .5) : Palette.rim, width: Line.hairline),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Ph.star, size: IconSize.scaled(context, IconSize.md), color: fg),
            const SizedBox(width: Gap.x2),
            Text(on ? 'On Wishlist' : 'Wishlist', style: TextStyles.button.copyWith(color: fg)),
          ],
        ),
      ),
    );
  }
}
