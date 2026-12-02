import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/place_status.dart';
import '../../design/components/app_button.dart';
import '../../design/components/app_pressable.dart';
import '../../design/components/app_text_field.dart';
import '../../design/tokens/colors.dart';
import '../../design/tokens/motion.dart';
import '../../design/tokens/spacing.dart';
import '../../design/tokens/status.dart';
import '../../design/tokens/typography.dart';
import '../widgets/round_icon_button.dart';
import 'country_sheet_rules.dart';

typedef DetailsCallback = void Function({
  int? year,
  int? visits,
  String? notes,
});

/// Opens the country sheet. Callbacks fire on each change; the Builder saves them.
Future<void> showCountrySheet(
  BuildContext context, {
  required String iso3,
  required String name,
  required PlaceStatus? status,
  int? year,
  int visits = 0,
  String notes = '',
  required void Function(PlaceStatus) onStatus,
  required VoidCallback onClear,
  required DetailsCallback onDetails,
}) {
  final c = AppColors.of(context);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: c.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.lg)),
    ),
    builder: (_) => CountrySheetView(
      iso3: iso3,
      name: name,
      status: status,
      year: year,
      visits: visits,
      notes: notes,
      onStatus: onStatus,
      onClear: onClear,
      onDetails: onDetails,
    ),
  );
}

class CountrySheetView extends StatefulWidget {
  const CountrySheetView({
    super.key,
    required this.iso3,
    required this.name,
    required this.status,
    this.year,
    this.visits = 0,
    this.notes = '',
    required this.onStatus,
    required this.onClear,
    required this.onDetails,
  });

  final String iso3;
  final String name;
  final PlaceStatus? status;
  final int? year;
  final int visits;
  final String notes;
  final void Function(PlaceStatus) onStatus;
  final VoidCallback onClear;
  final DetailsCallback onDetails;

  @override
  State<CountrySheetView> createState() => _CountrySheetViewState();
}

class _CountrySheetViewState extends State<CountrySheetView> {
  late PlaceStatus? _status = widget.status == PlaceStatus.unmarked
      ? null
      : widget.status;
  late int _visits = widget.visits;
  late final _year = TextEditingController(text: widget.year?.toString() ?? '');
  late final _notes = TextEditingController(text: widget.notes);
  final _now = DateTime.now().toUtc().year; // the repository checks the UTC year
  String? _yearError;

  @override
  void dispose() {
    _year.dispose();
    _notes.dispose();
    super.dispose();
  }

  void _setStatus(PlaceStatus s) {
    setState(() {
      // First mark: show 1 visit. The Builder saves the default.
      if (_status == null && _visits == 0) _visits = 1;
      _status = s;
    });
    widget.onStatus(s);
  }

