import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/db/app_db.dart' show Peak;
import '../account/sign_in_flow.dart';
import '../app_scope.dart';
import '../safe_error.dart';
import 'peak_report_sheet.dart';

/// Opens the report sheet and sends the report online (T-038, no local copy). Guests get the sign-in prompt.
Future<void> openPeakReport(BuildContext context, {required PeakReportType type, Peak? peak, String? prefillName}) {
  final account = AppScope.of(context).account;
  return showPeakReportSheet(
    context,
    type: type,
    peak: peak,
    prefillName: prefillName,
    signedIn: account?.userId != null,
    onSignIn: account == null ? null : () => unawaited(openSignIn(context, account)),
    onSend: (v) async {
      try {
        await Supabase.instance.client.from('peak_reports').insert({
          'type': type.name,
          'peak_id': ?peak?.id,
          'name': v.name,
          'country': v.country,
          'height_m': v.heightM,
          'note': v.note,
        }).timeout(const Duration(seconds: 30));
      } on PostgrestException catch (e) {
        debugPrint('Peak report: ${safeError(e)}');
        if (e.code == 'P0001' && e.message == 'report_limit_daily') throw PeakReportLimitException();
        rethrow;
      } catch (e) {
        debugPrint('Peak report: ${safeError(e)}');
        rethrow;
      }
    },
  );
}
