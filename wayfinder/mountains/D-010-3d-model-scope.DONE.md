---
id: D-010
title: 3D mountain model scope and plan tier
type: grilling
afk: false
status: DONE
blocked_by: [D-009]
---

## Question
PLAN §2 says 3D mountain views are a later Premium addition. Developer now wants the 3D model on the mountain page. In M2 or later? Free or Premium (no paywall until M4, D10)? All peaks or a subset (e.g. challenge peaks, MY peaks)? Fallback when no model (photo/hillshade).

## Answer
Developer, 2026-12-05.
- tech: D-009 option (c): on-device mesh from AWS Terrain Tiles, colour ramp + hillshade, drag = yaw. No imagery, no Mapbox.
- milestone: M2, last ticket (cannot block rest of M2).
- tier: basic rotating model free forever. Premium extras (tilt, detail, fly-around) decided in M4.
- peaks: all peaks in the list (tiles fetched on demand).
- page: model replaces hero photo at top; user photos stay in Photos row.
- fallback (no model, e.g. offline uncached): newest climb photo, else plain glass area "3D view needs internet once".
- cache: 50 MB on disk, oldest-first eviction.
- credit: About screen + small "Terrain data" link under model (text in D-009).
- gate (developer 2026-12-05): build for 1-2 peaks first (proposed Kinabalu + Everest); developer decides keep or drop before all peaks. No Blender for now (on-device mesh needs none); Blender-made GLB only as a look comparison if the proto looks weak.
- supersedes PLAN §2 line "3D mountain views are a later Premium addition" (basic view only).
