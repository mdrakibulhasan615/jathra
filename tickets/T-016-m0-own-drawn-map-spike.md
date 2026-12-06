---
id: T-016
title: m0-own-drawn-map-spike
status: CANCELLED
milestone: MVP
complexity: high
tdd: false
ui: true
designer_codes: true
depends_on: [T-003, T-004]
completed:
fix_loops: 0
---

# T-016 m0-own-drawn-map-spike
❌ CANCELLED 2026-11-29 by the developer. Reason: the own-drawn map is not accurate enough, and a more accurate one needs a lot of work and storage. Code deleted (`lib/m0_own/`, `test/m0_own/`, debug button). It was never committed, so it cannot be restored. Project state is the git tag `checkpoint-mapbox-m0` plus the later T-003 DONE marks.
Round 1 device result before cancel: raster p90 12-13 ms (Mapbox 7.9-9.0), UI thread p90 22-23 ms, horizon fill bug on the globe.

Goal was: Flutter draws the world map itself (flat + globe) instead of Mapbox. Full plan, design, build and test notes: `git show c4c9a4c:tickets/T-016-m0-own-drawn-map-spike.md`.
