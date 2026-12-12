# HANDOFF: M2 Mountains done -> M3 Friends

## Done (M2, 2026-12-12)
- Works: peak list (Wikidata asset), Mountains tab + 4 challenges, mountain page, climb log + wishlist (sync, export, delete), climb photos, peak reports, map peak pins + filter, summit stats + credits, 3D hero for Kinabalu + Everest (kept).
- Milestone review PASS after 1 fix (sign-out warning now counts unsynced climbs + wishlist). 8 Supabase migrations live.
- Deferred: T-044 3D all peaks (future; developer go-ahead first).
- Not checked on phone: photo screens after migration push, 3D speed + memory, pin tap/clusters (T-043).

## Next
- M3 Friends (PLAN_OVERVIEW §6, §11 SAFE-02, §12): no tickets yet -> load `ceo-intake` for M3.
- Open tickets: tickets/T-043-peak-pin-tap-size.md (TESTING, phone check), tickets/T-042-photo-carousel-loop.md (BACKLOG).
- Open decisions: D14 (lifetime purchase, trip limits, min age 13 proposed, logo), D15 legal check, D17/D18 Mapbox limit (ES13).
- External: ES11 keystore, ES12 publish policy/terms + share APK, ES13 Mapbox MAU check, throwaway-account delete test.

## Read first
- PROJECT_CONTEXT.md, LESSONS.md, PLAN_OVERVIEW.md §6, §11, §12.

## Watch out
- docs/legal/PRIVACY.md lacks climbs, wishlist, peak reports: fix before ES12.
- Signed in + offline: climb delete fails. Photo added right after a new climb can show "Upload failed". Export lacks photo climb_id.
- AreaMarks not in unsynced count: add when area marking ships (M4).
- Phone holds developer data: never uninstall or clear data on R5CW22W65RF.
