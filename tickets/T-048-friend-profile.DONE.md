---
id: T-048
title: Friend profile and hide switches
status: DONE   # BACKLOG|PLANNING|DESIGNING|BUILDING|TESTING|REVIEWING|DEV_CHECKIN|DONE|BLOCKED
milestone: POST_MVP  # MVP|POST_MVP
complexity: high  # normal|high (high = Reviewer runs)
tdd: true
ui: true
review: true
designer_codes: false
external: []
depends_on: [T-047]
completed: 2026-12-12
fix_loops: 1
---
✅ DONE 2026-12-12

# T-048 Friend profile and hide switches

## Goal
M3 (PLAN_OVERVIEW §6 + "M3 spec"). View a friend's map, summits, wishlist. Switches: hide map, hide summits.

## Acceptance criteria
- [x] Server returns country status only: no year, visits, notes, partners, route
- [x] Hide switches enforced server-side (wishlist follows summits)
- [x] Online only; no friend data in drift
- [x] Access tests for every viewer type

## Plan (Planner if high, else CEO)
- ceo_decision: no second map view here. Friend "map" = country list grouped Been/Lived/Wishlist + counts. T-049 "Them" mode draws the map (reuses rpc).
- sql: supabase/migrations/20261216000100_m3_friend_profile.sql: profiles.hide_map, hide_summits (bool not null default false; grant update to authenticated, own row by RLS). rpc friend_profile(owner uuid) jsonb, security definer, search_path='': not private.can_view_profile -> 'profile_not_found' (same for all denials). {username, countries:[{country_id,status}]|null if hide_map, summits:[peak_id] distinct|null, wishlist|null (both if hide_summits)}. Skip deleted_at. No year/visits/notes/date/route/partners. Revoke public+anon. Owner RLS on place_statuses/climbs/peak_wishlist unchanged.
- dart: lib/social/friends_remote.dart + supabase_friends_remote.dart: FriendProfile{username, countries Map<String,PlaceStatus>?, summits, wishlist List<String>?} (null=hidden, []=none; skip unknown status), profile(id), profile_not_found->notFound. profile_remote.dart + supabase impl: SocialProfile hideMap/hideSummits, setHides({hideMap, hideSummits}). New lib/app/friends/friend_profile_view.dart (userId, username, remote, peaks; State only, refetch each open; names via peaksByIds; count=summits.length; highest=max height). friends_tab.dart: row tap opens it; 2 switches in _Profile (optimistic, revert on error). No drift.
- states: loading, notFound (back), network error (retry), hidden vs empty text differ, username null fallback, unknown peak id counted not named, account switch drops screen.
- tests: supabase/tests/friend_profile_access.test.mjs (viewers: friend both directions, self; same error for pending out/in, stranger, blocked both ways, suspended either side, unknown, removed; anon no execute; exact key set; soft-deleted out; hide_map/summits/both; write only own flags; friend still 0 direct rows). test/app/friend_profile_test.dart, test/app/friends_fakes.dart, test/social/supabase_friends_remote_test.dart.
- flag_for_reviewer: pre-existing profiles_select gives friends the whole row (age_confirmed_at, home_country, visibility, hide flags). export_social lacks hide flags.
## Design (Designer)
`<who>` = `@name` | `This friend` (null). Spec only; Builder writes.
1. friend_profile_view: MaterialPageRoute -> AppScaffold(title '@name'|'Friend', backLabel 'Back to friends', opaque bg). GlassCards Gap.x3: Countries, Summits, Peak wishlist; titles headline + Semantics(header). No map/row taps.
2. Countries: Been/Lived/Wishlist rows: StatusStyle icon(excluded) + word + count (numeralMd); semantics 'Been, 12 countries' ('1 country'); names A-Z joined ', ' (body ink2, countryNames[id]??id); empty group 'None yet.'; Gap.x4. All empty: '<who> has not marked any countries yet.' Hidden: Ph.eyeSlash '<who> hides their map.'
3. Summits: NumeralBlock 'Summits' count + 'Highest' (m, caption peak name, numeralLg) Row, Column if textScale>1.3; rows height desc: name + '4,095 m', semantics 'Kinabalu, 4,095 metres'. Unknown: '1 peak is not in this version of Jathra.'/'N peaks are not…' (counted; none known = no Highest). Empty '<who> has not logged any summits yet.'
4. 'Peak wishlist (N)', same rows; empty 'No peaks on the wishlist yet.' Hidden summits: one 'Summits' card, eyeSlash '<who> hides their summits and peak wishlist.', no wishlist card.
5. States (one GlassCard, as friends_tab): 'Loading profile…' (liveRegion). notFound: Ph.users 'Profile not available' 'You cannot see this profile.' secondary 'Back to friends'. error (incl peak lookup): Ph.cloudSlash 'Profile did not load' 'Check the internet and try again.' 'Try again'.
6. account.userId changes: removeRoute own route, drop late results. After pop, Friends tab _reload().
7. Friend row (friend state only): name area Press(radius Corners.sm, label 'View profile of @name', key 'friend-open-<id>', min Gap.tap) Flexible(name)+Gap.x1+Ph.caretRight ink3; Remove/More siblings; same stacked; ignore tap while _busy.
8. _Profile end: Gap.x6 'What friends see'; 'Hide my map'/'Friends do not see your countries.'; 'Hide my summits'/'Friends do not see your summits or peak wishlist.'
9. Move _SwitchRow (settings_tab_view.dart:313) to lib/design/components/ as SwitchRow, use in both.
10. Switch: optimistic; enabled while saving but taps ignored; error revert + ErrorLine('Not saved. ' + _failText(e)). Username-save SocialProfile(...) (friends_tab.dart:185) keeps hideMap/hideSummits.
## Build notes (Builder)
- new: supabase/migrations/20261216000100_m3_friend_profile.sql (NOT pushed), lib/app/friends/friend_profile_view.dart, lib/design/components/switch_row.dart (moved from settings_tab_view.dart; design.dart export).
- edited: lib/app/friends/friends_tab.dart, lib/social/{friends,profile}_remote.dart + supabase impls, test/app/friends_requests_test.dart (old "no profile tap" test now taps pending row).
- analyze clean; flutter test -j 2: 834 pass, 99 skip, 0 fail; supabase 272 pass.
## Test report (Tester)
PASS: analyze clean; flutter test -j 2 834 pass/99 skip/0 fail; supabase 272/272; debug apk builds. Criteria + Design spot-check pass. Not tested: device, live Supabase (migration not pushed), peak-lookup failure path.
## Review verdict (Reviewer)
loop 1 NEEDS_FIXES: (Tester) no T-048 screenshot test; (Builder) PRIVACY.md says friends see username only. Recommendations, CEO: apply both now (profiles select own-row-only; export_social adds hide flags). RLS/rpc/migration/client: no blocker.
loop 1 fixed + tester PASS: PRIVACY.md updated; profiles select own-row; export_social has hide flags; test/app/t048_shots_test.dart (look OK; minor: long title ellipsizes). analyze clean, flutter 834/0 fail, supabase 274/274.

## Developer sign-off
- [x] Approved on: auto, developer 2026-12-12 (Reviewer PASS after loop 1). Migration not live: push denied by permission check (ES19).
