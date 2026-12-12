---
id: D-012
title: 3D model look on real data
type: prototype
afk: false
status: DONE
blocked_by: []
---

## Question
Developer rejected the fake relief in proto/page. Wants a look close to proto/ref-mountain-page.png (realistic mountain, rotatable). Which hero: (a) on-device mesh from real Terrain Tiles, colour ramp + hillshade (D-009); (b) same mesh + free satellite texture (raw Sentinel-2, Copernicus licence, 10 m; UNVERIFIED for app redistribution); (c) Mapbox 3D terrain + satellite (photo-like; MAU cost: free tier 100 or 25k? check account); (d) no 3D: photo hero only. Build a real-data proof for Kinabalu (a, and b if licence OK) in proto/3d/, show developer, decide. Gate in D-010 (1-2 peaks first) still applies.

## Answer
Developer, 2026-12-05: option B for the test peaks. Proto: proto/3d/ (index.html, a/b.html, tools/bake.py, meta.json).
- DEM: Copernicus GLO-30 (copernicus-dem-30m on AWS, GLO-30-F licence). NOT AWS Terrain Tiles (Kinabalu summit = filled SRTM void). 256 grid ~7 km, ex 1.0, tilt 30 deg fixed, yaw drag.
- texture: Sentinel-2 L2A TCI (earth-search STAC), least-cloud scene, 1024 px (~7 m/px), 1-99.5 pct stretch. Kinabalu scene S2A_50NMM_20200808 (2.3% cloud).
- credits (About + under model): "Contains modified Copernicus Sentinel data <year>"; "produced using Copernicus WorldDEM-30 © DLR e.V. 2010-2014 and © Airbus Defence and Space GmbH 2014-2018 provided under COPERNICUS by the European Union and ESA; all rights reserved". Licence text must also say: "The organisations in charge of the Copernicus programme by law or by delegation do not incur any liability for any use of the Copernicus WorldDEM-30".
- pipeline: pre-baked per peak (heightmap + texture, ~60-90 KB target at 128 grid + 512 WebP). Supersedes D-009 on-device Terrain Tiles fetch. Test peaks (Kinabalu, Everest) bundled as app assets; no runtime fetch, works offline.
- gate (D-010): developer keeps or drops after test peaks. If kept: bake all peaks to Supabase storage (~200-300 MB of free 1 GB), cloudy peaks fall back to A look (ramp + hillshade), on-demand download + 50 MB cache.
- renderer: Flutter Canvas.drawVertices with image shader (UNTESTED) else flutter_scene. Planner decides.
- limits: smeared steep walls, soft spires (30 m DEM), no clouds. ~60-70% of ref look.
- UNVERIFIED: AWS GLO-30 copy is -F licence; peak height 4057 vs 4095 (do not show mesh height; show list height).
