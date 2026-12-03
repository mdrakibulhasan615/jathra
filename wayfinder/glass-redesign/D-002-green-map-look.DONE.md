---
id: D-002
title: Green map look and colours
type: prototype
afk: false
status: DONE
blocked_by: [D-005]
---

## Question
What exact look does the green map have? Build a MapLibre style prototype in `wayfinder/glass-redesign/proto/green-map/`: a bundled NASA Blue Marble or Natural Earth raster, tinted to the reference dark green + grey (raster saturation, hue, brightness, contrast), plus Mapterhorn hillshade (shadows that give the 3D feel), dark blue-grey water, thin white country borders, and our status fills on top. Test tilt. Show it on the S24+ next to the reference frames. The developer picks the colours and the size option from D-005 (small: one world image + pre-rendered hillshade z0-4, about +5-12 MB; rich: tiles z0-6, about +40-70 MB). The prototype also tests `file://` / `pmtiles://file://` loading from app storage on the device.

## Answer
DECISION (developer, 2026-12-03): variant **A Moss**, size **RICH** (z0-6, 20.5 MB `color_z6.pmtiles`, NASA Blue Marble + baked Mapterhorn hillshade), loaded from app storage via `pmtiles://file://`. Fix in the build: darken Antarctica and Greenland. Status fill rule changes (developer): see D-004 "status fills by zoom" (applies to every map).

Prototype results (Designer, 2026-12-03). App "proto_green" (profile) on the S24+; source `proto/green-map/` (`lib/main.dart`, `lib/variants.dart`, `tool/{fetch_dem.py,hillshade.py,build_tiles.py,pan_measure.sh}`, `assets/tiles/`).
- Sources: NASA Blue Marble NG topography July 21600 px (NASA open, credit "NASA Earth Observatory"); Mapterhorn DEM z0-5 (80 MB via range requests) → hillshade made on the PC; NE 50m borders (public domain). Credits shown in the app (NASA Earth Observatory, Mapterhorn + Copernicus text, Natural Earth). NE shaded relief not used (download too slow).
- Look: colour graded on the PC (forest → dark moss, desert/rock → grey, ice → light grey); hillshade baked into the colour tiles (a separate shade layer was 134 MB at z6).
- Sizes (measured): SMALL z0-4 = 2.4 MB (`color_z4.pmtiles`, soft at country zoom); RICH z0-6 = 20.5 MB (`color_z6.pmtiles`, sharp).
- URL forms that work on device: `pmtiles://file:///…/color_zN.pmtiles`, GeoJSON `"data": "file:///…"`, `MapStyle.file(path)`; files copied from assets to app storage on first run.
- Variants: A Moss (as built), B Slate (greyer, darker, 0.5 px borders), C Olive (warmer, more contrast, 0.8 px borders). Water #141B22-#1C2630. Borders white 0.75 opacity. Fills: Been solid 0.22, Lived hatch 0.45, Wishlist dots 0.7.
- Raster (last 600 frames, 20 pans): RICH country p90 2.9 ms; tilt 60° p90 3.3 ms; SMALL world p90 3.4 ms; 0-1 frames > 8.3 ms.
- Shots: `.shots/d002_{a,b,c}_world`, `d002_a_malaysia_{small,rich}`, `d002_{a,b,c}_tilt_rich`, `d002_a_pan_rich_stats`, `d002_stats_{tilt_rich,world_small}` (`-android.png`).
- Risks: brief horizontal brightness line at country zoom in SMALL (parent tile with different shade strength); Antarctica and Greenland look bright; shade strength is baked (4-min PC rebuild to change); a stray download of `data_src/SR_HR.zip` (not used) may still run — delete later.
