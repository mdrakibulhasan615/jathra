import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/db/app_db.dart' show Climb;
import '../../data/peaks_repository.dart';
import '../../design/design.dart';
import 'climb_format.dart';
import 'mountains_tab_view.dart' show fmtInt;

/// Values of the climb form. Empty text fields come as null.
typedef ClimbInput = ({int year, int? month, int? day, String? route, String? partners, String? notes});

/// Log a climb ([initial] null) or Edit climb sheet (T-036, D-005). View only: no DB calls.
/// [onSave] stores the values; a throw shows "did not save" and keeps the form.
/// After a new climb is saved: if [offer] (countries not Been/Lived, (id, name)) is not empty, the same sheet asks
/// "Mark `<country>` as Been?" (border peak: pick which). [onMarkBeen] marks it. Never marks by itself.
Future<void> showClimbSheet(
  BuildContext context, {
  required String peakName,
  required int height,
  Climb? initial,
  required Future<void> Function(ClimbInput values) onSave,
  List<(String, String)> offer = const [],
  Future<void> Function(String countryId)? onMarkBeen,
}) =>
    showGlassSheet<void>(
      context,
      title: initial == null ? 'Log a climb' : 'Edit climb',
      builder: (_) => ClimbSheet(
        peakName: peakName,
        height: height,
        initial: initial,
        onSave: onSave,
        offer: initial == null && onMarkBeen != null ? offer : const [],
        onMarkBeen: onMarkBeen,
      ),
    );

/// Body of the climb sheet: form step, then the optional "Mark as Been?" step. Pops the sheet when done.
class ClimbSheet extends StatefulWidget {
  const ClimbSheet({
    super.key,
    required this.peakName,
    required this.height,
    required this.onSave,
    this.initial,
    this.offer = const [],
    this.onMarkBeen,
  });
  final String peakName;
  final int height;
  final Climb? initial;
  final Future<void> Function(ClimbInput values) onSave;
  final List<(String, String)> offer;
  final Future<void> Function(String countryId)? onMarkBeen;

  @override
  State<ClimbSheet> createState() => _ClimbSheetState();
}

class _ClimbSheetState extends State<ClimbSheet> {
  late int? _year = widget.initial?.year, _month = widget.initial?.month, _day = widget.initial?.day;
  late final _route = TextEditingController(text: widget.initial?.route);
  late final _partners = TextEditingController(text: widget.initial?.partners);
  late final _notes = TextEditingController(text: widget.initial?.notes);
  bool _yearError = false, _busy = false, _offering = false;
  String? _error;

  @override
  void dispose() {
    _route.dispose();
    _partners.dispose();
    _notes.dispose();
    super.dispose();
  }

