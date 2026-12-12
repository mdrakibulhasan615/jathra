---
id: T-057
title: RevenueCat and server entitlement
status: BACKLOG
milestone: MVP
complexity: high
tdd: true
ui: false
review: true
designer_codes: false
external: [ES21, ES22]
depends_on: [T-054]
completed:
fix_loops: 0
---

# T-057 RevenueCat + server entitlement

## Goal
A purchase sets the plan on the server; restore, renewal, cancel, expiry work (ENT-01, ENT-02).

## Acceptance criteria
- [ ] purchases_flutter >= 9.8.0; app user id = Supabase uid; purchase needs sign-in; sign-out resets.
- [ ] Webhook Edge Function (secret checked, idempotent, out-of-order safe) writes public.entitlements (source check allows 'revenuecat'). Client cannot write it.
- [ ] Every server limit (areas, photos) treats expired as free.
- [ ] Restore works; app shows current plan, also offline (last known).
- [ ] Release build with no store key: no SDK configure, no crash, "purchases not available". Test Store key never in a release build (SDK crashes on purpose).
- [ ] Manual SQL plan switch still works (D10).

## Plan (Planner if high, else CEO)
Existing: supabase/migrations/20261204000300_m1_plans.sql (plan_limits, entitlements).
## Design (Designer)
## Build notes (Builder)
## Test report (Tester)
## Review verdict (Reviewer)

## Developer sign-off
- [ ] Approved on:
