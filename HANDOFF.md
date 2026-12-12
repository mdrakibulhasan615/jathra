# HANDOFF: M3 Friends done -> M4 Premium launch

## Done (M3, 2026-12-13)
- Works (tests only): Friends tab, username + age 13, requests, QR add, block/report/moderation script, friend profile + hide switches, compare, photo sharing, leaderboard.
- T-045..T-052 reviewed; milestone review PASS; 2 review recommendations applied (20261219000100).
- Not checked: phone, camera scan, live service end to end, moderation script on live.

## Next
- M4 (PLAN_OVERVIEW §12, §2, §3): CITY, ENT, manual routes, city comparison, store testing. No tickets -> `ceo-intake`. Paid steps (Play account, RevenueCat setup): flag first, budget zero.
- Before M4: ES19 push, phone check of M3 + T-043.
- Open tickets: T-043 (phone check), T-042 (BACKLOG), T-044 (future), T-016 (old M0 spike).
- Open decisions: D14 (lifetime purchase, trip limits, logo), D15 legal check, D17/D18 Mapbox limit (ES13).
- External: ES11 keystore, ES12 policy/terms + APK, ES13, ES14 support email, ES15 test account, ES18 moderation key, ES19 push.

## Read first
- PROJECT_CONTEXT.md, LESSONS.md, PLAN_OVERVIEW.md §2, §3, §12.

## Watch out
- ES19: live DB lacks 20261216..19000100. No app build with M3 code before the push.
- After the push, no pre-T-050 build may stay in use (shows friends' shared photos as own).
- Phone holds developer data: never uninstall or clear data on R5CW22W65RF; versionCode 2001.
- PRIVACY/TERMS promise monthly `mod.mjs purge`; support email is a placeholder.
