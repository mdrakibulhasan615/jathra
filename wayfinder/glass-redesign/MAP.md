---
effort: glass-redesign
status: DONE
---
# Map: Dark liquid-glass redesign + green map

## Destination
A fixed spec for the new dark liquid-glass design system (tokens, glass recipe, font, icons, radius rules, map controls, bottom pill) and for the third map look (dark green/grey terrain on MapLibre), proven on the S24+. Output: the spec in `PLAN_OVERVIEW.md` and MVP build tickets (T-) placed before the beta APK (T-014).

## Notes
- Style source: the developer's Instagram references (rondesignlab "Vexto" concept) + the button-rules reel. Copy the style exactly; make our own icons, screens and content (no studio screens, logos or bus art).
- Settled in grilling (2026-12-03, `grilling-round1.md` + round 2):
  - Dark glass only. Remove the light theme, the theme switch and the glass-crack transition (T-015).
  - Whole app restyle; the new design system replaces T-002.
  - Font: a free OFL geometric font (Outfit/Urbanist class, weights 200-500), chosen from a prototype. Replaces Inter (D11).
  - Status colours: keep Been/Lived/Wishlist hues, tuned for dark glass; orange = Wishlist + warning accent; never colour alone.
  - Navigation: floating glass pill at the bottom with 3 tabs (Map, Stats, Settings). Map controls = round glass buttons on the right (search, map choice, locate, zoom). The locate button has NO dashed ring (developer correction 2026-12-03).
  - Trip position marker (M5, later): a navigation arrow in a round glass disc with a white dashed circle around it, moving along the trip route like the reference (and like Google Maps navigation).
  - Map choice: a glass button on the map (Simple flat / Globe / Green), remembered.
  - Lines: thin white borders, dashed disputed borders, white solid/dashed route style (for M5).
  - Icons: Phosphor "light" (MIT), one line width; own line art for large pictures.
  - Numbers: large thin numerals, dimmed tail ("12 of 197", "6.1%"); small labels.
  - Button rules: concentric radii (inner = outer − padding, border counts as padding); large gap → own radius.
  - Green map: bundled NASA Blue Marble / Natural Earth raster tinted dark green + Mapterhorn hillshade on MapLibre; dark green vector + hillshade closer in; tilt, flat mountains. Mapbox satellite only on globe and 3D route. Match the reference green + grey exactly (shading gives the 3D feel).
  - Build inside the MVP before T-014. T-008 can run in parallel.
- Research on disk: `research-liquid-glass.md`, `research-green-map.md`.
- Prototypes go in `wayfinder/glass-redesign/proto/` (never in `lib/`). Test on the S24+ (ES1 done). Use the ui-craft and ui-ux-pro-max skills.

## Decisions so far
<!-- One line per closed ticket. -->
- [Rollout order and build tickets](D-006-rollout-and-tickets.DONE.md): T-022 foundation → T-023 map + nav → T-024 green map ∥ T-025 screens → T-026 share card, all before T-014; T-021 approved; dark share card; delete old theme (tag first); disputed borders POST_MVP; motion from the developer's reels (jiggly tab highlight, staggered glass box entry); fix stats scroll flicker + overscroll black; subtle edge colour fringe (`ref-edge-colour-distortion.jpg`).
- [Green map look and colours](D-002-green-map-look.DONE.md): A Moss, RICH z0-6 (20.5 MB, NASA Blue Marble + baked hillshade) from app storage; darken Antarctica and Greenland.
- [Glass design system spec](D-004-design-system-spec.DONE.md): `proto/system/SPEC.md` approved; map dims 50% behind Stats/Settings; compact chips on the map card only; Cancel first in dialogs; status fills by zoom (tint + pattern that shrinks, solid tint when zoomed out).
- [Glass recipe over the live map](D-001-glass-over-map.DONE.md): own shader (recipe B) over both maps, raster p90 ≤ 6 ms; package rejected (4x cost); frosted fallback when shader filters are unsupported.
- [Font choice](D-003-font.DONE.md): Outfit (OFL, 200-500, ~191 KB static) replaces Inter; cap text scale for large numerals, icons scale with text.
- [Green map data and app size](D-005-green-map-data.DONE.md): maplibre 0.4.0 has hillshade, raster paint and tilt (no 3D); bundled files load via app storage (`file://`, device test); Mapterhorn DEM too big to bundle (z0-6 = 278 MB) → pre-render hillshade; size options small (+5-12 MB) or rich (+40-70 MB); OpenFreeMap online closer in.

## Not yet specified
<!-- Empty: share card, screen layouts and motion were settled in D-006; disputed borders moved to Out of scope. -->

## Out of scope
- Light theme: developer chose dark only.
- Liquid-Glass-Android as a dependency: native Views only; we copy its shader method.
- Real 3D mountains on the green map: MapLibre has no terrain mesh; real 3D stays on Mapbox (M5 replay).
- iOS: D2.
- Dashed disputed borders: needs a new dataset; POST_MVP (D-006).
