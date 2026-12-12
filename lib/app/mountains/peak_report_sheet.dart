import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/db/app_db.dart' show Peak;
import '../../design/design.dart';
import 'mountains_tab_view.dart' show fmtInt;

enum PeakReportType { missing, error }

/// Values of the report form. Empty text fields come as null; the caller adds type and peak id.
typedef PeakReportInput = ({String name, String? country, int? heightM, String? note});

/// [onSend] throws this when the server says report_limit_daily.
class PeakReportLimitException implements Exception {}

const peakReportNoteMax = 500;

/// Report an error (type error, [peak] set) or Request this peak (type missing) sheet (T-038).
/// View only: [onSend] stores the report. Guests ([signedIn] false) see a sign-in prompt; "Sign in" pops the sheet, then [onSignIn].
Future<void> showPeakReportSheet(
  BuildContext context, {
  required PeakReportType type,
  Peak? peak,
  String? prefillName,
  required bool signedIn,
  required Future<void> Function(PeakReportInput) onSend,
  VoidCallback? onSignIn,
}) =>
    showGlassSheet<void>(
      context,
      title: type == PeakReportType.error ? 'Report an error' : 'Request this peak',
      builder: (sheet) => signedIn
          ? PeakReportSheet(type: type, peak: peak, prefillName: prefillName, onSend: onSend)
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const GlassBanner(title: 'Sign in to send reports and requests.'),
                const SizedBox(height: Gap.x4),
                AppButton(
                  label: 'Sign in',
                  fullWidth: true,
                  onPressed: () {
                    Navigator.pop(sheet);
                    onSignIn?.call();
                  },
                ),
              ],
            ),
    );

class PeakReportSheet extends StatefulWidget {
  const PeakReportSheet({super.key, required this.type, required this.onSend, this.peak, this.prefillName});
  final PeakReportType type;
  final Peak? peak;
  final String? prefillName;
  final Future<void> Function(PeakReportInput) onSend;

  @override
  State<PeakReportSheet> createState() => _PeakReportSheetState();
}

class _PeakReportSheetState extends State<PeakReportSheet> {
  late final _name = TextEditingController(text: widget.peak?.name ?? widget.prefillName);
  final _country = TextEditingController(), _height = TextEditingController(), _note = TextEditingController();
  bool _busy = false, _sent = false, _nameError = false, _heightError = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _country.dispose();
    _height.dispose();
    _note.dispose();
    super.dispose();
  }

  String? _text(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();

  Future<void> _send() async {
    final name = _text(_name);
    final h = int.tryParse(_height.text.trim());
    final heightBad = _height.text.trim().isNotEmpty && (h == null || h < 1 || h > 9000);
    setState(() {
      _nameError = name == null;
      _heightError = heightBad;
    });
    if (name == null || heightBad) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.onSend((name: name, country: _text(_country), heightM: h, note: _text(_note)));
      if (mounted) {
        setState(() {
          _busy = false;
          _sent = true;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = e is PeakReportLimitException
              ? 'You sent 10 reports today. Try again tomorrow.'
              : 'The report did not send. Check your connection and try again.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: AnimatedSwitcher(
          duration: Motion.of(context, Motion.base),
          switchInCurve: Motion.ease,
          child: _sent ? _thanks(context) : _form(context),
        ),
      );

  Widget _form(BuildContext context) {
    final isError = widget.type == PeakReportType.error;
    final peak = widget.peak;
    return Column(
      key: const ValueKey('form'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (isError && peak != null) ...[
          Text('${peak.name} · ${fmtInt(peak.height)} m', style: TextStyles.bodySm),
          const SizedBox(height: Gap.x2),
        ],
        Flexible(
          child: SingleChildScrollView(
            physics: const ClampingScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: Gap.x2),
                AppTextField(
                  label: 'Name',
                  requiredMark: '(required)',
                  controller: _name,
                  enabled: !_busy,
                  errorText: _nameError ? 'Enter the peak name' : null,
                  textInputAction: TextInputAction.next,
                  inputFormatters: [LengthLimitingTextInputFormatter(200)],
                ),
                const SizedBox(height: Gap.x4),
                AppTextField(
                  label: 'Country',
                  requiredMark: '(optional)',
                  controller: _country,
                  enabled: !_busy,
                  textInputAction: TextInputAction.next,
                  inputFormatters: [LengthLimitingTextInputFormatter(100)],
                ),
                const SizedBox(height: Gap.x4),
                AppTextField(
                  label: isError ? 'Correct height (m)' : 'Height (m)',
                  requiredMark: '(optional)',
                  controller: _height,
                  enabled: !_busy,
                  errorText: _heightError ? 'Enter 1 to 9000' : null,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.next,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(5)],
                ),
                const SizedBox(height: Gap.x4),
                AppTextField(
                  label: 'Note',
                  requiredMark: '(optional)',
                  controller: _note,
                  enabled: !_busy,
                  minLines: 3,
                  maxLines: 5,
                  keyboardType: TextInputType.multiline,
                  textInputAction: TextInputAction.newline,
                  inputFormatters: [LengthLimitingTextInputFormatter(peakReportNoteMax)],
                ),
                const SizedBox(height: Gap.x1),
                ValueListenableBuilder<TextEditingValue>(
                  valueListenable: _note,
                  builder: (_, v, _) => Text(
                    '${fmtInt(v.text.length)} / $peakReportNoteMax',
                    textAlign: TextAlign.end,
                    style: TextStyles.bodySm.copyWith(color: v.text.length >= peakReportNoteMax ? Palette.danger : null),
                    semanticsLabel: '${v.text.length} of $peakReportNoteMax characters',
                  ),
                ),
              ],
            ),
          ),
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: Gap.x3),
            child: Semantics(
              liveRegion: true,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Ph.warningCircle, size: IconSize.scaled(context, IconSize.sm), color: Palette.danger),
                  const SizedBox(width: Gap.x1),
                  Expanded(child: Text(_error!, style: TextStyles.bodySm.copyWith(color: Palette.danger))),
                ],
              ),
            ),
          ),
        const SizedBox(height: Gap.x4),
        // Busy = disabled + "Sending…" (AppButton has no label swap). Drag-dismiss is not blocked (showGlassSheet has no option).
        AppButton(
          label: _busy ? 'Sending…' : (isError ? 'Send report' : 'Send request'),
          fullWidth: true,
          onPressed: _busy ? null : _send,
        ),
        const SizedBox(height: Gap.x2),
        Text('We do not send your location.', textAlign: TextAlign.center, style: TextStyles.bodySm),
      ],
    );
  }

  Widget _thanks(BuildContext context) => Column(
        key: const ValueKey('thanks'),
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            liveRegion: true,
            child: Row(
              children: [
                Icon(Ph.checkCircle, size: IconSize.scaled(context, IconSize.md), color: Palette.been),
                const SizedBox(width: Gap.x2),
                Text('Thank you', style: TextStyles.headline),
              ],
            ),
          ),
          const SizedBox(height: Gap.x2),
          Text('We read every report. It may take a while before a peak changes.',
              style: TextStyles.body.copyWith(color: Palette.ink2)),
          const SizedBox(height: Gap.x4),
          AppButton(label: 'Done', fullWidth: true, onPressed: () => Navigator.pop(context)),
        ],
      );
}
