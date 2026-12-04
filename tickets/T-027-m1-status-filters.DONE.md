---
id: T-027
title: m1-status-filters
status: DONE
milestone: MVP
complexity: normal
tdd: true
ui: true
designer_codes: true
external: []
depends_on: [T-023]
completed: 2026-12-04
fix_loops: 1
---

✅ DONE 2026-12-04

# T-027 m1-status-filters

## Goal
Developer request (2026-12-04): filtered views on the map and the share map.
- Map: the status chips in the top-left legend (Been, Lived, Wishlist) are toggles. A tap on a chip hides that status on the map; the chip shows greyed out. Example: tap Been -> the map shows only Lived and Wishlist.
- Share my map: the same chip filter on the share screen. Default: Been and Lived shown, Wishlist hidden.
- The two filters are separate: a change on one does not change the other.
- CEO defaults (developer may change): the map filter resets to "all shown" at each app start (no stored setting); the share filter starts at Been + Lived each time the share screen opens. A hidden status hides its tint, pattern and small-country dot. Hidden countries still open their sheet on tap (like unmarked ones). Stats counts do not change. At least one status may be hidden; hiding all three shows the plain map.

## Acceptance criteria
- [x] A tap on a legend chip hides and shows that status on the flat map and the globe (tint, pattern, dot); the chip greys out; TalkBack reads the state ("Been, hidden" / "Been, shown"); 48 dp targets.
- [x] Share my map has the same filter, default Been + Lived; the shared image shows only the selected statuses.
- [x] The map and share filters are independent.
- [x] Taps on hidden countries still open the country sheet; Stats unchanged.
- [x] Unit tests for the filtered expressions/filters; widget tests for the chips.

## Plan (Planner)
**Decision: filter the marks, not the layers.** MapSession keeps raw marks and sends only shown statuses to `setStatuses` (it already rebuilds tint, pattern filter, dot filter, colour on both maps). A hidden country = unmarked for the map, so taps work as today (MapLibre onClick at opacity 0, maplibre_probe.dart:193; Mapbox 0.01, mapbox_probe.dart:19; session gate checks only `_known`, map_session.dart:50). Stats read the repo: unchanged. Areas have no status: unaffected.

**Components**
- map_session.dart: `_raw` + `ValueNotifier<Set<Status>> _shown` (all three at start); `setMarks` stores `_raw` then `_push()`; `_attach` pushes the filtered map. API: `ValueListenable<Set<Status>> get shown`, `toggleStatus(Status)`, `setShown(Set<Status>)`; no-op after dispose; no notify on same value.
- Pure `Map<String, PlaceStatus> filterMarks(marks, Set<Status> shown)` in status_colors.dart or country_layer.dart. No new filter class; use the existing enum.
- Designer: new `lib/design/components/status_filter_chips.dart` `StatusFilterChips({shown, onToggle})`. MapLegend gets `shown` + `onToggle` (inside its Glass); MapTabView passes them; map_tab.dart wires `session.shown` / `toggleStatus`. Remove `excludeSemantics` on the legend container.
- Share: share_flow.dart `_shown = {been, lived}`, keep `_statuses` from the first load, card from `filterMarks(...)`, toggle = setState only. share_page.dart: chip row between intro and preview (`ShareView` gets `shown`, `onToggle`). share_card.dart: `shown` param; `_Key` row shows only shown statuses; stats text unchanged; capture unchanged.

**Chip UI:** shown = swatch + word `ink2`; hidden = swatch ~35% (alpha on paint, no Opacity), word `inkDisabled`, plus a non-colour cue (strike-through or eye-slash). ≥48 dp. Semantics: `button`, `toggled`, "Been, shown"/"Been, hidden". Check 200% text vs the banners.

**Tests first:** filterMarks (all shown, Been hidden, all hidden, empty); MapSession + FakeProbe (toggle pushes filtered to flat/globe, later probe gets filtered, setMarks keeps filter, second toggle restores, hidden tap still emitted, same value no notify, no-op after dispose); legend widget (tap, hidden style, semantics, 48 dp at 200%); share (default {been, lived}, no Wishlist on card, toggle adds it, keys follow, map and share filters independent, existing share tests pass).

