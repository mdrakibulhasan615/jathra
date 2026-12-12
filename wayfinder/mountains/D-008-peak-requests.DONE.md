---
id: D-008
title: Missing peak requests and error reports
type: grilling
afk: false
status: DONE
blocked_by: [D-004]
---

## Question
MTN-05: how users request a missing peak or report an error: Supabase table + manual review, email link, or defer to post-M2. Who reviews, how fixes reach the list.

## Answer
Developer, 2026-12-05.
- entry points: mountain page "Report an error"; empty search "Request this peak". Guests see "Sign in to send".
- storage: Supabase table (insert own rows only, no reads by users). Signed-in only. Migration + RLS -> review: true.
- fields: type (missing | error), peak id (error), name, country, height, note (max 500). No user location.
- limit: 10 reports per user per day, enforced on server.
- review: developer in Supabase dashboard; fixes into the peak fixes file; ship with next app update. No result message to user in M2.
- milestone: M2 (MTN-05).
