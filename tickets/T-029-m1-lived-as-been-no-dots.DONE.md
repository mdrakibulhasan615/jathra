---
id: T-029
title: m1-lived-as-been-no-dots
status: DONE
milestone: MVP
complexity: normal
tdd: false
ui: true
designer_codes: false
external: []
depends_on: [T-027]
completed: 2026-12-04
fix_loops: 0
---

✅ DONE 2026-12-04

# T-029 m1-lived-as-been-no-dots

## Goal
Developer request (2026-12-04):
1. Remove the small-country dots on the map (the `countries-dot` layer that shows when zoomed out) on all map looks (flat, globe, green).
2. Lived implies Been. When the Lived filter is hidden and Been is shown, lived countries show as Been (blue) on the map and on the share card. When Been is hidden too, lived countries are hidden.

## Acceptance criteria
- [x] No small-country dot layer on flat, globe, or green map; taps on small countries still open their sheet; dead dot code and tokens removed (keep what other code still uses).
- [x] `filterMarks`: Lived hidden + Been shown -> lived marks become Been; Lived hidden + Been hidden -> lived marks removed; other cases unchanged. Unit tests for each case.
- [x] Map (all looks) and share card follow the rule (the share card already uses `filterMarks`). Share card dots for tiny countries stay (developer asked only for the map dots).
- [x] Stats and the share count text unchanged.
- [x] analyze 0; full suite green; shots updated where dots or filters show.

## Plan (Planner)
CEO plan (planner skipped, two small changes): (1) delete the dot layer setup in maplibre_probe.dart / mapbox_probe.dart / country_layer.dart (+ dotClass / readableZoom / fadeEnd if unused after); update tests that assert the dot layer. (2) change `filterMarks` in status_colors.dart; add the unit tests in t027_logic_test.dart.
## Design (Designer)
No new UI. Legend and chips unchanged.
## Build notes (Builder)
Builder (2026-12-04): dot section removed from country_layer.dart (prepareDots, ringArea, loadDots, dotTapIso3, dotFilter, dotOpacityExpression, ids); dot layer removed from maplibre_probe.dart (flat, green, MapLibreAreas; handleDotTap, _zoom) and mapbox_probe.dart (layer, tap, colour update); dot tokens removed from glass_tokens.dart (`dotStrokeColor` kept for the share card). `filterMarks` lived -> been rule. Tests: +3 filterMarks, +1 share card (t027_logic); dot tests removed from t023_logic, t025_logic, glass_tokens_test; new t025_logic guard test fails if a circle/dot layer returns. Shot `.shots/t27_share_lived_hidden.png`. analyze 0; 460 pass, 43 skip.
- Open: the single-tap guard in maplibre_probe.dart has no test now (old test used handleDotTap). Tiny countries are tappable only when zoomed in enough.
## Test report (Tester)
Device run (2026-12-04): PASS. No small-country dots on any look when zoomed out; Lived hidden -> Malaysia, Bangladesh in Been blue on flat, globe, green and share card; Been + Lived hidden -> gone. No marks changed.
## Review verdict (Reviewer)
Review 1 (2026-12-04): PASS. No dot code left; still-used parts kept (dotStrokeColor, country_centers, paintDots); taps work on all looks; filterMarks correct for all 8 sets (7 tested); map + share use it, Stats not; new guard test against dot layers; shot correct. analyze 0; 460 pass, 43 skip. Device look open.
- CEO_RECOMMENDATION: remove the now-unneeded single-tap guard (`_tapTaken`, `_tap`, maplibre_probe.dart:80-89) and add the `{been, lived}` filterMarks test. CEO: kept the guard (harmless, safe if another layer gets onClick); add to Deferred for the developer.

## Developer sign-off
- [x] Approved on: 2026-12-04