**Device:** flat/globe/green each chip hides tint/pattern/dot; hidden country tap opens sheet; Stats unchanged; 200% legend; shared PNG only selected statuses; TalkBack (developer); only developer-named countries (LESSONS).

**Conflicts:** start the build after T-024 lands (map_session, map_tab, map_tab_view); rebase on `look`/`setLook`. T-025: no overlap if it leaves the legend and share page. T-026 rewrites share_card.dart: keep `shown` + chip row.

**CEO decisions (2026-12-04):** Q1 the share card count and % text stay unchanged (Wishlist is not "visited" anyway). Q2 the share filter may hide all three (plain map, no keys). Tests for filterMarks and share may be written now; session/legend tests after T-024.
## Design (Designer)
UI code (2026-12-04): new `lib/design/components/status_filter_chips.dart` (export in design.dart; public `StatusSwatch` moved in). MapLegend = Semantics("Map legend") > Glass(lg) > StatusFilterChips; takes a plain `Set<Status> shown` (tests pass a Set); MapTabView uses a ValueListenableBuilder; `onToggle` null = display-only (old callers compile). ShareView chips between intro and preview, no Glass; defaults shown {been, lived} + no-op onToggle. Shown: full swatch, `Palette.ink2`; hidden: swatch 35% alpha on paint + strike-through word `Palette.inkDisabled`; focus ring from Press; `Gap.tap` 48 dp; `TextStyles.chip`; Press 0.97/120 ms (0 ms reduce motion). 200%: legend wraps to 2 rows, banners stay below. analyze 0 in its files.
- Test assumptions wrong: t027_session_test.dart:156, :161 need `hasFocusAction: true`; t021_views_test "page: card in the capture boundary; Share calls back once" needs `ensureVisible(share-button)` before the tap (chip row pushes it off the 360x640 screen).
- Notes: chips file in lib/design imports app/map (like glass.dart); share page first swatch 8 dp right of the intro text edge.
## Build notes (Builder)
Tests first part 1 (Tester, 2026-12-04): `test/app/t027_logic_test.dart` compile FAIL as expected (9 missing symbols). 4 filterMarks + 4 share tests. API: `filterMarks(Map<String, PlaceStatus>, Set<Status>)` in `lib/app/map/status_colors.dart`; `ShareView.shown` + `onToggle(Status)`; `ShareCard.shown` (needs a default so old calls compile); `ShareCard.statuses` = filtered map. Tests call `onToggle` directly (chips widget not built yet). Session/legend/independence tests wait for T-024.
Tests first part 2 (Tester, 2026-12-04): `test/app/t027_session_test.dart` 18 tests, compile FAIL as expected (only missing `MapSession.shown`, `toggleStatus`, `setShown`, `MapLegend(shown:, onToggle:)`, `ShareView.shown/onToggle`). 9 session, 5 legend (tap, inkDisabled/ink2 colour, button/toggled semantics, 48 dp at 1.0 and 2.0), 1 independence. Assumptions: semantics node has tap action, enabled, focusable; chip text colour exactly `Palette.inkDisabled`/`Palette.ink2`; chips found by `find.text('Been')`. Some asserts may need small fixes after the build.
Builder logic (2026-12-04): status_colors.dart `filterMarks`; map_session.dart `_raw`, `_shown`, `shown`, `toggleStatus`, `setShown`, `_push` sends filtered marks to every live probe (later probes too), no-op after dispose, no notify on same set, taps unchanged; map_tab.dart passes `shown`/`onToggle`; share_flow.dart keeps shapes/statuses/text from the first load, `_shown` {been, lived}, card via `filterMarks`, toggle = setState; share_card.dart `shown` (default all three), keys follow shown, stats text unchanged. t027_session_test :156/:161 `hasFocusAction: true` (exact action list). analyze 0; T-027 tests 22/22; full suite 445 pass, 31 skip, 1 fail (t021 Share tap off-screen).
CEO fix (2026-12-04): the share page scrolls (AppScaffold SingleChildScrollView), so the t021_views_test taps missed off-screen; 3 of the 4 taps expected "no share" and passed without testing. Added `ensureVisible(share-button)` before all 4 taps. t021_views_test 17/17 pass.

