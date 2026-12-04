---
id: T-025
title: m1-screens-restyle
status: BACKLOG
milestone: MVP
complexity: normal
tdd: false
ui: true
designer_codes: true
external: []
depends_on: [T-023]
completed:
fix_loops: 0
---

# T-025 m1-screens-restyle

## Goal
Restyle every other screen to the glass system (SPEC.md, D-006). No new features.
- Country sheet (glass sheet, status chips with icons).
- Search page.
- Stats tab: large thin numerals with dimmed tail ("12 of 197", "6.1%", "3 of 6"), small labels, glass cards with staggered entry; "Share my map" button.
- Settings tab: remove the theme row; territory toggle, credits, licences, delete all (dialog with Cancel first).
- Quick pick, back-up banner, credits sheet, all dialogs and snack messages.
- Update the shot tests (`.shots/t25_*.png`) and replace the old T-020/T-021 shots that show the light style.
- Does not touch the map files of T-024 (runs in parallel).
- Deferred from T-023 (2026-12-04):
  - Each small-country dot fades at its own `readableZoom(w)`, not the fixed class end (`MapFill.dotFadeEnd`, `dotOpacityExpression`), so Monaco/Vatican/San Marino keep a dot to about z9.
  - A tap target on the small-country dot (globe tap on the dot opens nothing today).
  - MapLibre flat map attribution (none shown today).
  - Hatch: small bright joins at tile edges.
  - Stats text readability over map labels.
  - Restyle BackupBanner (still old padding and look).

## Acceptance criteria
- [ ] Every screen uses the glass components and Outfit; no old light-style widgets remain.
- [ ] Targets 48 dp; status never colour only; no overflow at 200% text (large numerals capped).
- [ ] Staggered entry on Stats; reduce-motion respected.
- [ ] Shots for every screen reviewed.

## Plan (Planner)
## Design (Designer)
## Build notes (Builder)
## Test report (Tester)
## Review verdict (Reviewer)

## Developer sign-off
- [ ] Approved on:
