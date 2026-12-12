---
id: T-043
title: Peak pins: tap cluster zooms, bigger hit target, lone peak size, Deriba Caldera
status: TESTING
milestone: POST_MVP
complexity: normal
tdd: false
ui: true
review: false
designer_codes: false
external: []
depends_on: [T-039]
completed:
fix_loops: 0
---

# T-043 Peak pins: tap + size bugs

## Goal
Developer bugs (S23 Ultra), files: lib/app/map/peak_layer.dart, peak_pin_style.dart, maplibre_probe.dart.
1. Pin tap sometimes no bottom box. Only single pins have tap target (circle `peaks-hit`, r=`peakHitRadius` 14 dp). Cluster tap = nothing. Want: cluster tap zooms in; hit target ~20 dp.
2. Some single peaks look like a big cluster triangle zoomed out. Want: one peak = same size as other single pins (29 dp). Cluster imgs 13/17/20 dp.
3. Case: "Deriba Caldera" peak:Q2520348 SDN 12.95139,24.25889. Asset: one peak, none within 1.5 deg. Draws large zoomed out; tap = no box. Find root cause on device, fix at root.

## Acceptance criteria
- [ ] Root cause of case 3 named in Build notes (device evidence)
- [ ] Tap on cluster zooms in on it
- [ ] Hit radius ~20 dp
- [ ] Lone peak same size as other single pins, tap opens box
- [ ] flutter test + flutter analyze pass
- [ ] Device check: Deriba Caldera

## Plan (CEO)
- Inspect phone: screenshot at Deriba zoomed out; query phone DB peaks for duplicates near 12.95,24.26.
- Fix at root; add cluster onClick (zoom) + peakHitRadius 20.

Device findings (CEO, 2026-12-07, S23):
- Phone DB: ONE Deriba row, no dupes (3324 peaks = 3324 ids). Not data.
- Size: big triangles = single pins (29 dp). Small ones = clusters (13/17/20 dp). Developer reads the BIG as "cluster". Deriba is a normal single pin. Root = clusters smaller than pins, same look.
- Tap: tap on Deriba opened Sudan country sheet ON TOP of peak box (peak box visible beneath). Root = country onClick (maplibre_probe.dart:317 `_tap`) fires after peak onClick; `_tapTaken` microtask reset (lines 82-90, 186-187) only drops country taps in the same sync loop. Order not guaranteed.
Fix plan:
- Tap race: peak tap must always win. Country tap goes via short Timer (~60 ms); peak onClick cancels it and sets flag. Same for area tap (line 518) if it can also race.
- Cluster: bigger than pin: clusterSteps 33/38/44 dp (pin 29 stays). Cluster hit layer r=20 dp on peakIsCluster; onClick = zoom in (camera zoom +2 or cluster expansion, centred on the cluster). Cluster tap also wins over country tap.
- peakHitRadius 14 -> 20.
- Tests: update tests that pin the numbers; add test for tap-order logic if it can be pure.

## Design (Designer)
Skipped: no layout change; sizes only (CEO decision above).
## Build notes (Builder)
- Builder stopped on weekly limit after writing code; CEO checked the diff.
- peak_layer.dart: TapArbiter (country tap waits 60 ms; peak/cluster tap drops it, either order), peakHitRadius 20, cluster hit layer id.
- maplibre_probe.dart: arbiter replaces `_tapTaken`; cluster hit layer; cluster tap = zoom +2.
- peak_pin_style.dart: clusterSteps 33/38/44 dp.
- CEO fix: builder's `claim()` missed country tap arriving AFTER peak tap; now blocks the window. Test added.
## Test report (Tester)
- `flutter analyze`: no issues. `flutter test -j 2`: all passed (+728, ~63 skipped). Debug APK built (2001).
- Device check: pending (phone not connected 2026-12-11).
## Review verdict (Reviewer)

## Developer sign-off
- [ ] Approved on:
