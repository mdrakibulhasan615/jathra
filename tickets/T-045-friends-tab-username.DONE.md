---
id: T-045
title: Friends tab, username, age check
status: DONE   # BACKLOG|PLANNING|DESIGNING|BUILDING|TESTING|REVIEWING|DEV_CHECKIN|DONE|BLOCKED
milestone: POST_MVP  # MVP|POST_MVP
complexity: normal  # normal|high (high = Reviewer runs)
tdd: true
ui: true
review: true
designer_codes: false
external: []
depends_on: []
completed: 2026-12-12
fix_loops: 1
---
✅ DONE 2026-12-12

# T-045 Friends tab, username, age check

## Goal
M3 (PLAN_OVERVIEW §6 + "M3 spec"). Friends tab with sign-in gate, age 13 check box, username set-up.

## Acceptance criteria
- [x] 5th tab 'Friends' in the glass pill
- [x] Guest sees sign-in prompt; offline shows a clear state
- [x] Age 13 check box stored on server before any friend feature
- [x] Username unique, ^[a-z0-9_]{3,30}$, blocked words refused server-side
- [x] Access tests: owner, stranger, signed-out

## Plan (Planner if high, else CEO)
- db: new migration `supabase/migrations/20261213000100_m3_username_age.sql` (additive only): profiles.age_confirmed_at; rpc `confirm_age()` (definer, now(), no client column grant); table private.blocked_words(word, exact bool), small seed (slurs/profanity substring, ignoring _ ; reserved admin/support/jathra/moderator exact; T-047 reuses for captions); before insert/update trigger on profiles.username raises P0001 `age_not_confirmed` / `username_blocked`. Unique + regex CHECK exist. SQL test `supabase/tests/username_age_access.test.mjs` (owner, stranger, signed-out).
- client: `lib/social/profile_remote.dart`: `SocialProfile{String? username; bool ageConfirmed}`, `abstract ProfileRemote{Future<SocialProfile> load(); Future<void> confirmAge(); Future<void> setUsername(String)}`, `UsernameException(UsernameError.taken|blocked|invalid)`; `supabase_profile_remote.dart`. AppServices.profileRemote (null without config).
- ui: `lib/app/friends/friends_tab.dart`; Shell 5th tab, order Map, Mountains, Stats, Friends, Settings. States: guest/no config -> sign-in prompt; load fails -> offline state + Try again; no age -> 13+ check box + Continue; no username -> set username; else own @username (friend list = T-046). No friend data in drift. Reload on auth change (no data of previous user).
- tests: fake ProfileRemote in a helper file without main; widget tests per state + pill fits 360 dp at large text.
## Design (Designer)
- icon: `Ph.users = IconData(0xe4d6)` in lib/design/tokens/glass_tokens.dart. Pill (bottom_pill.dart): add (Ph.users,'Friends') between Stats and Settings; no layout change. Shell: `friendsTab` default `SizedBox.shrink()`; main.dart passes FriendsTab. Update tests: "of 4"->"of 5"; Settings index 3->4 (tab 5); Stats stays tab 3.
- layout (all states): `AppScaffold(title:'Friends', background: transparent)` > one GlassCard > stretch Column; headline / body ink2; gaps Gap.x4/x6; AppButton fullWidth; card title Semantics(header). Key state by userId. No Opacity/AnimatedSwitcher above Glass.
- guest: Ph.users; "Add your friends"; "Sign in to choose a username and add friends."; "Sign in" -> `openSignIn(context, account)` (lib/app/account/sign_in_flow.dart). No config: "Friends is not available in this version." no button.
- loading: "Loading friends…" (liveRegion). load fail: Ph.cloudSlash; "Friends did not load"; "Check the internet and try again."; secondary "Try again".
- age: "Before you add friends"; "You must be 13 or older to use friends."; CheckboxListTile "I am 13 or older" (in transparent Material, leading); "Continue" disabled until checked, loading; fail "Not saved. Try again."
- username: "Choose a username"; "Friends use this name to find you."; AppTextField "Username", helper "3 to 30 characters: a-z, 0-9 and _", visiblePassword keyboard, lowercase formatter, max 30, done=save; "Save username" disabled if empty, loading.
- errors (icon+danger live region as SignInView, cleared on edit): "Use 3 to 30 characters: a-z, 0-9 or _." / "That username is taken. Try another one." / "You cannot use that username. Choose another one." / AuthErrorText.offline|unknown; age_not_confirmed -> reload.
- ready: "Your username"; "@name" TextStyles.pageTitle (semantics "Your username: name"); "Your friend list comes soon."
## Build notes (Builder)
- files: supabase/migrations/20261213000100_m3_username_age.sql (not pushed); lib/social/{profile_remote,supabase_profile_remote}.dart; lib/app/friends/friends_tab.dart; lib/app/{bootstrap,shell}.dart; lib/main.dart; lib/design/{components/bottom_pill,tokens/glass_tokens}.dart; lib/app/account/account_views.dart (public `ErrorLine`).
- contract: `const FriendsTab()` reads AppScope account + AppServices(profileRemote:); `UsernameError.ageNotConfirmed` reloads tab. confirm_age() keeps first timestamp.
- tests: supabase/tests/username_age_access.test.mjs, test/app/friends_fakes.dart, friends_tab_test.dart; 4->5 updates.
## Test report (Tester)
- PASS: analyze 0; flutter test 766 pass/65 skip; db 196/196; apk debug ok. All 5 criteria pass.
- gaps: no live server/device; migration not pushed; SupabaseProfileRemote no unit test.
- for review: substring filter refuses e.g. "harshit", "therapist"; profile viewers can read age_confirmed_at.
## Review verdict (Reviewer)
- loop 1 NEEDS_FIXES: no T-045 screenshots (.shots/t45_*.png via widget test). Fix before push too: 'rapist'/'shit' seed refuses real names -> exact; `_confirmAge` drops existing username -> reload after confirm. Code/SQL/migration otherwise clean.
- loop 1 fixed: test/app/t045_shots_test.dart -> .shots/t45_*.png (+_200); shit/rapist exact; reload after confirm; pill highlight squarer at large text (shared bottom_pill.dart). analyze 0, test 767/75 skip, db 197/197.
- loop 1 re-review: PASS. Migration pushed to live 2026-12-12 (dry-run then: up to date).
- later (T-046/T-048): server must check age_confirmed_at; client can still set profile_visibility='link'.

## Developer sign-off
- [x] Approved on: auto, developer 2026-12-12
