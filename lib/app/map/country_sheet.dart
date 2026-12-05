import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/place_status.dart';
import '../../design/design.dart';
import 'country_sheet_rules.dart';

typedef DetailsCallback = void Function({
  int? year,
  int? visits,
  String? notes,
});

/// Opens the country sheet (glass sheet, title = country name). Callbacks fire on each change; the Builder saves them.
/// [onMapTap] runs when a tap on the map above closes the sheet (the map gets that tap too).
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
  VoidCallback? onMapTap,
  Widget? photos,
}) => showGlassSheet<void>(
  context,
  title: name,
  closeLabel: 'Close $name',
  passThroughTaps: true,
  onOutsideTap: onMapTap,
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
    photos: photos,
  ),
);

/// Sheet body: status chips, year, visits stepper, notes. Scrolls inside the sheet.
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
    this.photos,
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

  /// Optional photos section under the notes (PhotoGallery, T-012).
  final Widget? photos;

  @override
  State<CountrySheetView> createState() => _CountrySheetViewState();
}

class _CountrySheetViewState extends State<CountrySheetView> {
  late PlaceStatus? _status = widget.status == PlaceStatus.unmarked ? null : widget.status;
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

  static const _items = [
    (PlaceStatus.been, StatusKind.been, 'Been'),
    (PlaceStatus.lived, StatusKind.lived, 'Lived'),
    (PlaceStatus.wishlist, StatusKind.wishlist, 'Wishlist'),
  ];

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      key: Key('country-sheet-${widget.iso3}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Clear sits on the label line, so the chips keep one row at normal text size.
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: Gap.tap),
            child: Row(
              children: [
                const Expanded(child: ExcludeSemantics(child: Text('STATUS', style: TextStyles.label))),
                if (_status != null)
                  AppButton(
                    label: 'Clear',
                    icon: Ph.x,
                    variant: AppButtonVariant.text,
                    onPressed: () {
                      setState(() => _status = null);
                      widget.onClear();
                    },
                  ),
              ],
            ),
          ),
          // Status = colour + icon + word; selected = lighter glass + strong rim + TalkBack "selected".
          Wrap(
            spacing: Gap.x2,
            children: [
              for (final (s, k, label) in _items)
                PillChip(
                  label: label,
                  icon: StatusStyle.of(k).icon,
                  iconColor: StatusStyle.of(k).color0,
                  selected: _status == s,
                  onTap: () => _setStatus(s),
                ),
            ],
          ),
          const SizedBox(height: Gap.x6),
          AppTextField(
            label: 'Year visited',
            controller: _year,
            keyboardType: TextInputType.number,
            helperText: 'Optional. Leave empty to keep the year.',
            errorText: _yearError,
            onChanged: (t) {
              final e = yearError(t, _now);
              setState(() => _yearError = e);
              if (e == null && t.trim().isNotEmpty) widget.onDetails(year: int.parse(t.trim()));
            },
          ),
          const SizedBox(height: Gap.x5),
          _visitsRow(context),
          const SizedBox(height: Gap.x5),
          _notesField(),
          if (widget.photos case final p?) ...[const SizedBox(height: Gap.x6), p],
        ],
      ),
    );
  }

  Widget _visitsRow(BuildContext context) {
    return Row(
      children: [
        Expanded(child: ExcludeSemantics(child: Text('Visits', style: TextStyles.body))),
        _StepButton(
          icon: Ph.minus,
          label: 'Fewer visits',
          onTap: _visits > 0 ? () => _setVisits(_visits - 1) : null,
        ),
        ConstrainedBox(
          constraints: const BoxConstraints(minWidth: Gap.x14),
          child: Semantics(
            liveRegion: true,
            label: 'Visits: $_visits',
            excludeSemantics: true,
            child: Text(
              '$_visits',
              textAlign: TextAlign.center,
              textScaler: TextStyles.capped(context),
              style: TextStyles.numeralMd,
            ),
          ),
        ),
        _StepButton(
          icon: Ph.plus,
          label: 'More visits',
          onTap: _visits < maxVisits ? () => _setVisits(_visits + 1) : null,
        ),
      ],
    );
  }

  Widget _notesField() {
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: _notes,
      builder: (_, v, _) {
        final n = v.text.length;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppTextField(
              label: 'Notes',
              controller: _notes,
              minLines: 3,
              maxLines: 8,
              keyboardType: TextInputType.multiline,
              textInputAction: TextInputAction.newline,
              inputFormatters: [LengthLimitingTextInputFormatter(maxNotes)],
              // The empty string clears the note. Null would keep it.
              onChanged: (t) => widget.onDetails(notes: t),
            ),
            if (n >= notesCounterAt)
              Padding(
                padding: const EdgeInsets.only(top: Gap.x1),
                child: Semantics(
                  liveRegion: true,
                  child: Text('$n of $maxNotes characters', style: TextStyles.bodySm),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// 48 dp round stepper button: 10% white + hairline rim. Off = dim icon (and TalkBack "disabled").
class _StepButton extends StatelessWidget {
  const _StepButton({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final on = onTap != null;
    return Press(
      onTap: onTap,
      radius: Corners.full,
      label: label,
      child: Container(
        width: Gap.tap,
        height: Gap.tap,
        decoration: BoxDecoration(
          color: on ? Palette.fillSecondary : const Color(0x00FFFFFF),
          shape: BoxShape.circle,
          border: Border.all(color: Palette.rim, width: Line.hairline),
        ),
        child: Icon(icon, size: IconSize.scaled(context, IconSize.md, max: 1.3), color: on ? Palette.ink : Palette.inkDisabled),
      ),
    );
  }
}
