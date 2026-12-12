---
id: T-046
title: Friend requests by username
status: DONE   # BACKLOG|PLANNING|DESIGNING|BUILDING|TESTING|REVIEWING|DEV_CHECKIN|DONE|BLOCKED
milestone: POST_MVP  # MVP|POST_MVP
complexity: high  # normal|high (high = Reviewer runs)
tdd: true
ui: true
review: true
designer_codes: false
external: []
depends_on: [T-045]
completed: 2026-12-12
fix_loops: 1
---

✅ DONE 2026-12-12

# T-046 Friend requests by username

## Goal
M3 (PLAN_OVERVIEW §6 + "M3 spec"). Send, accept, decline, cancel, remove. Badge for new requests.

## Acceptance criteria
- [x] Add by exact username; no user search list
- [x] Both sides must accept; client cannot write friendships directly
- [x] Remove cuts access at once
- [x] Badge on Friends tab, no push
- [x] Request spam limit server-side
- [x] Access tests: friend, pending, removed, stranger, signed-out

## Plan (Planner if high, else CEO)
- sql (new, additive): supabase/migrations/20261214000100_m3_friend_requests.sql
  - private.can_view_profile: replace, drop 'link' branch; revoke update(profile_visibility) from authenticated; no data update
  - private.friend_request_log(user_id FK cascade, created_at), no client grants; private.friend_ready(uid) = age_confirmed_at + username not null
  - rpcs security definer, search_path='', authenticated only, P0001: send_friend_request(target_username)->text 'friend'|'outgoing'; accept_friend_request(requester); remove_friend(other) (decline/cancel/remove, idempotent); list_friends()->(user_id,username,state friend|incoming|outgoing), no blocked pairs
  - send: errors age_not_confirmed, username_required, user_not_found (also not-ready or blocked either way), cannot_add_self, request_limit_daily (20/24h, log survives cancel); advisory locks on caller + pair; reverse pending -> accept; existing -> no log row
  - accept: addressee only, else request_not_found (also blocked)
  - friendships client grants unchanged (select own only)
- dart: lib/social/friends_remote.dart (FriendState{friend,incoming,outgoing}, FriendEntry(userId,username,state), FriendRequestError{notFound,self,limit,ageNotConfirmed,noUsername}, FriendRequestException, FriendsRemote{list, send(username)->FriendState, accept(id), remove(id)}); lib/social/supabase_friends_remote.dart (30s timeout, like SupabaseProfileRemote)
- change: lib/app/friends/friends_tab.dart (list replaces "coming soon" end state); bootstrap.dart (AppServices friendsRemote?, ValueNotifier<int> friendRequests); shell.dart + design/components/bottom_pill.dart (badges map, cap 9+, semantics)
- flow: reload on open, app resume, after each action, retry; no realtime/push; badge 0 on sign-out; check IndexedStack builds Friends tab at startup, else separate list() on sign-in
- ui: add field + inline errors (not found/self/limit/offline), "Request sent"/"You are now friends"; sections Requests(Accept,Decline), Sent(Cancel), Friends(Remove + confirm dialog, Cancel first); empty/loading/failed; one busy row; no profile tap (T-048)
- tests: supabase/tests/friend_requests_access.test.mjs; test/app/friends_requests_test.dart; FakeFriendsRemote in test/app/friends_fakes.dart; profiles_access.test.mjs 'link' cases flip to denied (CEO approved)
- CEO: decline = delete row; badge = all pending incoming
## Design (Designer)
- layout: keep FriendsTab single GlassCard + Column (no ListView/RepaintBoundary): username (drop "coming soon") > Requests(n) > Add a friend > Sent(n) > Friends(n); TextStyles.headline + Semantics header, Gap.x6 above; Requests/Sent hidden if empty
- add: AppTextField "Username" (T-045 formatters + strip "@", visiblePassword, action send) > status slot (ErrorLine; success Ph.checkCircle ink, liveRegion) > AppButton "Send request" fullWidth, disabled if empty, loading; typing clears status; success clears field
- text: "No user has that username." | "That is your own username." | "You reached 20 requests in 24 hours. Try again later." | offline/unknown = AuthErrorText | "Request sent to @x." | "You and @x are friends."; ageNotConfirmed/noUsername -> reload profile
- rows: request = "@name" wraps, below right Wrap (Gap.x2) text "Decline" + secondary "Accept"; sent/friend = Row(name, text "Cancel"/"Remove"); button semantics include name
- dialog: GlassDialog "Remove @x?", "Remove cuts access at once. To be friends again, send a new request." Cancel (secondary, autofocus), Remove (destructive, Ph.trash)
- states: "Loading friend list…" (add form usable) | "Friend list did not load. Check the internet and try again." + "Try again" | "No friends yet. Add one by username."; reload keeps old list
- busy: tapped button loading, other row taps ignored (no dim); fail: ErrorLine under that row; gone request on accept/decline: reload, silent
- badge: BottomPill Map<int,int> badges; Stack clipBehavior none, top -4 right -8, min 16x16 pill, Palette.ink fill, 1dp Palette.bg ring, TextStyles.label onPrimary, "9+", hidden at 0; semantics "Friends, tab 4 of 5, 2 new friend requests" (singular for 1)
## Build notes (Builder)
- new: supabase/migrations/20261214000100_m3_friend_requests.sql (not pushed), lib/social/{friends_remote,supabase_friends_remote}.dart
- changed: lib/app/friends/friends_tab.dart, lib/app/{bootstrap,shell,app_scope}.dart, lib/design/components/{bottom_pill,app_button}.dart, test/app/friends_requests_test.dart (+1)
- decisions: badge reset on account change in AppServices; reload also on tab reopen; send locks pair row; AppButton.semanticsLabel, AppScope.maybeOf, private.is_blocked; log rows >24h deleted on send; failed reload keeps old list + Try again
- results: analyze clean; flutter test 799 pass ~75 skipped; DB 227/227; debug APK ok
## Test report (Tester)
- PASS: analyze; flutter test 799 ~75 skipped; DB 227/227; debug APK; 360dp/1.3x shots OK, badge visible; all 6 criteria
- added: test/social/supabase_friends_remote_test.dart, test/app/t046_shots_test.dart
- note for Reviewer: user_not_found sends not counted -> username probing unlimited
- not tested: device, live Supabase, real parallel sends
## Review verdict (Reviewer)
- loop 1: NEEDS_FIXES: client can set username=null -> drops from friend's list_friends but stays accepted (hidden access). Fix: trigger in 20261214000100 blocking old not null -> new null when current_user='authenticated' + DB test. username probing: ACCEPT.
- after fix: Tester DB 228/228; Reviewer PASS (additive, OK to push)

## Developer sign-off
- [x] Approved on: auto, developer 2026-12-12 (M3 AUTONOMY). Live migration pushed (developer approved).
