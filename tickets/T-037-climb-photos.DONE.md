---
id: T-037
title: Photos on climbs
status: DONE
milestone: POST_MVP
complexity: normal
tdd: true
ui: true
review: true
designer_codes: false
external: []
depends_on: [T-034, T-036]
completed: 2026-12-06
fix_loops: 0
---

# T-037 Photos on climbs

✅ DONE 2026-12-06

## Goal
Attach photos to climbs (PHO-01), reuse T-012 pipeline. Decision: wayfinder/mountains/D-005.DONE.md.

## Acceptance criteria
- [x] Migration: photos.place_id check accepts `peak:Q\d+` (today '^place:[A-Z]{3}$'); optional climb link; per-place limit counts all photos of one peak.
- [x] Mountain page photos row shows photos of all climbs; "+" add (sign-in prompt for guests); "Private by default" label.
- [x] Deleting a climb with photos warns, removes storage objects first, then rows.
- [x] PGlite tests: limit per peak, owner-only access. Migration pushed only after developer says yes.

## Plan (Planner if high, else CEO)
- Read: wayfinder/mountains/D-005-climb-record.DONE.md, supabase/migrations/20261205000100_m1_photos.sql, lib/photos/photo_store.dart, lib/app/mountains/mountain_page_view.dart (photos row L89), climb delete (T-036).
- Migration: new file supabase/migrations/2026120800xxxx_m2_climb_photos.sql. place_id check -> `^(place:[A-Z]{3}|peak:Q[0-9]+)$`; add nullable climb_id uuid (FK climbs on delete set null or per D-005); limit trigger counts per place_id (works for peak). NOT pushed.
- App: reuse T-012 pipeline with place_id=`peak:<QID>` (+climb_id). Mountain page photos row: all photos of peak, "+" add, guest -> sign-in prompt, "Private by default" label.
- Climb delete: if photos linked, warn dialog (Cancel first), delete storage objects first, then rows, then climb.
- Tests: PGlite (supabase/tests: per-peak limit, owner-only, bad id rejected) + Flutter tests (delete order, guest prompt).
## Design (Designer)
Spec only. Reuse lib/photos/photo_gallery.dart (PhotoGallery, _AddTile, _Broken, _Spinner, "Try again" AppButton) in the `photos` slot of MountainPageView. No new tokens. No new glass (no Flutter border on glass; rim from shader).
- Row: header "PHOTOS (n)" (TextStyles.label, same as gallery). Under it a hint line "Private by default" (TextStyles.bodySm, Palette.ink2, lock icon Ph, 16 dp scaled). Then horizontal strip: add tile first, thumbs newest first, all climbs of the peak. Gap Gap.x2, tile = existing thumb size, radius from gallery. Strip is a scroll row (no pill/sheet overlap; Column in scroll view, no RepaintBoundary between moving parent and Glass).
- "+" tile: _AddTile, 48 dp min target, label "Add photo". Tap -> existing picker pipeline, place_id peak:<QID> + climb_id (latest climb, or chosen if >1: reuse climb picker if exists, else latest).
- Thumb tap -> existing fan/viewer from PhotoGallery. Semantics "Photo i of n".
- Guest/signed out (store null): one glass row, Ph.userCircle icon + "Sign in to add photos" (existing line, existing sign-in route on tap). No "+" tile, no "Private by default" hint.
- Empty (signed in, 0 photos): "+" tile + text "No photos yet. Add one from your gallery."
- Loading: 3 shimmer-free placeholder tiles (fillSecondary) + _Spinner label "Loading photos". No animation beyond spinner.
- Error: text "Could not load photos." + AppButton "Try again" (secondary, Ph.arrowsClockwise). Per-thumb load error: _Broken (still deletable).
- Add limit reached (per-peak limit error): existing error text from photo_gallery message mapper; "+" stays focusable, shows banner/text, not disabled-silent.
- Adding: "+" tile shows _Spinner while uploading, disabled; thumb appears on success.
- Delete-climb dialog (GlassDialog, existing _confirmDelete). Title "Delete this climb?". Body no photos: existing text. Body with photos: "This also deletes its 1 photo. You cannot undo this." / "This also deletes its 3 photos. You cannot undo this." Buttons stacked full width: "Cancel" (autofocus, first), "Delete climb" (destructive). While deleting: destructive shows busy, both disabled; on storage error: stay open? no: close, show GlassBanner "Could not delete photos. Try again." and keep climb.
- Motion: none new. Reduced-motion: nothing to disable.
- Contrast: ink2 on glass passes per SPEC table; hint 14+ size.
## Build notes (Builder)
- Migration supabase/migrations/20261208000100_m2_climb_photos.sql (NOT pushed): place_id check `^(place:[A-Z]{3}|peak:Q[0-9]+)$`; climb_id uuid null; composite FK (user_id, climb_id) -> climbs(user_id,id) on delete set null (climb_id). Limit trigger unchanged (per place_id = per peak).
- photo_store.dart: Photo.climbId, PhotoStore.add(climbId:). supabase_photo_store: climb_id in cols + insert. photo_adder: makePhotoAdder(climbId:).
- photo_gallery.dart: "Private by default" hint (Ph.lock) only when store != null. Ph.lock = 0xe2fa (from Phosphor css memory, not seen on device: check in a shot).
- mountain_page.dart: photos slot = PhotoGallery(placeId: peak id), signed-in only store; adds link to latest climb. photoCounts from store.list(peakId) by climbId. Delete: re-list, store.delete each photo of climb, then deleteClimb; error -> climb kept + GlassBanner "Could not delete photos. Try again."
- test/app/fakes.dart: FakePhotoStore.add got `climbId` param (interface change, compile only).
- Not built (design spec says strip): reused existing fan gallery as the brief said; no per-climb picker (latest climb only).
- Checks: flutter analyze clean; t037 tests + t035/t036/photos tests pass; supabase tests 164 pass.
## Test report (Tester)
Result: PASS (name of lock glyph unverified)
- flutter analyze: no issues. flutter test -j 2: 690 pass, 63 skipped, 0 fail. supabase tests: 164 pass, 0 fail.
- AC1 migration (peak id check, climb link, per-peak limit): PASS (climb_photos_access.test.mjs).
- AC2 mountain page row, guest sign-in prompt, "Private by default": PASS (t037_gallery_test). Design spec strip not built; fan gallery reused per brief.
- AC3 delete warns, photos before climb, error keeps climb: PASS (t037_delete_wiring_test). Storage-objects-before-row not unit-tested (no client fake).
- AC4 PGlite limit + owner-only: PASS. Push not done (needs dev yes).
- Ph.lock 0xe2fa: glyph exists in Phosphor-Light.ttf cmap (glyph 403). Font post table is v3 (no names), so "is a lock" not provable from file. Matches Phosphor css ph-lock from memory. Needs one shot/device look.
- Not tested: device render, latest-climb pick in UI.
## Review verdict (Reviewer)
<!-- VERDICT: PASS | NEEDS_FIXES -->

## Developer sign-off
- [x] Approved on: 2026-12-06
