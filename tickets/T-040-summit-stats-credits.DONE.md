---
id: T-040
title: Summit stats and data credits
status: DONE
milestone: POST_MVP
complexity: normal
tdd: false
ui: true
review: false
designer_codes: false
external: []
depends_on: [T-033]
completed: 2026-12-07
fix_loops: 0
---
✅ DONE 2026-12-07

# T-040 Summit stats and data credits

## Goal
Stats screen adds summits climbed and highest summit. About/credits screen adds mountain and terrain data credits.

## Acceptance criteria
- [x] Stats: summits climbed (distinct peaks), total climbs, highest summit (name + m). Reuse existing stat tile style.
- [x] Credits: "Mountain data: Wikidata (wikidata.org), CC0"; Copernicus Sentinel and Copernicus WorldDEM-30 credits + liability sentence (exact text: wayfinder/mountains/D-012-3d-model-look.DONE.md).

## Plan (Planner if high, else CEO)
- Data: add `PeaksRepository.climbStats()` -> `SummitStats{summits, climbs, highest (Peak? name+height)}` (live climbs only, deletedAt null; summits = distinct peakId; highest = max height of climbed peaks). Files: lib/data/peaks_repository.dart (+ fake in test/app/fakes.dart), lib/data/stats.dart (text helper).
- Stats UI: lib/app/stats/stats_tab.dart loads it (AppScope.of(context).peaks), refreshes when the tab is shown and when country stats emit; stats_tab_view.dart adds `_Figure` cards (Summits climbed, Total climbs, Highest summit "Name, 4,095 m"). No cards of value "–" shape change: null -> "–".
- Credits: lib/app/settings/credits_sheet.dart add Wikidata CC0 line + Copernicus Sentinel + WorldDEM-30 credit + liability sentence (text: D-012 .DONE.md line 17).
- Tests: repo test (distinct, deleted ignored, highest), view test for new cards, credits text test.
- AC: see above. designer_codes false: Builder writes all UI.
## Design (Designer)
Spec only. No new tokens. Glass rules: no Opacity/ImageFiltered/RepaintBoundary around GlassCard; reuse `_Figure`/GlassEntrance.
**Stats (stats_tab_view.dart)** - new optional params: `summits`, `climbs` (String?), `highest` (String? "Name, 4,095 m"). Null -> "–".
- Order: Countries(0) -> percent(1), continents(2) row -> NEW summits(3), climbs(4) row -> NEW highest(5) full width -> Share. Gap.x3 between all.
- Keys: stats-summits, stats-climbs, stats-highest. Labels: "Summits climbed", "Total climbs", "Highest summit". Style numeralLg (default). Entrance index 3,4,5 (stagger continues, same GlassEntrance).
- Wide (same `wide` flag): summits+climbs in IntrinsicHeight Row, Expanded each, Gap.x3. Large text / <340 dp: stacked, same order.
- Value for counts: plain int string "7" (thousands comma via existing format, splitNumeral ok). No tail.
- Highest card: value is name+height, too long for numeralLg. Use NumeralBlock with head = height "4,095" and tail = " m" (splitNumeral on "4,095 m" does this); show peak name as `note` (TextStyles.bodySm) under it, maxLines 2, ellipsis, softWrap. Add `maxLines` param to _Figure note only if absent (note Text currently unbounded: set maxLines: 2, overflow: ellipsis for this card).
- Empty (0 climbs): summits "0", climbs "0" (real zero, not "–"); highest "–", note "Climb a peak to see it here." Null (not loaded yet / error): all "–".
- TalkBack: summits "Summits climbed: 7"; climbs "Total climbs: 12"; highest "Highest summit: Mont Blanc, 4,806 m" (name in label, full, no ellipsis); none -> "Highest summit: not known yet" (existing none branch). So _Figure needs optional `semanticValue` for highest; the visible note is excluded from semantics duplicate (it is already inside the label; keep note outside the excluded Semantics as today, so wrap note in ExcludeSemantics for this card).
- Highest value string passed to view: `highest` = "4,806 m" plus separate `highestName`; builder may pass one record. Not-climbed-with-name edge: name missing -> note omitted.
**Credits (credits_sheet.dart)** - add after the area-credit FutureBuilder block, before Gap.x6 + "Map info"; no new head needed for Data credits, but new head below it:
- head('Mountain and terrain data') (existing head style, label + header semantics), Gap.x6 above it (same as Map info gap).
- Lines (TextStyles.body, Gap.x2 between, one Text each):
 1. "Mountain data: Wikidata (wikidata.org), CC0."
 2. "Contains modified Copernicus Sentinel data 2026." (year = current at build)
 3. "Terrain: produced using Copernicus WorldDEM-30 © DLR e.V. 2010-2014 and © Airbus Defence and Space GmbH 2014-2018 provided under COPERNICUS by the European Union and ESA; all rights reserved."
 4. "The organisations in charge of the Copernicus programme by law or by delegation do not incur any liability for any use of the Copernicus WorldDEM-30."
- Then Gap.x6 + head('Map info') as today. Sheet already scrolls: long lines wrap, no truncation. No new links/taps.
## Build notes (Builder)
- lib/data/peaks_repository.dart: `SummitStats{summits,climbs,highest Peak?}` + `PeaksRepository.climbStats()` (live climbs; highest = max height, tie name A-Z). No fake needed: only Drift implements it.
- lib/app/stats/stats_tab.dart: loads `peaks.climbStats()` when tab shown (TickerMode+Visibility, same as MountainsTab) and on each country-stat emission. Error: debugPrint, keep old.
- stats_tab_view.dart: params summits, climbs, highest ("4,806 m"), highestName; keys stats-summits/-climbs/-highest, index 3/4/5; `_Figure.semanticValue`; note maxLines 2 on highest.
- credits_sheet.dart: new head "Mountain and terrain data" + 4 lines. Sentinel year 2020 (only Kinabalu scene S2A_50NMM_20200808 exists in meta.json; Everest not baked yet, no scene date: add its year when baked).
- Test: test/app/t040_summit_stats_test.dart.
## Test report (Tester)
Result: PASS
- flutter analyze: no issues
- flutter test -j 2: 725 pass, 2 fail = known timing flakes (places_repository_test perf 1000 marks; remapAreaIds 5000 pairs). Rerun alone: all 39 pass.
- t040_summit_stats_test.dart: all pass (repo: zeros, distinct, deleted ignored, highest, tie A-Z; view: values/semantics/empty/null dashes; StatsTab wiring; credits text)
- AC1 stats cards (distinct summits, total climbs, highest name+m): PASS
- AC2 credits (Wikidata CC0, Copernicus Sentinel 2020, WorldDEM-30, liability sentence): PASS
- Not tested: visual screenshot, device.

## Developer sign-off
- [x] Approved on: 2026-12-07
