---
id: T-038
title: Missing peak requests and error reports
status: DONE
milestone: POST_MVP
complexity: normal
tdd: true
ui: true
review: true
designer_codes: false
external: []
depends_on: [T-035, T-036]
completed: 2026-12-06
fix_loops: 1
---
✅ DONE 2026-12-06

# T-038 Missing peak requests and error reports

## Goal
MTN-05. Decision: wayfinder/mountains/D-008.DONE.md.

## Acceptance criteria
- [x] Migration: peak_reports (type missing|error, peak id for error, name, country, height, note <= 500, user, created_at); insert own rows only, no user reads; no location field.
- [x] Server limit 10 reports per user per day (trigger); clear error in app.
- [x] Entry points: mountain page "Report an error"; empty search "Request this peak". Guests see "Sign in to send".
- [x] PGlite tests: owner insert, stranger read denied, signed-out denied, 11th report denied. Migration pushed only after developer says yes.

## Plan (Planner if high, else CEO)
- Migration supabase/migrations/20261209000100_m2_peak_reports.sql: table peak_reports(id uuid pk, user_id default auth.uid(), type check missing|error, peak_id text null (required when error), name, country, height_m, note check <=500, created_at). RLS: insert own (authenticated) only; no select/update/delete policy. Trigger: >=10 rows per user in last 24h -> raise 'report_limit_daily' (P0001). Follow style of 20261207000100_m2_climbs.sql. NOT pushed.
- Tests supabase/tests/peak_reports_access.test.mjs (PGlite, style of climbs_access.test.mjs): owner insert, stranger read denied, signed-out denied, 11th denied.
- App: online-only insert via Supabase (no drift, like photos); small repo/interface + fake in test/app/fakes.dart; guests see "Sign in to send". Entry points: mountain page (lib/app/mountains/) "Report an error"; empty mountain search "Request this peak". Glass sheet (`showGlassSheet`), note limit 500, map limit error to clear text.
- Widget tests: guest sees sign-in text; signed-in submit calls repo; limit error shown.## Design (Designer)
Spec only, no new tokens. New lib/app/mountains/peak_report_sheet.dart: `showPeakReportSheet(context,{type,peak?,prefillName?,signedIn,onSend})`, view only like climb_sheet.dart. Uses showGlassSheet, AppTextField, AppButton, ListRow, GlassBanner, Gap/TextStyles/Palette. Not passThrough. Add viewInsets.bottom padding (resizeToAvoidBottomInset false).
- Titles: error "Report an error"; missing "Request this peak".
- Fields: (error only) context line "name · height"; Name (prefilled, required trimmed); Country (optional); Height m (optional, digits, 1..9000 else "Enter 1 to 9000"; error label "Correct height (m)"); Note (min3 max5 lines, limit 500, counter "123 / 500", danger at 500). Empty -> null. Button full width: "Send report" / "Send request". Line below: "We do not send your location." No cancel button.
- Entry: mountain page ListRow below "YOUR CLIMBS": "Report an error", sub "Wrong name, height or country", Ph.flag, type=error. Empty search: existing _NoMatch row (mountains_tab_view.dart:817) onRequest non-null, drop disabled look/"Coming soon", type=missing, query prefilled.
- States: loading = "Sending…", fields disabled, drag-dismiss ignored while busy. Guest (signedIn=false): no form; GlassBanner "Sign in to send reports and requests." + AppButton "Sign in" (closes sheet, opens existing sign-in; no auto-reopen). Success: same-sheet step, Ph.checkCircle, "Thank you", "We read every report. It may take a while before a peak changes.", button "Done". Limit error (report_limit_daily): danger banner "You sent 10 reports today. Try again tomorrow." text kept. Other/offline: "The report did not send. Check your connection and try again." Log via safeError only.
- Builder to check: AppButton busy state, GlassBanner danger variant, showGlassSheet dismiss block; fallbacks: disabled+"Sending…", plain banner with Palette.danger text, ignore drag dismiss.
## Build notes (Builder)
Failing tests written first (Tester): supabase/tests/peak_reports_access.test.mjs (13, fail 42P01); test/app/t038_report_test.dart (15, no compile: peak_report_sheet.dart missing).
Assumed API in lib/app/mountains/peak_report_sheet.dart: enum PeakReportType{missing,error}; typedef PeakReportInput=({String name,String? country,int? heightM,String? note}); class PeakReportLimitException; showPeakReportSheet(context,{required type,Peak? peak,String? prefillName,required bool signedIn,required Future<void> Function(PeakReportInput) onSend,VoidCallback? onSignIn}) (sheet pops, then onSignIn). Field order Name,Country,Height,Note. Entry callbacks: MountainPage onReportError; empty-search row onRequestPeak (non-null = tappable).
BUILT: migration 20261209000100_m2_peak_reports.sql (extra CHECKs name<=200, country<=100, height 1..9000, peak_id peak:Q<digits>; NOT pushed); peak_report_sheet.dart; peak_report_flow.dart (openPeakReport, online insert 30s timeout, P0001 -> PeakReportLimitException, safeError); mountain_page(.dart,_view), mountains_tab(.dart,_view) wired; t035_shots_test updated. PGlite 177 pass, t038 15 pass, analyze 1 info (unnecessary_import t038_report_test.dart:11).
Deviations: no drag-dismiss block while busy; busy = disabled "Sending…" button; plain danger text banner. Open: guest Sign in does nothing w/o Supabase config; send path untested.
(was todo) Builder must also: wire MountainsTab/MountainPage to open sheet + insert via Supabase (add type, peak_id); update test/app/t035_shots_test.dart:124-129 (expects "Coming soon").
## Test report (Tester)
PASS. PGlite 177 pass; flutter analyze clean; flutter test -j 2 +704 ~63 skipped, all pass. Removed unused import in t038_report_test.dart. Guest Sign in button OK by code read (not on device).
## Review verdict (Reviewer)
<!-- VERDICT: PASS | NEEDS_FIXES -->
FINAL: PASS after loop 1 (trigger forces created_at; Tester 178 pass, mutation check ok, analyze clean). No CEO_RECOMMENDATION.
Loop 1: NEEDS_FIXES. Blocking [Builder]: migration 20261209000100 limit bypass: client can insert past created_at (insert grant covers all columns) so 10/day cap never counts. Fix: trigger sets new.created_at := now() before count (or column-level grant). Add test as authenticated with spoofed created_at, 11th still report_limit_daily.

## Developer sign-off
- [x] Approved on: 2026-12-06
