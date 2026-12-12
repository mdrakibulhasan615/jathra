---
id: D-009
title: 3D mountain model technology
type: research
afk: true
status: DONE
blocked_by: []
---

## Question
Developer wants an interactive 3D model of the peak at the top of the mountain page, rotatable about the vertical (z) axis (ref proto/ref-mountain-page.png). Constraints: Flutter Android, budget zero, Mapbox 100 MAU cap (D17/D18; Mapbox on mountain page would count every viewer). Compare: (a) Mapbox terrain camera orbit; (b) pre-baked glTF mesh per peak from free DEM (AWS Terrain Tiles/Terrarium, Copernicus GLO-30; licences) + texture (free imagery licence?), rendered with a Flutter 3D package (flutter_scene, model_viewer_plus/WebView, flutter_gl, others: Flutter 3.50 maturity); (c) runtime mesh from DEM tiles on device. For each: licence, mesh size per peak (~3.4k peaks), storage (bundle vs Supabase free 1 GB), quality, perf on S23 Ultra, offline. Recommend one.

## Answer
Research 2026-12-05 (web). Owner checks licences; not legal advice.
- recommended (c): on device, fetch AWS Terrain Tiles (Terrarium PNG, z12, 1-4 tiles ~50-150 KB each), cache on disk, build ~128x128 grid mesh (~5-8 km square), render CustomPainter Canvas.drawVertices; per-vertex colour = elevation ramp x fixed-sun hillshade; no imagery. Horizontal drag = yaw; fixed tilt. Yaw-only: draw order by grid quadrant, no depth buffer.
- why: no new dependency, no Mapbox MAU, 0 storage, no imagery licence, no build pipeline. ~1 ticket, ui:true.
- (a) Mapbox orbit: rejected (MAU counted on map view). NOTE: mapbox.com/pricing appears to list 25k free mobile MAU, not 100: conflicts with D17/D18, UNVERIFIED, check account plan.
- (b) pre-baked: GLB 128^2 ~100-200 KB/peak (350-700 MB total) or 16-bit heightmap ~20-30 KB (70-100 MB). Only if full offline needed: bundle 64^2 heightmaps ~8 KB (~27 MB) + same renderer. Estimates UNVERIFIED.
- offline: cached peaks work; uncached offline -> photo hero / placeholder.
- perf: ~32k triangles drawVertices 60 fps likely OK on S23U; recolour only on yaw change (UNVERIFIED, prototype).
- quality: stylised relief, not photoreal; 30 m DEM softens small sharp peaks.
- fallback renderer: flutter_scene 0.24.6 (MIT, Flutter >=3.47, Android needs EnableFlutterGPU meta-data, orbit camera, GLB from assets; runtime mesh UNVERIFIED). model_viewer_plus rejected (WebView). three_js/flutter_gl unchecked.
- DEM licences: SRTM/3DEP/GMTED2010 (USGS PD), ETOPO1 (NOAA PD), EU-DEM (Copernicus, credit), national CC BY/OGL sets. Credit text: github.com/tilezen/joerd/blob/master/docs/attribution.md (About screen + "Terrain data" link on page).
- imagery: EOX Sentinel-2 cloudless 2018+ CC BY-NC-SA -> not allowed (commercial). Use colour ramp.
- risks: AWS public bucket no SLA; cut mesh edge (alpha fade); voids/ocean = 0 m; peak coords must be accurate.
