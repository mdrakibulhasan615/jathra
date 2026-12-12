---
id: D-004
title: Where peak data lives
type: grilling
afk: false
status: DONE
blocked_by: [D-001]
---

## Question
Peak list as bundled app asset (drift/JSON, offline) vs Supabase table vs both (bundled + server for versioning/requests). Data version and stable peak ids (like CITY-08). Climbs and wishlist: drift + sync like country marks (NFR-01)?

## Answer
Developer, 2026-12-05.
- peak list: bundled versioned asset (pattern of assets/geo/countries.v1.json), built by script from Wikidata, loaded into a drift table. Offline. No server copy.
- peak id: `peak:<Wikidata QID>` (e.g. peak:Q60967). Never changes.
- updates: new data version ships only with app update (M2). Hand fixes in one fixes file in repo, applied by the build script each run.
- data versions add or correct peaks; never remove a peak id.
- climbs + wishlist: drift tables, dirty flag + soft delete, sync to Supabase like places (T-011). Guests can log. New migration + RLS -> review: true.
- export (T-013) and account deletion include climbs + wishlist.
