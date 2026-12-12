---
id: T-049
title: Compare with a friend
status: DONE   # BACKLOG|PLANNING|DESIGNING|BUILDING|TESTING|REVIEWING|DEV_CHECKIN|DONE|BLOCKED
milestone: POST_MVP  # MVP|POST_MVP
complexity: normal  # normal|high (high = Reviewer runs)
tdd: true
ui: true
review: true
designer_codes: true
external: []
depends_on: [T-048]
completed: 2026-12-12
fix_loops: 0
---
✅ DONE 2026-12-12

# T-049 Compare with a friend

## Goal
M3 (PLAN_OVERVIEW §6 + "M3 spec"). SOC-04 comparison.

## Acceptance criteria
- [x] Shared countries, only-you, only-them counts and lists
- [x] Summit count, highest summit, shared wishlist
- [x] Flat map You / Them / Both; status readable without colour alone
- [x] Hidden map or summits shows a clear state

## Plan (Planner if high, else CEO)
- entry: "Compare" button on FriendProfileView (loaded profile) -> push compare screen (new lib/app/friends/friend_compare_view.dart). No new SQL/rpc.
- them: the FriendProfile already loaded (rpc friend_profile). me: DriftPlacesRepository watchStatuses/list, PeaksRepository climbedPeakIds() + wishlist() + peaksByIds. Nothing stored.
- map: one MapLibreProbe instance (factory injected for tests; test/app/fakes.dart FakeProbe), segmented You/Them/Both, setStatuses only, no map code change. Both mode reuses statuses as categories: shared=Status.been (solid), only you=lived (hatch), only them=wishlist (dots) + own legend words with StatusSwatch.
- visited = been|lived (wishlist not counted). Lists shared / only you / only them with counts.
- summits: count + highest for you and them; shared wishlist = my wishlist ∩ theirs.
- hidden: countries==null -> no Them/Both, clear text; summits==null -> summit + wishlist cards say hidden.
- account switch -> screen removes its own route (as friend_profile_view).
## Design (Designer)
- files: lib/app/friends/friend_compare_view.dart (new; FriendCompareView, CompareMine, CompareMode); friend_profile_view.dart (Compare button; public HiddenNote, knownPeaks, peakRows); test/app/t049_shots_test.dart. analyze clean.
- call: FriendCompareView(name: '@x', them: FriendProfile, mine: CompareMine?(countries: Map<String,PlaceStatus>, summits: Iterable<String>, wishlist: Iterable<String>), peaks: Map<String,Peak> (ids of BOTH users), countryNames:, mapFactory: MapLibreProbe.new, failed: bool, onRetry:)
- Builder: pass FriendProfileView(onCompare: (FriendProfile p, String who)) (null = no button; FriendsTab builds it or wire inside profile view); wrapper loads mine (mine null = loading, failed = error) and removes its route on account switch (view has no account logic).
- layout: chips You/Them/Both (PillChip), map fixed outside scroll (38% h, 160-360), legend, scroll cards: countries shared/only you/only them, summits You|Them, shared wishlist. Landscape: map left, cards right.
- states: loading, failed+retry, their map hidden (You only; Them/Both disabled + note), summits hidden (your count + note, no wishlist card), empty lists/map text, map error text (lists stay).
- a11y: map legend words + swatch; lists carry status by word (world zoom map = colour only, as app-wide T-023; patterns + zoom buttons when zoomed). Motion: PillChip fill only (Motion.of).
## Build notes (Builder)
- new lib/app/friends/friend_compare_screen.dart: loads repo.list(), climbedPeakIds, wishlist, peaksByIds (both users); failed+retry; removes route on account switch; mapFactory MapLibreProbe.new.
- friends_tab.dart: passes s.repo to friend list; FriendProfileView(onCompare:) pushes FriendCompareScreen.
- analyze clean; flutter test -j 2: all pass (110 skipped), friend_compare_test 10/10.
## Test report (Tester)
- PASS 2026-12-12. flutter analyze clean; flutter test -j 2 all pass (~110 skipped), incl friend_compare_test 10/10; DB 274/274; build apk --debug ok. check.mjs not run (exits 2 here).
- criteria: countries lists pass; summits/highest/shared wishlist pass; You/Them/Both + legend swatch+word pass (FakeProbe); hidden map/summits pass.
- shots: t049_shots_test.dart (added peaks + tall shot); .shots/t49_tall.png, t49_hidden.png ok, no layout breaks.
- not tested: real MapLibre render/patterns, TalkBack, device (none; T-048 migration not live, ES19); landscape image not viewed (no overflow).

## Review verdict (Reviewer)
PASS, no blocking. Not checked: real MapLibre render/patterns, TalkBack, landscape image, large text at phone height, device.

## Developer sign-off
- [x] Approved on: auto, developer 2026-12-12 (Tester + Reviewer PASS).
