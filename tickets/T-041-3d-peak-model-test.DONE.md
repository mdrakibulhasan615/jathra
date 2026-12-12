---
id: T-041
title: 3D peak model on two test peaks
status: DONE
milestone: POST_MVP
complexity: high
tdd: false
ui: true
review: true
designer_codes: false
external: []
depends_on: [T-036]
completed: 2026-12-12
fix_loops: 2
---

✅ DONE 2026-12-12

# T-041 3D peak model on two test peaks

## Goal
Rotatable 3D hero on the mountain page for Kinabalu and Everest only. Gate: developer keeps or drops it after this ticket. Decisions: wayfinder/mountains/D-010, D-012 (.DONE.md). Proto: wayfinder/mountains/proto/3d/ (tools/bake.py, render.js).

## Acceptance criteria
- [x] Bake tool in repo (from proto bake.py): Copernicus GLO-30 heightmap + Sentinel-2 L2A TCI texture, least-cloud scene; ~128 grid + 512 WebP target; output bundled assets for the 2 peaks. Raw downloads git-ignored. (Everest: change 1 values.)
- [x] Flutter renderer (Planner picks: Canvas.drawVertices with image shader vs flutter_scene): fixed 30 deg tilt, horizontal drag = yaw, edges faded, true scale.
- [x] Hero shows model for the 2 peaks; other peaks keep T-036 fallback (glass placeholder; "newest climb photo" was never built).
- [x] Small "Terrain data" link under model opens credits.
- [ ] 60 fps drag on S23 Ultra; no memory creep on page open/close (globe lesson). NOT CHECKED: developer skipped; moved to T-044.
- [x] Developer decision recorded: keep (2026-12-12); all-peaks work = T-044, future milestone.

## Plan (Planner if high, else CEO)
- renderer: Canvas.drawVertices(Vertices.raw) + ImageShader; no new dependency. Slow -> grid 96. SPIKE fps on S23 first (Impeller untested).
- add: tool/geo/bake_peak3d.py; assets/peaks3d/{Q60967,Q513}.{bin,webp,json} + SOURCES.md; lib/app/mountains/peak3d.dart (math, loader, Peak3dView). change: pubspec.yaml, mountain_page.dart (pass `hero:`), settings/credits_sheet.dart (Sentinel years "2020, <everest>"). No .gitignore change (raw: tool/geo/raw/peaks3d/).
- ids: peak:Q60967, peak:Q513; const peak3dIds; file stem = QID. assets: bin 128x128 uint16 LE m row0=north; webp 512 TCI 1-99.5 stretch q80; json {grid,sizeKm,base,scene,date,cloud,copPeak}; <=100 KB/peak.
- bake: `python -I tool/geo/bake_peak3d.py <QID> --half-km N [--scene id] [--max-scenes 8]`; numpy+Pillow; STAC POST earth-search.aws.element84.com/v1/search; COP tile from floor(lat/lon); UTM zone from lon; asserts: DEM covers bbox, max within 200 m of list, nodata <1%. Everest snow != cloud: pick by eo:cloud_cover, prefer Oct-Dec. Box: Kinabalu 7 km, Everest 10 km. Reuse proto/3d/raw cache.
- math (km, true scale): yaw about y; tilt 30; fov 30; D=11.5*max(1,0.9h/w) (scale with box size); look y=0.45*peakY; drag yaw += dx*0.008.
- edge fade: rr=hypot(u,v); 1-smoothstep(0.62,0.98,rr) as grey vertex colour, BlendMode.modulate, no alpha.
- draw order: 8 precomputed Uint16 index buffers per yaw octant, far->near. Reuse position list; dispose old Vertices; repaint via ValueNotifier yaw.
- memory: rootBundle + instantiateImageCodec; dispose image, Vertices, notifier; late load disposes own image.
- gesture: onHorizontalDragUpdate only. fallback: unknown id/load error/bad bin -> hero null (glass placeholder). a11y: "3D model of <name>. Drag sideways to turn."
- tests: math+octants; bad bin throws; widget with fake loader (hero/link/credits/fallback/drag/scroll/dispose); device gfxinfo p90 <=16.6 ms, PSS creep <~2 MB over 10 cycles.
- note: T-036 never built "newest climb photo" hero; fallback today = placeholder only. Not in scope; tell developer.
## Design spec (Designer; overrides Plan on conflict)
- tree: `_Hero` 4:3 max 320 > ClipRect > Peak3dView (no Glass/card/fill) + "Drag to turn" bottom-left + "Terrain data" bottom-right + Back top-left.
- bg fix: modulate fade ends black, not Palette.bg. saveLayer(rect, Paint()..blendMode=BlendMode.screen) around drawVertices; check fps.
- link: Press, min Gap.tap, Gap.x2 inset, bodySm 12 ink2 underlined, label "Terrain data credits" -> showCreditsSheet. hint: bodySm 12 ink3, IgnorePointer, no semantics, hides after first drag. captions text scale cap 1.3.
- Back button fill -> Palette.scrim always.
- start yaw: Q60967 150deg (match proto/3d/b_yaw150.png; verify sign), Q513 45deg (check on device).
- states: loading = empty bg; error/bad bin = existing glass placeholder (shared widget, outside any opacity), no captions. focus ring 2 dp Palette.focus.
- motion: model fade-in + hint fade-out Motion.base/ease via Motion.of. No auto-spin/inertia.
- a11y: label "3D model of <name>. Drag sideways to turn."; onIncrease/onDecrease ±45deg; arrow keys ±15deg.