  String? _text(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();

  Future<void> _save() async {
    final year = _year;
    if (year == null) return setState(() => _yearError = true);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.onSave(
          (year: year, month: _month, day: _day, route: _text(_route), partners: _text(_partners), notes: _text(_notes)));
      if (!mounted) return;
      if (widget.offer.isEmpty) return Navigator.pop(context);
      setState(() {
        _busy = false;
        _offering = true;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = 'The climb did not save. Try again.';
        });
      }
    }
  }

  Future<void> _mark(String id) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.onMarkBeen!(id);
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = 'The country did not save. Try again.';
        });
      }
    }
  }

  /// One-choice picker in a second sheet. [none]: label of the "not set" row (result 0). Null = dismissed.
  Future<int?> _pick(String title, List<(int, String)> items, int? selected, {String? none}) => showGlassSheet<int>(
        context,
        title: title,
        builder: (sheet) => ListView(
          shrinkWrap: true,
          padding: EdgeInsets.zero,
          children: [
            for (final (v, label) in [if (none != null) (0, none), ...items])
              ListRow(
                title: label,
                semantics: v == (selected ?? 0) ? '$label, selected' : label,
                trailing: v == (selected ?? 0)
                    ? Icon(Ph.checkCircle, size: IconSize.scaled(context, IconSize.md), color: Palette.ink)
                    : null,
                onTap: () => Navigator.pop(sheet, v),
              ),
          ],
        ),
      );

  void _fixDay() {
    // Day needs a month; a day past the month end (31 -> February) is dropped.
    if (_month == null || (_day != null && _day! > daysInMonth(_year ?? 2000, _month!))) _day = null;
  }

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
        duration: Motion.of(context, Motion.base),
        switchInCurve: Motion.ease,
        child: _offering ? _offer(context) : _form(context),
      );

  Widget _form(BuildContext context) {
    final now = DateTime.now().year;
    return Column(
      key: const ValueKey('form'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('${widget.peakName} · ${fmtInt(widget.height)} m', style: TextStyles.bodySm),
        const SizedBox(height: Gap.x2),
        Flexible(
          child: SingleChildScrollView(
            physics: const ClampingScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: Gap.x2),
                Text('WHEN', style: TextStyles.label),
                const SizedBox(height: Gap.x2),
                Row(
                  children: [
                    Expanded(
                      flex: 4,
                      child: _PickField(
                        label: 'Year',
                        value: _year?.toString(),
                        error: _yearError,
                        onTap: () async {
                          final v = await _pick('Year', [for (var y = now + 1; y >= 1900; y--) (y, '$y')], _year);
                          if (v == null) return;
                          setState(() {
                            _year = v;
                            _yearError = false;
                            _fixDay();
                          });
                        },
                      ),
                    ),
                    const SizedBox(width: Gap.x2),
                    Expanded(
                      flex: 5,
                      child: _PickField(
                        label: 'Month',
                        value: _month == null ? null : monthNames[_month! - 1],
                        onTap: () async {
                          final v = await _pick('Month', [for (var m = 1; m <= 12; m++) (m, monthNames[m - 1])], _month,
                              none: 'No month');
                          if (v == null) return;
                          setState(() {
                            _month = v == 0 ? null : v;
                            _fixDay();
                          });
                        },
                      ),
                    ),
                    const SizedBox(width: Gap.x2),
                    Expanded(
                      flex: 4,
                      child: _PickField(
                        label: 'Day',
                        value: _day?.toString(),
                        // Day needs a month first.
                        onTap: _month == null
                            ? null
                            : () async {
                                final n = daysInMonth(_year ?? 2000, _month!);
                                final v = await _pick('Day', [for (var d = 1; d <= n; d++) (d, '$d')], _day, none: 'No day');
                                if (v != null) setState(() => _day = v == 0 ? null : v);
                              },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: Gap.x2),
                Semantics(
                  liveRegion: _yearError,
                  child: Text(
                    _yearError ? 'Pick the year of the climb.' : 'Year is required. Month and day are optional.',
                    style: TextStyles.bodySm.copyWith(color: _yearError ? Palette.danger : Palette.ink2),
                  ),
                ),
                const SizedBox(height: Gap.x5),
                AppTextField(
                  label: 'Route',
                  requiredMark: '(optional)',
                  controller: _route,
                  textInputAction: TextInputAction.next,
                  inputFormatters: [LengthLimitingTextInputFormatter(DriftPeaksRepository.maxRoute)],
                ),
                const SizedBox(height: Gap.x4),
                AppTextField(
                  label: 'Partners',
                  requiredMark: '(optional)',
                  controller: _partners,
                  textInputAction: TextInputAction.next,
                  inputFormatters: [LengthLimitingTextInputFormatter(DriftPeaksRepository.maxPartners)],
                ),
                const SizedBox(height: Gap.x4),
                AppTextField(
                  label: 'Notes',
                  requiredMark: '(optional)',
                  controller: _notes,
                  minLines: 3,
                  maxLines: 6,
                  keyboardType: TextInputType.multiline,
                  textInputAction: TextInputAction.newline,
                  inputFormatters: [LengthLimitingTextInputFormatter(DriftPeaksRepository.maxNotes)],
                ),
                const SizedBox(height: Gap.x1),
                ValueListenableBuilder<TextEditingValue>(
                  valueListenable: _notes,
                  builder: (_, v, _) => Text(
                    '${fmtInt(v.text.length)} / ${fmtInt(DriftPeaksRepository.maxNotes)}',
                    textAlign: TextAlign.end,
                    style: TextStyles.bodySm,
                    semanticsLabel: '${v.text.length} of ${DriftPeaksRepository.maxNotes} characters',
                  ),
                ),
              ],
            ),
          ),
        ),
        if (_error != null) _ErrorLine(_error!),
        const SizedBox(height: Gap.x4),
        Row(
          children: [
            Expanded(
              child: AppButton(
                label: 'Cancel',
                variant: AppButtonVariant.secondary,
                onPressed: _busy ? null : () => Navigator.pop(context),
              ),
            ),
            const SizedBox(width: Gap.x3),
            Expanded(
              child: AppButton(label: widget.initial == null ? 'Save climb' : 'Save changes', loading: _busy, onPressed: _save),
            ),
          ],
        ),
      ],
    );
  }

  Widget _offer(BuildContext context) {
    final one = widget.offer.length == 1;
    final when = formatPartialDate(_year!, _month, _day);
    return Column(
      key: const ValueKey('offer'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          liveRegion: true,
          child: Row(
            children: [
              Icon(Ph.checkCircle, size: IconSize.scaled(context, IconSize.md), color: Palette.been),
              const SizedBox(width: Gap.x2),
              Text('Climb saved', style: TextStyles.body.copyWith(color: Palette.been)),
            ],
          ),
        ),
        const SizedBox(height: Gap.x4),
        Text(one ? 'Mark ${widget.offer[0].$2} as Been?' : 'Mark a country as Been?', style: TextStyles.headline),
        const SizedBox(height: Gap.x2),
        Text(
          one
              ? 'You climbed ${widget.peakName} in $when. ${widget.offer[0].$2} is not on your map yet.'
              : '${widget.peakName} is on a border. Pick the country you climbed it from.',
          style: TextStyles.body.copyWith(color: Palette.ink2),
        ),
        const SizedBox(height: Gap.x4),
        if (one)
          AppButton(label: 'Mark ${widget.offer[0].$2} as Been', fullWidth: true, loading: _busy, onPressed: () => _mark(widget.offer[0].$1))
        else
          Flexible(
            child: ListView(
              shrinkWrap: true,
              padding: EdgeInsets.zero,
              children: [
                for (final (id, name) in widget.offer)
                  ListRow(
                    title: name,
                    icon: Ph.checkCircle,
                    iconColor: Palette.been,
                    semantics: 'Mark $name as Been',
                    onTap: _busy ? null : () => _mark(id),
                  ),
              ],
            ),
          ),
        if (_error != null) _ErrorLine(_error!),
        const SizedBox(height: Gap.x3),
        AppButton(
          label: 'Not now',
          variant: AppButtonVariant.secondary,
          fullWidth: true,
          onPressed: _busy ? null : () => Navigator.pop(context),
        ),
      ],
    );
  }
}

