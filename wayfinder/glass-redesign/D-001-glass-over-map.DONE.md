---
id: D-001
title: Glass recipe over the live map
type: prototype
afk: false
status: DONE
blocked_by: []
---

## Question
Which glass recipe do we use over the live map, and does it work on both maps on the S24+? Build a prototype in `wayfinder/glass-redesign/proto/glass/`: an own fragment shader in `BackdropFilter(ImageFilter.shader)` (rounded-rect SDF edge refraction, light blur, slight RGB split, rim highlight, dark tint), grouped with `BackdropGroup`. Test over (1) the MapLibre flat map and (2) the Mapbox globe with `androidHostingMode: TLHC_VD` + `textureView: true`. Show a bottom pill, 4 round map buttons and one card at the same time. Measure frame times while the map pans. Compare with Fallback 1 (blur + tint + rim) and Fallback 2 (no sampling). See `research-liquid-glass.md`. The developer judges the look on the phone.

## Answer
DECISION (developer, 2026-12-03): **Recipe B, own glass shader** (`proto/glass/shaders/glass.frag` + `lib/glass.dart`: SDF edge refraction, colour fringe, rim, dark tint, `BackdropGroup`). Works over MapLibre flat and Mapbox globe (TLHC_VD + textureView), raster p90 ≤ 6 ms. Not the liquid_glass_widgets package (4x raster cost). Recipe C (frosted) stays as the fallback when `ImageFilter.isShaderFilterSupported` is false. Follow-ups for the build: RenderObject version for moving glass; Phosphor Light TTF bundled with own IconData; space for Mapbox attribution above the pill; check over the green map, 120 Hz and heat.

Prototype results (Designer, 2026-12-03). App "proto_glass" (com.example.proto_glass) on the S24+; source `proto/glass/` (`lib/glass.dart`, `shaders/glass.frag`).
- Package liquid_glass_widgets 1.25.0: MIT, no deps, Flutter 3.41+, full Impeller quality on Android with no preview flag, samples both maps. Raster cost ~4x recipe B; default look light grey + iOS-blue tab (needs a dark theme). Designer advice: do not use.
- All recipes show the map through the glass on MapLibre flat and Mapbox globe (TLHC_VD + textureView). B = own shader (edge bend, colour fringe, rim). C = frosted fallback.
- Frame times (profile, 5 s pan, 2 runs, ms, 60 Hz display): Flat A raster p90 20.9 (225/262 frames > 8.3 ms); Flat B 6.0 (0); Flat C 5.7 (1); Globe A 14.6 (105/182); Globe B 4.9 (0); Globe C 4.8 (0). UI p90 ≤ 1.6 everywhere.
- Shots: `.shots/d001_{a,b,c}_{flat,globe}-android.png`.
- Risks: `phosphor_flutter` 2.1.0 does not compile on Flutter 3.50 (IconData is final) → bundle Phosphor Light TTF (MIT) + own IconData constants. Recipe B finds its screen position after layout: moving glass (sheets, sliding pill highlight) needs a RenderObject version. Globe test: dark basemap only, no fills, no tap test. Mapbox logo sits behind the gesture bar: attribution needs space above the pill. 120 Hz and heat not tested. Glass over the green map not checked.
