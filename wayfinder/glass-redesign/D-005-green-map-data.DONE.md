---
id: D-005
title: Green map data and app size
type: research
afk: true
status: DONE
blocked_by: []
---

## Question
Which exact files feed the green map, and what do they cost in app size? Check: (1) does the `maplibre` 0.4.0 Flutter plugin support raster sources from bundled files (mbtiles/pmtiles or asset tiles), `raster-dem` + `hillshade` layers, and raster paint properties; (2) NASA Blue Marble vs Natural Earth shaded relief: licence, max useful zoom, size for z0-6 as tiles; (3) Mapterhorn planet.pmtiles cut to z0-6 (or z0-8): size, tool to cut it, attribution text; (4) closer zoom: OpenFreeMap landcover layer and terms, online only or offline possible; (5) a size budget proposal for the APK (today's assets + new). Write findings into this ticket.

## Answer
Research agent, 2026-12-03. WARNING: do not bundle the Mapterhorn DEM: z0-6 = 278 MB (measured).

1. maplibre 0.4.0 (maplibre_native 0.4.0 on maplibre_native_ffi 0.202611.0): sources raster, raster-dem (mapbox, terrarium, custom), image, vector, geojson. Tile URLs: `http(s)` or `pmtiles://` + URL (no `mbtiles://`). Style URLs: `file://`, `asset://`, `mapbox://`; `asset://` cannot reach Flutter assets (empty `RuntimeOptions.assetPath`). Plan: copy bundled files to app storage on first run, then `file://` or `pmtiles://file://…` (undocumented: device test). Layers: `hillshade` (exaggeration, shadow/highlight/accent colours, illumination direction/anchor, method) and `color-relief`. Raster paint: saturation, hue-rotate, brightness-min/max, contrast, opacity, resampling. Tilt: `maxPitch` 60; no 3D terrain API. Today the style JSON loads from `assets/m0/maplibre_style_{dark,light}.json` with `rootBundle` and NE 50m GeoJSON injected (`lib/m0/maplibre_probe.dart:20-29`).
2. Raster base: Natural Earth SR_HR 1:10m, public domain, 21600x10800 px (good to ~z6 at 256 px), zip 42 MB. NASA Blue Marble NG / GIBS ShadedRelief_Bathymetry: NASA open, credit NASA Earth Observatory, 500 m (good to z7-8). Estimates (not measured): z0-6 at 256 px = 5,461 tiles; WebP q70 ≈ 25-35 MB (NE) or 50-65 MB (Blue Marble); z0-5 ≈ ¼. Cheapest: one 8192x4096 Mercator world image as an `image` source (≈3-6 MB, good to z3-4; some old GPUs cap at 4096 px).
3. Mapterhorn planet.pmtiles 355.6 GB (z0-12, Terrarium WebP 512 px). Measured: z0-5 82 MB, z0-6 278 MB, z0-7 948 MB, z0-8 3.2 GB. Cut: `pmtiles extract https://download.mapterhorn.com/planet.pmtiles out.pmtiles --maxzoom=6` (go-pmtiles, `--dry-run` first). Plan: pre-render the hillshade once on a PC and bundle it as a lossy raster, or load the DEM online. Attribution: "Mapterhorn" + Copernicus GLO-30 ("© DLR e.V. 2010-2014 and © Airbus Defence and Space GmbH 2014-2018 provided under COPERNICUS by the European Union and ESA"); 151 sources above ~z10.
4. OpenFreeMap: commercial use allowed on the home page, no key, no request limit, no SLA (can stop without notice). Attribution "OpenFreeMap © OpenMapTiles Data from OpenStreetMap". Offline caps: 3,000 tiles and 50 MB per user-started download, 4 parallel requests, unique User-Agent; self-host from weekly planet files possible. `landcover`: wood, grass, farmland, wetland, sand, rock, ice; at low zoom only NE ice. ToS says nothing about paid apps: check again before the paid tier.
5. Size: assets today 3.5 MB (`assets/m0` 3.0 MB, `assets/geo` 0.45 MB). Small option (+5-12 MB): one tinted world image + pre-rendered hillshade z0-4, OpenFreeMap online closer. Rich option (+40-70 MB): raster tiles z0-6 + pre-rendered hillshade z0-6 (WebP), OpenFreeMap online + Mapterhorn DEM online for z7+. Consider a first-run download for rich data.
Not tested: raster tile sizes, `pmtiles://file://` on device. Sources: maplibre_platform_interface-0.4.0 source; naturalearthdata.com; nasa-gibs.github.io; mapterhorn.com/data-access; openfreemap.org/tos.
