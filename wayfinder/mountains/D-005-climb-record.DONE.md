---
id: D-005
title: Climb record shape
type: grilling
afk: false
status: DONE
blocked_by: []
---

## Question
Climb fields (MTN-02): date (exact or month/year?), route (free text?), notes, partners (free text now, friend links M3?), photos on a climb (PHO-01, reuse T-012 photo limits), repeat climbs, Climbed vs Wishlist states, self-reported label (MTN-06). Does a climb mark the country Been (offer, CITY-05 style)?

## Answer
Developer, 2026-12-05.
- states per peak: Wishlist flag + 0..n climbs. >=1 climb = Climbed. First climb clears Wishlist.
- climb = summit reached. No attempts in M2.
- date: year required; month, day optional; display only given parts ("March 2019").
- route: optional free text. partners: optional free text (friend links M3). notes: optional, max 2000 chars.
- photos: sign-in required (as T-012). Mountain page shows photos of all its climbs. Per-place limit shared by all climbs on one peak. Build note: photos.place_id check is '^place:[A-Z]{3}$' today; needs a peak id form.
- every climb shows "Self-reported" chip (MTN-06). No other check.
- after logging: offer to mark country Been, never auto; border peak -> user picks country.
- edit/delete climb; delete with photos warns, then deletes photos too.
