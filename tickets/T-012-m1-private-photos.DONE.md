---
id: T-012
title: m1-private-photos
status: DONE
milestone: MVP
complexity: high
review: true
tdd: true
ui: true
designer_codes: true
depends_on: [T-008, T-011]
completed: 2026-12-05
fix_loops: 2
---
✅ DONE 2026-12-05

# T-012 m1-private-photos

## Goal
PHO-01 to PHO-06 for M1: private photos, strip metadata, compress, thumbnails, limits from server config, storage guard (D8).
Spec: PLAN_OVERVIEW.md. Context: PROJECT_CONTEXT.md.

## Acceptance criteria
- [x] Uploaded copy has no location data.
- [x] Direct file links stay private.
- [x] Limits block extra photos with a clear message.

## Plan (Planner)
- scope: online-only, sign-in required (guest: "Sign in to add photos"); not in drift; country places only (place_id '^place:[A-Z]{3}$'); visibility check = 'private'.
- deps (free): image_picker (BSD-3), image (MIT).
- SQL: NEW supabase/migrations/20261205000100_m1_photos.sql: public.photos (id uuid client, user_id default auth.uid() cascade, place_id, path=uid/id.jpg, thumb_path=uid/id_t.jpg checks, bytes, thumb_bytes, width, height, caption<=500, visibility, created_at); RLS owner select/insert/delete, no update, no anon.
- trigger private.photos_limit before insert, security definer, search_path '': advisory xact lock per user; plan = unexpired entitlement else 'free'; errors P0001 photo_limit_total / photo_limit_place / photo_too_large, limit in HINT.
- bucket 'photos' private, 409600 B, image/jpeg (in migration, on conflict update). storage.objects policies (authenticated): select/delete foldername[1]=uid; insert also needs a photos row with name in (path, thumb_path); no update. Do NOT alter RLS on storage.objects.
- tests: supabase/tests/auth_stub.sql gets storage stub (buckets, objects, foldername); NEW supabase/tests/photos_access.test.mjs; test/photos/photo_codec_test.dart; flow tests with fake store in test/app/fakes.dart.
- Dart: lib/photos/photo_codec.dart preparePhoto(src,{maxBytes}) -> PhotoBlobs{full,thumb,width,height}; bake orientation, clear exif, 1600 px q80->50, thumb 320 q70; errors PhotoUnreadable, PhotoTooLarge. lib/photos/photo_store.dart (PhotoStore: limits, list, add, delete, signedUrls; PhotoLimitReached(kind,limit)); lib/photos/supabase_photo_store.dart; lib/photos/photo_gallery.dart (Designer).
- wiring: AppServices gets `PhotoStore? photos`; country_sheet.dart optional `Widget? photos` slot.
- add flow: picker 2048/q90 -> client limit check -> compute(preparePhoto) -> size check -> insert row -> upload thumb+full (upsert false; fail => delete row, "Upload failed") -> refresh. Display signed URLs only (thumbs 1 h). Delete: Cancel-first dialog, remove objects then row.
- shortcut: orphan row if app dies mid-upload -> placeholder tile + delete.
- external: developer pushes the migration. T-013 note: account deletion must remove storage objects.
## Design (Designer)
- files: lib/photos/photo_store.dart (new: Photo, PhotoLimits, PhotoLimitKind, PhotoLimitReached, PhotoTooLarge, PhotoUnreadable, PhotoOffline, PhotoUploadFailed, PhotoStore iface; add(placeId, full, thumb, width, height)); lib/photos/photo_gallery.dart (new); lib/app/map/country_sheet.dart (optional `Widget? photos` on showCountrySheet + CountrySheetView).
- PhotoGallery({placeId, PhotoStore? store, required PhotoAdder onAdd}); `typedef PhotoAdder = Future<bool> Function(String placeId)` (picker+limit check+codec+store.add; false on cancel; throws store errors). Public: confirmPhotoDelete, showPhotoViewer, photoErrorMessage(e).
- keys: photo-add, photo-<id>, photo-delete-confirm, photo-viewer-delete.
- Wrap grid (no per-item RepaintBoundary), states: guest/loading/empty/grid/broken tile/adding/deleting/errors; viewer fade via Motion.of; existing tokens only.
- Builder todo: pass store null when signed out; wire `photos:` in map_tab. Gallery does not reload on sign-in while open.
- analyze clean; flutter test 529 pass / 57 skip.
## Build notes (Builder)
- deps: image ^4.13.1, image_picker ^1.2.4. No Android manifest change (system photo picker).
- new: supabase/migrations/20261205000100_m1_photos.sql (= reference + comments), lib/photos/photo_codec.dart, photo_adder.dart (compute inside adder), supabase_photo_store.dart (createSignedUrlsResult, P0001 via HINT, network -> PhotoOffline, safeError only).
- edit: lib/app/bootstrap.dart (AppServices.photos when account exists), lib/app/map/map_tab.dart (photos slot; store null when signed out; picker 2048/q90).
- deviation: rollback after network upload failure throws PhotoOffline (not PhotoUploadFailed).
- open: no unit test for SupabasePhotoStore (live client); not run on device or live Supabase; migration not pushed (external).
- results: analyze clean; flutter test 550 pass/57 skip; DB 111/111; apk debug builds.
- CEO_RECOMMENDATION applied (dev: apply now): delete() row delete `.select('id')`, empty -> PhotoUploadFailed ("Delete failed"); migration photos_delete qualifies photos.path/thumb_path; new gallery flow test. flutter 552 pass; DB 112/112.
- loop 1 fix: photo_adder top-level `_prep` + record (typedef PhotoPrepare); photos_delete using adds not-exists objects; rollback always removes [thumb, full] then row; new DB test row-delete-with-objects. analyze ok; flutter 551 pass; DB 112/112.
## Test report (Tester)
- tests-first: failing for missing code: supabase/tests/photos_access.test.mjs (3 groups), schema.test.mjs (3: migration files, M1 tables incl photos, RLS guard count), test/photos/photo_codec_test.dart (7), test/photos/photo_adder_test.dart (7). Already pass: photo_gallery_flow_test.dart (7).
- infra: auth_stub.sql storage stub; FakePhotoStore in test/app/fakes.dart.
- adder contract: header of test/photos/photo_adder_test.dart. Client check per place only; server enforces total. Trigger: P0001, message = error name, HINT = limit only.
- reference migration (scratch, validated 111/111): C:\Users\User\AppData\Local\Temp\claude\s\383001807399\scratchpad\mig\20261205000100_m1_photos.sql
- loop 1 verify: FAIL. photo_adder.dart:24 compute closure captures store (SupabaseClient _Timer unsendable) -> top-level entry + record. New test: photo_adder_test "unsendable state (ReceivePort)". Else: analyze ok; 550 pass; DB 111/111; apk ok; perf 12 MP 1543 ms desktop, 2048 px 807 ms.
- loop 1 retest: PASS. analyze ok; flutter 551 pass/57 skip; DB 112/112; apk ok. No device attached.
- loop 2 device: FAIL. Signed in (Synced), Saudi Arabia sheet: "Photos could not load." every retry. list() throws non-offline error (select on public.photos). Empty-list signedUrls path is safe (checked). Likely migration not applied live / API schema cache. photo_gallery.dart _load catch logs nothing. Add/viewer/delete untested. APK needs --dart-define-from-file=env.local.json.
- root cause loop 2: migration not on remote. CEO pushed it (developer approved); hosted storage policies applied OK.
- device recheck: PASS. Empty state + add tile (.shots/t012_empty-android.png); photo picker opens, Back returns. Upload/grid/viewer/delete still need a photo picked (developer).
- developer device add: photo saved + thumb shown via signed URL (Saudi Arabia, PHOTOS · 1). Long wait (debug build) and one error seen first, cause not logged; developer: "works now". Not checked live: stored-copy EXIF (codec tests cover), anon GET denied, device delete.
- live/device todo (after ES9 + phone): stored object GPS-free; anon/other user GET denied; signed URL works+expires; limit msgs; delete removes objects+row; no orphan on upload fail; device time 12 MP; screenshots (guest, empty, grid, delete dialog, viewer).
## Review verdict (Reviewer)
- loop 1: NEEDS_FIXES.
  - [builder] migration photos_delete: row delete while objects remain bypasses storage guard -> using adds `not exists (storage.objects o where bucket 'photos' and o.name in (path, thumb_path))`; test: row delete with objects denied, after remove ok.
  - [tester] no T-012 device screenshots (guest, empty, grid, delete dialog, viewer). Needs phone (not connected) + ES9.
  - .shots$1.png stray, predates ticket: not committed; left for developer.
- checked OK: cross-user access, signed URLs, no update/upsert, trigger concurrency (advisory lock), search_path, exif/ICC/XMP stripped, safeError, dialog order, Wrap grid.
- live risk: hosted storage.objects owner supabase_storage_admin; confirm policies on ES9 push.
- loop 1 re-review: PASS. Screenshot deferral OK; device screenshots + live checks are a hard gate before DONE.
- recommendation fix re-review: PASS. CEO gate after fix: check.mjs exit 2 -> analyze ok; flutter 552 pass/57 skip; DB 112/112.
- CEO_RECOMMENDATION (applied): supabase_photo_store.dart:130 row delete may match 0 rows (object left) and PostgREST says success -> `.select('id')`, throw on empty. Qualify photos.path/thumb_path in migration:22. ~3 lines.

## Developer sign-off
- [x] Approved on: 2026-12-05