## Test report (Tester)
Run 1 off-device (2026-12-04): PASS. analyze 0; full suite 446 pass, 31 skip, 0 fail (before the 2 new files); t027_* 24/24; new test/app/t027_map_tab_test.dart (chip tap -> flat marks lose MYS -> MYS tap still opens `country-sheet-MYS`); new t027_shots_test.dart 7/7 `.shots/t27_{map_all,map_been_hidden,map_none,map_200,share_default,share_all,share_200}.png`. Filters independent; Stats unchanged by proxy (0 repo calls).
- Advisory [Designer]: hidden chip word `Palette.inkDisabled` ≈ 3.3:1 on dark glass (< 4.5:1 for active-toggle text); hidden Been swatch at 35% almost invisible. Share page chip row starts 8 dp right of the intro text (24 vs 16 dp). 200% crowding acceptable.
- Not tested: device render, TalkBack, shared PNG on device (phone unauthorized).
CEO: route the contrast + offset items as fix loop 1 (accessibility is not optional).
Fix loop 1 (Designer, 2026-12-04): hidden chip word `Palette.ink3`: 4.82:1 on mapLand #2A313B, 5.84:1 on bg (was inkDisabled 3.12/3.36); shown `ink2` 7.11/9.48. Hidden swatch: fill + pattern 35% alpha, rim `Palette.ink2`. Share chip row `Transform.translate(-Gap.x2, 0)` so the first swatch aligns with the intro text. t027_session_test colour assert -> ink3. analyze 0; full suite 447 pass, 38 skip.
Device run (2026-12-04): PASS. Chips hide/show per status on flat, globe, green; strike-through cue; hidden country taps open sheets (Malaysia green, Saudi Arabia globe, Ethiopia flat); map and share filters independent; 200% legend wraps to 2 rows. Not tested: TalkBack.
## Review verdict (Reviewer)
Review 1 (2026-12-04): NEEDS_FIXES only because the Tester pass (shots + test report) ran in parallel and was not done yet. Code: no defects. Session filter, later probes, setEquals, dispose, tap gate on `_known`; share filter local {been, lived}; chips 48 dp, one node, strike-through cue, paint alpha; test edits are fixes, not weaker. 40/40 related tests pass. Not counted as a fix loop (the Tester step was still running).
Review 2 (2026-12-04): PASS. ink3 ≈ 4.8:1 confirmed; Transform.translate keeps the 48 dp target on screen and hit tests follow; focus ring is an inner Border (press.dart:76), no clip; 200% shots wrap without overlap; 41/41 related tests pass. Device + TalkBack still open (phone unauthorized).
- Recommendations applied (developer: apply now, 2026-12-04; Builder): chips file moved to `lib/app/map/status_filter_chips.dart` (export removed from design.dart); `solid` flag on StatusFilterChips/StatusSwatch, share page uses `solid: true`; glass.dart drops the safe_error import (logs `e.runtimeType`). `grep app/ lib/design` = 0. analyze 0; 466 pass, 42 skip; t027 shots 7 pass.
- Review 3 (2026-12-04, recommendations): PASS. No lib/design -> app imports; glass.dart logs only runtimeType; share chips solid, map legend keeps patterns; hidden cue + 48 dp kept.
- (Review 1) CEO_RECOMMENDATION: move `StatusSwatch`/`StatusFilterChips` off `app/map` imports (or move `Status` + `paintHatch` into lib/design), so lib/design does not depend on app code (glass.dart too). Small.
<!-- VERDICT: PASS | NEEDS_FIXES -->
<!-- BLOCKING: ... -->
<!-- CEO_RECOMMENDATION (optional): ... -->

## Developer sign-off
- [x] Approved on: 2026-12-04
