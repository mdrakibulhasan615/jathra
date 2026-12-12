---
id: T-050
title: Share photos with friends
status: DONE
milestone: POST_MVP  # MVP|POST_MVP
complexity: high  # normal|high (high = Reviewer runs)
tdd: true
ui: true
review: true
designer_codes: false
external: []
depends_on: [T-048]
completed: 2026-12-12
fix_loops: 1
---

✅ DONE 2026-12-12

# T-050 Share photos with friends

## Goal
M3 (PLAN_OVERVIEW §6 + "M3 spec"). Per-photo Private (default) / Friends; friend gallery; report a photo.

## Acceptance criteria
- [x] Existing photos stay private
- [x] Friends see shared place and climb photos only; storage policy enforces it for direct file paths
- [x] Hide map / hide summits also hides those photos
- [x] Caption word filter server-side
- [x] Report a photo; moderation script can remove it
- [x] Access tests for every viewer type, rows and files

## Plan (Planner if high, else CEO)
- new: supabase/migrations/20261217000100_m3_photo_sharing.sql, supabase/tests/photo_sharing_access.test.mjs. edit: tool/moderation/mod.mjs (+test), lib/photos/{photo_store,supabase_photo_store,photo_gallery}.dart, lib/social/{friends_remote,supabase_friends_remote}.dart, lib/app/friends/{friend_profile_view,friends_tab}.dart, lib/app/account/export.dart, test/app/{fakes,friends_fakes}.dart.
- sql: photos.visibility check in ('private','friends'), default private; grant update(visibility) + owner update policy. definer private.photo_visible(viewer,owner,place_id,visibility) = owner OR (friends AND can_view_profile AND NOT(place:% AND hide_map) AND NOT(peak:% AND hide_summits)); photos_select_friend policy; storage.objects select policy via definer private.photo_object_visible(viewer,name) over path+thumb_path. insert/delete stay owner-only.
- sql: caption trigger (private.blocked_words, raise 'caption_blocked'); reports item_type CHECK drop+add ('user','photo'); rpc report_photo(photo uuid,reason text,note text) like report_user: same lock + 10/24h, invisible/own -> 'photo_not_found', no auto block; mod_remove_content handles 'photo' (raise 'objects_present' if objects remain, delete row, mark reports actioned). mod.mjs remove: storage DELETE of both objects before rpc.
- dart: Photo.visibility; PhotoStore.setVisibility + listShared(ownerId); FriendsRemote.reportPhoto (photo_not_found -> notFound); showPhotoViewer +onReport/+onVisibility (owner: "Share with friends" switch + Delete; friend: Report, no Delete); FriendProfileView +PhotoStore? photos (null = no card), flat thumb grid; _ReportDialog -> public ReportDialog; export adds visibility.
- note: signed URLs stay valid to expiry (15 min). Live push queues behind ES19; agents do not push.
- CEO: caption trigger is `before insert or update of caption, visibility` (an old caption cannot be shared unfiltered).
- tests first (done): supabase/tests/photo_sharing_access.test.mjs, tool/moderation/mod.test.mjs (+3). authenticated needs usage on schema private + execute on policy fns.
- tdd list: rows AND storage.objects for owner, friend (shared/private), hide_map, hide_summits, stranger, pending, blocked both ways, suspended viewer/owner, anon; friend cannot update; 'public' rejected; caption insert+update; existing rows private; report_photo cases + 10/24h; mod rpc (objects_present, ok, authenticated denied); mod.mjs order; flutter: toggle, friend card grid/empty/failed, viewer friend mode, report flow, export.
## Design (Designer)
- D20 tokens, no new. Viewer owner: existing close/trash row, image, bottom box (margin+padding Gap.x4, bgRaised, rim hairline, Corners.card) with SwitchRow 'Share with friends', sub on 'Friends can see this photo.' / off 'Only you can see this photo.'; disabled while saving; fail -> keep value + live 'Not saved. Try again.' (or photoErrorMessage). Gallery lock line stays 'Private by default'.
- Viewer friend: no trash/bar; top-right _CircleButton(Ph.flag,'Report photo',ink); after send button gone, live 'Report sent.'; close keeps autofocus.
- ReportDialog(title,body,action,send): user strings unchanged; photo 'Report photo' / 'We check the report. This user is not blocked.' / 'Report'; notFound -> 'This photo is not available.'
- Profile card _card('Photos (n)') after wishlist, gap x3; 'Photos' while loading/failed; no card if photos==null or profile not loaded; photo failure never fails profile.
- Grid: GridView.count 3 (>=600 px: 5), Gap.x2, shrinkWrap, no scroll, padding 0, 1:1 cover, Corners.lg, fillSecondary, hairline; no glass/shadow/RepaintBoundary; cacheWidth tile*dpr.
- States: 'Loading photos…'; '@name has not shared any photos yet.'; 'Photos did not load.' (offline 'No connection. Try again when you are online.') + secondary 'Try again' (Ph.arrowsClockwise); broken thumb Ph.warningCircle ink3.
- a11y: thumb 'Photo i of n, {country|peak name}' (+', could not load'); name fallback 'This friend'. Motion: existing only.
- MUST (privacy): on account switch also close viewer + report dialog, send no report.
## Build notes (Builder)
- new: migration 20261217000100_m3_photo_sharing.sql, lib/app/friends/{friend_photos_card,report_dialog}.dart, test/app/friend_photos_test.dart; edited per Plan + PROJECT_CONTEXT photos line.
- results: DB 314/314, mod 9/9, analyze clean, flutter -j 2: 855 pass / 111 skip / 0 fail. Not pushed.
- deviations: caption filter substring words + exact shit/rapist only; unshare skips filter; photos list/listAll now filter user_id; 2 path indexes.
- open: pre-T-050 app build would list friends' shared photos as own after push; legal text added by CEO.
## Test report (Tester)
- PASS 2026-12-12: DB 315/315, mod 9/9, analyze clean, flutter -j 2 855 pass / 111 skip / 0 fail, apk debug builds. All ACs tested; added caption visibility-change test.
- not tested: device, live storage policy / mod.mjs remove (not pushed, ES19).
- loop 1 PASS: added test/app/t050_shots_test.dart (.shots/t050_*.png match Design, 200% ok); analyze clean, flutter -j 2 855 pass / 116 skip / 0 fail.
- CEO: after test, added photo-sharing text to docs/legal/{PRIVACY,TERMS}.md.
## Review verdict (Reviewer)
- loop 1: NEEDS_FIXES. (Tester) add T-050 screenshots; (CEO, done) PRIVACY upload date + sentence fix. SQL/code: no blocking defect; migration safe for live data.
- loop 1 re-review: PASS. No recommendation.
- live: migration 20261217000100 not pushed (would also push blocked T-048, ES19).

## Developer sign-off
- [x] Approved on: auto, developer 2026-12-12 (M3 AUTONOMY)
