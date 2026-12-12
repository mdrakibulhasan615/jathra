// T-047 report dialog (user), T-050 also for photos.
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../design/design.dart';
import '../../social/friends_remote.dart';
import '../../sync/sync.dart';
import '../account/account_views.dart';
import '../safe_error.dart';

/// Fixed text for a failed server call.
String failText(Object e) =>
    mapAuthError(e) == AuthErrorKind.network ? AuthErrorText.offline : AuthErrorText.unknown;

/// Reason and note. Pops true after [send] succeeds; an error keeps the input.
class ReportDialog extends StatefulWidget {
  const ReportDialog({
    super.key,
    required this.title,
    required this.body,
    required this.action,
    required this.notFound,
    required this.send,
  });

  /// [notFound] = text when the reported item is gone or hidden.
  final String title, body, action, notFound;
  final Future<void> Function(ReportReason reason, String? note) send;

  @override
  State<ReportDialog> createState() => _ReportDialogState();
}

class _ReportDialogState extends State<ReportDialog> {
  final _note = TextEditingController();
  ReportReason? _reason;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final reason = _reason;
    if (reason == null || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final note = _note.text.trim();
      await widget.send(reason, note.isEmpty ? null : note);
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      debugPrint('Report: ${safeError(e)}');
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = switch (e) {
          FriendRequestException(error: FriendRequestError.reportLimit) =>
            'You sent many reports today. Try again tomorrow.',
          FriendRequestException(error: FriendRequestError.notFound) => widget.notFound,
          _ => failText(e),
        };
      });
    }
  }

  static String _label(ReportReason r) => switch (r) {
        ReportReason.spam => 'Spam',
        ReportReason.harassment => 'Harassment',
        ReportReason.inappropriate => 'Inappropriate content',
        ReportReason.other => 'Other',
      };

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: !_busy,
        child: GlassDialog(
          title: widget.title,
          body: widget.body,
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              RadioGroup<ReportReason>(
                groupValue: _reason,
                onChanged: (v) {
                  if (!_busy) setState(() => _reason = v);
                },
                child: Column(
                  children: [
                    for (final r in ReportReason.values)
                      RadioListTile<ReportReason>(
                        value: r,
                        enabled: !_busy,
                        contentPadding: EdgeInsets.zero,
                        title: Text(_label(r), style: TextStyles.body),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: Gap.x2),
              AppTextField(
                label: 'Note (optional)',
                controller: _note,
                enabled: !_busy,
                minLines: 2,
                maxLines: 4,
                helperText: 'Up to 500 characters',
                // Code points, as the DB char_length counts them; not grapheme clusters.
                inputFormatters: [
                  TextInputFormatter.withFunction((old, value) {
                    if (value.text.runes.length <= 500) return value;
                    if (old.text.runes.length >= 500) return old;
                    final text = String.fromCharCodes(value.text.runes.take(500));
                    return TextEditingValue(text: text, selection: TextSelection.collapsed(offset: text.length));
                  }),
                ],
              ),
              ErrorLine(_error),
            ],
          ),
          actions: [
            AppButton(
              label: 'Cancel',
              variant: AppButtonVariant.secondary,
              fullWidth: true,
              autofocus: true,
              onPressed: _busy ? null : () => Navigator.of(context).pop(false),
            ),
            AppButton(
              label: widget.action,
              icon: Ph.flag,
              variant: AppButtonVariant.destructive,
              fullWidth: true,
              loading: _busy,
              onPressed: _reason == null ? null : () => unawaited(_submit()),
            ),
          ],
        ),
      );
}
