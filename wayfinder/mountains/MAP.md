---
effort: mountains
status: DONE        # OPEN | DONE
---
# Map: M2 Mountains

## Destination
M2 spec in PLAN_OVERVIEW.md §4: MTN-01..05, MTN-07, self-reported label (MTN-06), first challenges. Exit check (§12): local peaks checked; ranks and climbs correct. Then M2 build tickets (T-NNN).

## Notes
- Android only, offline-first (drift + sync, NFR-01). Glass UI D20 (wayfinder/glass-redesign/SPEC.md). Budget zero: no paid data or API.
- No mountain code exists yet (2026-12-05).
- Mapbox globe 100 MAU cap (D17/D18): peak features should not push more users onto the globe.
- Malaysia and nearby first (PLAN §10).

## Decisions so far
<!-- One line per closed ticket. -->
- [Peak data source and licence](D-001-peak-data-source.DONE.md): Wikidata CC0 bulk + hand QID list for challenge peaks; no OSM (ODbL); prominence >=600 m gives ~3.3k rows.
- [Summit inclusion rule and list size](D-002-summit-rule.DONE.md): prominence >=600 m + always-in country high points, challenge peaks, all MY peaks >=1000 m (hand-checked); BestRank heights, whole metres; Antarctica no country rank.
- [Rank rule for equal heights](D-003-rank-ties.DONE.md): shared rank on whole metres, tie order prominence then name; scope filter World (default) / Continent / Country; "in Jathra" wording; ranks precomputed per data version.
- [3D mountain model technology](D-009-3d-model-tech.DONE.md): on-device mesh from free AWS Terrain Tiles, drawn with Canvas.drawVertices, colour ramp + hillshade, drag to rotate; no Mapbox, no imagery, no storage. Mapbox free MAU may be 25k not 100 (check).
- [Climb record shape](D-005-climb-record.DONE.md): Wishlist + 0..n summit climbs; year required, month/day optional; free-text route/partners/notes; photos share per-peak limit; Self-reported chip; offer country mark.
- [3D mountain model scope and plan tier](D-010-3d-model-scope.DONE.md): M2 last ticket; basic model free forever, all peaks, top of mountain page; fallback photo/placeholder; 50 MB cache; credit on About + under model. Gate: 1-2 peaks first, developer keeps or drops.
- [Where peak data lives](D-004-peak-data-home.DONE.md): bundled versioned peak asset -> drift; id peak:<QID>; never remove ids; hand fixes file; climbs + wishlist in drift, synced like places; in export + delete.
- [Missing peak requests and error reports](D-008-peak-requests.DONE.md): signed-in reports to a Supabase table (missing | error), 10/day server limit, no location; developer reviews in dashboard; fixes ship with app updates.
- [First challenge lists and free split](D-007-m2-challenges.DONE.md): country high points (main land), Seven Summits (8 peaks, either version), 14 eight-thousanders, Malaysia's 10 highest; all free in M2; count + ring + ticked list.
- [Mountains in the app navigation](D-006-mountains-navigation.DONE.md): Mountains pill tab first, then peak pin layer on map; top-left Mountains dropdown All/Climbed/Not climbed/Wishlist/None, same filter on share card.
- [Mountain page layout](D-011-mountain-page.DONE.md): ref-based order hero > name > height > ranks > challenges > climbs > photos > report; Wishlist hidden after climb; country offer in save sheet; fixed bottom buttons. Proto relief rejected -> D-012.
- [3D model look on real data](D-012-3d-model-look.DONE.md): option B: pre-baked Copernicus GLO-30 mesh + Sentinel-2 texture; Kinabalu + Everest bundled for the keep/drop gate; supersedes on-device Terrain Tiles.

## Not yet specified
(none: import script -> T-032; stats additions -> T-040)

## Out of scope
- GPS-verified climbs (MTN-06 badge): later per PLAN §12.
- Summit badges: later.
- Premium gating of challenge lists: M4 (D10, no purchases until M4).
- Friend leaderboards for summits: M3.