  void _setVisits(int v) {
    setState(() => _visits = v);
    widget.onDetails(visits: v);
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final pad = Space.screenPadding(MediaQuery.sizeOf(context).width);
    final big = MediaQuery.textScalerOf(context).scale(14) > 18;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(pad, 0, pad, Space.s24),
        child: Center(
          child: ConstrainedBox(
            key: Key('country-sheet-${widget.iso3}'),
            constraints: const BoxConstraints(maxWidth: Space.maxContentWidth),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(
                          widget.name,
                          style: AppType.title.copyWith(color: c.text),
                        ),
                      ),
                    ),
                    if (_status != null)
                      AppButton(
                        label: 'Clear',
                        variant: AppButtonVariant.text,
                        onPressed: () {
                          setState(() => _status = null);
                          widget.onClear();
                        },
                      ),
                  ],
                ),
                const SizedBox(height: Space.s16),
                _statusButtons(big),
                const SizedBox(height: Space.s24),
                AppTextField(
                  label: 'Year visited',
                  controller: _year,
                  keyboardType: TextInputType.number,
                  helperText: 'Optional. Leave empty to keep the year.',
                  errorText: _yearError,
                  onChanged: (t) {
                    final e = yearError(t, _now);
                    setState(() => _yearError = e);
                    if (e == null && t.trim().isNotEmpty) {
                      widget.onDetails(year: int.parse(t.trim()));
                    }
                  },
                ),
                const SizedBox(height: Space.s16),
                _visitsRow(c),
                const SizedBox(height: Space.s16),
                _notesField(c),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _statusButtons(bool big) {
    const items = [
      (PlaceStatus.been, StatusKind.been, 'Been'),
      (PlaceStatus.lived, StatusKind.lived, 'Lived'),
      (PlaceStatus.wishlist, StatusKind.wishlist, 'Wishlist'),
    ];
    final buttons = [
      for (final (s, k, label) in items)
        _StatusButton(
          kind: k,
          label: label,
          selected: _status == s,
          horizontal: big,
          onTap: () => _setStatus(s),
        ),
    ];
    if (big) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final b in buttons) ...[
            b,
            if (b != buttons.last) const SizedBox(height: Space.s8),
          ],
        ],
      );
    }
    return Row(
      children: [
        for (final b in buttons) ...[
          Expanded(child: b),
          if (b != buttons.last) const SizedBox(width: Space.s8),
        ],
      ],
    );
  }

  Widget _visitsRow(AppColors c) {
    return Row(
      children: [
        Expanded(
          child: ExcludeSemantics(
            child: Text('Visits', style: AppType.label.copyWith(color: c.text)),
          ),
        ),
        RoundIconButton(
          icon: Icons.remove_rounded,
          label: 'Fewer visits',
          onPressed: _visits > 0 ? () => _setVisits(_visits - 1) : null,
        ),
        ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 56),
          child: Semantics(
            liveRegion: true,
            label: 'Visits: $_visits',
            excludeSemantics: true,
            child: Text(
              '$_visits',
              textAlign: TextAlign.center,
              style: AppType.subtitle.copyWith(color: c.text),
            ),
          ),
        ),
        RoundIconButton(
          icon: Icons.add_rounded,
          label: 'More visits',
          onPressed: _visits < maxVisits ? () => _setVisits(_visits + 1) : null,
        ),
      ],
    );
  }

  Widget _notesField(AppColors c) {
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: _notes,
      builder: (_, v, _) {
        final n = v.text.length;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ExcludeSemantics(
              child: Text(
                'Notes',
                style: AppType.label.copyWith(color: c.text),
              ),
            ),
            const SizedBox(height: Space.s8),
            Semantics(
              label: 'Notes',
              child: TextField(
                controller: _notes,
                minLines: 3,
                maxLines: 8,
                keyboardType: TextInputType.multiline,
                textInputAction: TextInputAction.newline,
                inputFormatters: [LengthLimitingTextInputFormatter(maxNotes)],
                style: AppType.body.copyWith(color: c.text),
                cursorColor: c.text,
                // The empty string clears the note. Null would keep it.
                onChanged: (t) => widget.onDetails(notes: t),
                decoration: InputDecoration(
                  filled: true,
                  fillColor: c.surface,
                  counterText: '',
                  contentPadding: const EdgeInsets.all(Space.s16),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(Radii.sm),
                    borderSide: BorderSide(color: c.outlineStrong),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(Radii.sm),
                    borderSide: BorderSide(color: c.focusRing, width: 2),
                  ),
                ),
              ),
            ),
            if (n >= notesCounterAt)
              Padding(
                padding: const EdgeInsets.only(top: Space.s4),
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    '$n of $maxNotes characters',
                    style: AppType.caption.copyWith(color: c.textMuted),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Large status button. Selected = border + tint + check badge + semantics, not colour alone.
class _StatusButton extends StatelessWidget {
  const _StatusButton({
    required this.kind,
    required this.label,
    required this.selected,
    required this.horizontal,
    required this.onTap,
  });

  final StatusKind kind;
  final String label;
  final bool selected;
  final bool horizontal;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final style = StatusStyle.of(kind);
    final color = style.color(c.brightness);
    final icon = Icon(style.icon, size: Space.iconSize, color: color);
    final text = Text(
      label,
      textAlign: TextAlign.center,
      style: AppType.label.copyWith(
        color: c.text,
        fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
      ),
    );
    final badge = AnimatedOpacity(
      opacity: selected ? 1 : 0,
      duration: Motion.of(context, Motion.fast),
      child: Icon(Icons.check_rounded, size: 16, color: c.text),
    );
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 72),
        child: AppPressable(
          onTap: onTap,
          radius: Radii.md,
          fill: selected
              ? Color.alphaBlend(color.withValues(alpha: .12), c.surface)
              : c.surface,
          border: BorderSide(color: selected ? color : c.outline, width: 2),
          child: Padding(
            padding: const EdgeInsets.all(Space.s12),
            child: horizontal
                ? Row(
                    children: [
                      icon,
                      const SizedBox(width: Space.s12),
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: text,
                        ),
                      ),
                      badge,
                    ],
                  )
                : Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [const SizedBox(width: 16), icon, badge],
                      ),
                      const SizedBox(height: Space.s4),
                      text,
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
