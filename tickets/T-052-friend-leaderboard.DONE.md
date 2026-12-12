---
id: T-052
title: Friends leaderboard
status: DONE   # BACKLOG|PLANNING|DESIGNING|BUILDING|TESTING|REVIEWING|DEV_CHECKIN|DONE|BLOCKED
milestone: POST_MVP  # MVP|POST_MVP
complexity: normal  # normal|high (high = Reviewer runs)
tdd: true
ui: true
review: true
designer_codes: false
external: []
depends_on: [T-048]
completed: 2026-12-13
fix_loops: 2
---
✅ DONE 2026-12-13

# T-052 Friends leaderboard

## Goal
M3 (PLAN_OVERVIEW §6 + "M3 spec"). SOC-06: rank self and friends by countries and by summits.

## Acceptance criteria
- [x] Friends and self only
- [x] Hidden map or summits left out of that ranking
- [x] Blocked and suspended users never listed

## Plan (Planner if high, else CEO)
- db: new `supabase/migrations/20261218000100_m3_leaderboard.sql` (additive). rpc `public.leaderboard()` returns table(user_id uuid, username text, countries int, summits int); security definer, search_path '', authenticated only.
- rows: self + accepted friends with `private.can_view_profile(auth.uid(), id)`, username not null, `not private.is_suspended(id)` (suspended self -> no rows).
- countries = place_statuses been|lived, deleted_at null, id not in (ATA,CYN,SOL,IOA,ATC) (197 default; viewer's territory setting ignored). summits = count distinct climbs.peak_id, not deleted.
- hidden: other user's hide_map -> countries null; hide_summits -> summits null. Own row always has numbers.
- dart: `LeaderEntry {userId, username, countries?, summits?}` + `FriendsRemote.leaderboard()` (social/friends_remote.dart, supabase_friends_remote.dart, test/app/friends_fakes.dart).
- ui: button on Friends tab (friends section) -> `lib/app/friends/friend_leaderboard_view.dart`; switch Countries|Summits; null value -> row left out of that ranking; ties share rank; own row marked; loading/error/retry/no-friends states; account switch drops screen (pattern: friend_profile_view.dart). Online only, State only.
- acceptance: the three boxes above.
## Design (Designer)
- entry (friends_tab.dart, list loaded): under `_Title('Friends (n)')` `AppButton('Leaderboard', icon: Ph.trophy, secondary, fullWidth)` + Gap.x4; also with 0 friends.
- screen: `AppScaffold(title 'Leaderboard', backLabel 'Back to friends')`; centred Wrap of `PillChip` 'Countries'(default)|'Summits' (as compare `_modes()`), x3, one GlassCard, header 'Countries visited'|'Summits climbed' (headline, header semantics).
- row: not tappable, minHeight x14, hPad x2: rank (numeralMd capped, minWidth 40 scaled max 1.3) | Expanded '@name' | count (numeralMd capped). No glass per row.
- own row: '@name (You)', fill Palette.fillActive + 1px rimStrong, Corners.sm.
- order: value desc, then username; competition ties (1,2,2,4); 0 is a value; null = left out before ranking.
- omitted note (card bottom, x4 above, HiddenNote): '1 friend hides their map.' / 'N friends hide their map.'; Summits '... their summits.'
- only self: own row + 'No friends to compare yet. Add a friend by username.' Zero rows (suspended): 'Your account is suspended. Contact $supportEmail.', no chips.
- loading: card, liveRegion 'Loading leaderboard…'. error: friend_profile_view `_message` pattern, Ph.cloudSlash, 'Leaderboard did not load', 'Check the internet and try again.', 'Try again'. No chips in either.
- a11y: row Semantics(container, excludeSemantics) 'Rank 2, tied, @bob, 14 countries' / 'Rank 1, you, @me, 20 countries'; '1 country', '1 summit'.
- text scale >1.3: name line 1, '14 countries' (bodySm) below in same Expanded; rank left; no ellipsis. No new motion. Account switch removes route (friend_profile_view `_onAccount`).
## Build notes (Builder)
- tests first (Tester): supabase/tests/leaderboard_access.test.mjs (14), test/app/friend_leaderboard_test.dart, fake in test/app/friends_fakes.dart. Assumed `FriendLeaderboardView({required SyncController account, required FriendsRemote remote})`, `const LeaderEntry(userId, username, {int? countries, int? summits})`, own row = userId == account.userId.
- built: migration 20261218000100_m3_leaderboard.sql (not pushed, queues behind ES19); friend_leaderboard_view.dart (new); friends_tab.dart button; social/friends_remote.dart + supabase_friends_remote.dart. analyze clean; 14/14 flutter, 329/329 db. No screenshots yet.
## Test report (Tester)
- run 1: analyze, flutter 879 pass/125 skip, db 329/329, apk debug: PASS. t052_shots 10/10. FAIL visual: scale 2.0 button breaks "Leaderboar/d" (friends_tab.dart:844).
- loop 1: Builder drops button icon at large text. Fixed (t52_button_20.png whole); analyze clean, 14/14, shots 10/10.
## Review verdict (Reviewer)
- run 1: NEEDS_FIXES: migration excludes 5 codes, asset has 45 counts_by_default=false (countries.v1.json). Rest OK. CEO plan list was wrong.
- loop 2 (cap; CEO picks under M3 autonomy): Builder excludes all 45 + asset-derived db test.
- run 2: PASS (45 = 45). Final gate: analyze clean, flutter 879 pass/135 skip, db 330/330.
- note: countries = 197 default (all 45 non-counting codes excluded); supersedes 5-code list in Plan.
- not done: live push (ES19 queue), device check.

## Developer sign-off
- [x] Approved on: auto, developer 2026-12-12