## Build notes (Builder)
- new: tool/geo/bake_peak3d.py, assets/peaks3d/ (6 + SOURCES.md), lib/app/mountains/peak3d.dart, test/app/t041_{peak3d,shots}_test.dart. edit: mountain_page.dart, mountain_page_view.dart (HeroPlaceholder, Back scrim), credits_sheet.dart (comment), pubspec.yaml, PROJECT_CONTEXT.md (bake cmd).
- ~77 KB/peak. scenes: Kinabalu S2A_50NMM_20200808, Everest S2A_45RVM_20201218. analyze clean; test -j 2: 737 pass, 65 skip. shots .shots/t41_*.png.
- deviations: credits year stays 2020; painter fills bg inside RepaintBoundary; fade-in = layer alpha; texture gamma 0.9, corners black.
- open (keep/drop input): Everest washed out (TCI clips snow); faded near ridge draws dark on snow. Untried fixes: raw bands/hillshade, vertex alpha.
- not done: device fps/PSS/Impeller/Everest yaw (no adb); graphify update; stray ignored tool/geo/raw/peaks3d_tmp/.

## Change 1 (developer 2026-12-12: better Everest, "basecamp and stuff")
- Everest only: Base Camp, Camp 1-4, Summit markers + South Col route line, turn with model; hidden/dimmed when behind terrain. Wider box so Base Camp fits; grid/texture up if fps budget allows (<=250 KB). Better snow/texture.
- coordinates hand-entered, approximate; bake self-check: DEM height near known camp altitude.
- built: route/markers/labels/occlusion in peak3d.dart; bake --center --grid --tex --bands; Q513 12 km, grid 192, tex 1024 raw B04/03/02, 213 KB, start yaw 70; Kinabalu byte-identical. analyze clean, 740 pass. camp positions from memory, altitude-checked only. device unchecked, frame cost up (2.3x tris).

## Test report (Tester)
- loop 0: FAIL visual (Everest): dark cut across snow (edge fade darkens opaque verts, peak3d.dart:49-51,337), washed-out white, blotchy halo (TCI clips snow). Kinabalu OK. Code/non-device checks PASS: analyze, 737 pass, debug APK. No device: fps/PSS/Impeller/yaw/TalkBack unchecked.
- loop 1 (builder): vertex alpha fade (screen layer removed) + DEM hillshade on snow, rebake. PASS non-device: analyze, 738 pass, debug APK. Everest OK; minor pale rim haze + few cyan pixels. Device checks open (no adb).
- developer 2026-12-12: skip phone check (fps/PSS/Impeller/yaw stay unverified).
- review: PASS, no blockers. Licence wording checked from memory only.

- loop 2 (builder): FAIL change 1: labels read as wrong dot (placeLabels/_place, up to 72 dp, no nearest-dot check); per-point _Camera alloc in hidden().
- loop 2 result: PASS (non-device): tags BC/C1-C4/Summit + legend; analyze, 740 pass, debug APK. Minor: crowded dots lose tag. Review change 1: PASS; recommendation "Route approximate" in visible legend (open).

## Developer sign-off
- [x] Approved on: 2026-12-12