class _ErrorLine extends StatelessWidget {
  const _ErrorLine(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: Gap.x3),
        child: Semantics(
          liveRegion: true,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Ph.warningCircle, size: IconSize.scaled(context, IconSize.sm), color: Palette.danger),
              const SizedBox(width: Gap.x1),
              Expanded(child: Text(text, style: TextStyles.bodySm.copyWith(color: Palette.danger))),
            ],
          ),
        ),
      );
}

/// Picker box: value (or the label dimmed as a hint) + caret, opens a list sheet. Null [onTap] = disabled.
class _PickField extends StatelessWidget {
  const _PickField({required this.label, required this.value, required this.onTap, this.error = false});
  final String label;
  final String? value;
  final VoidCallback? onTap;
  final bool error;

  @override
  Widget build(BuildContext context) {
    final on = onTap != null;
    return Press(
      onTap: onTap,
      radius: Corners.md,
      label: '$label: ${value ?? 'not set'}${error ? ', required' : ''}',
      child: Container(
        constraints: const BoxConstraints(minHeight: Gap.x14),
        padding: const EdgeInsets.symmetric(horizontal: Gap.x3),
        decoration: BoxDecoration(
          color: Palette.fillSecondary,
          borderRadius: BorderRadius.circular(Corners.md),
          border: Border.all(
            color: error ? Palette.danger : on ? Palette.rimStrong : Palette.rim,
            width: error ? Line.focus : Line.hairline,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                value ?? label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyles.body.copyWith(color: !on ? Palette.inkDisabled : value == null ? Palette.ink3 : Palette.ink),
              ),
            ),
            Icon(Ph.caretDown, size: IconSize.scaled(context, IconSize.sm, max: 1.3), color: on ? Palette.ink2 : Palette.inkDisabled),
          ],
        ),
      ),
    );
  }
}
