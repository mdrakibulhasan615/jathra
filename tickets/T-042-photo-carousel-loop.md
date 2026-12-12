---
id: T-042
title: Photo fan carousel - clipped peek and circular loop
status: BACKLOG
milestone: POST_MVP
complexity: normal
tdd: false
ui: true
review: false
designer_codes: true
external: []
depends_on: []
completed:
fix_loops: 0
---

# T-042 Photo fan carousel - clipped peek and circular loop

## Goal
Polish the T-031 fanned card carousel (lib/photos/photo_gallery.dart). Collapsed box: all cards show, edges clip them. Open: up to 5 cards fanned, scroll moves them as a circular loop with natural motion.

## Acceptance criteria
- [ ] Collapsed (box half visible): every photo card shows in the fan; cards that pass the box edge are clipped by the edge (look hidden behind it), not removed or faded out.
- [ ] Tap opens the fan: shows up to 5 cards at once (fewer if fewer photos).
- [ ] More than 5 photos: horizontal scroll moves the deck as a circular loop.
- [ ] Scroll right: the left-most visible card slides behind the fanned deck and disappears; a new card comes out from behind the deck on the right-most side. Scroll left: mirror.
- [ ] Motion: spring-based, speed follows finger velocity, snaps to a card; small settle jiggle (overshoot/rotation wobble) on snap and on card reveal. Tokens in glass_tokens.dart.
- [ ] Reduced motion setting: no jiggle, short fades.
- [ ] Glass gotchas kept (no Opacity/ImageFiltered above Glass, no per-item RepaintBoundary behind Glass, no overscroll stretch).
- [ ] 1, 2, 5, 6, 20 photos all work; no jank on S23 Ultra (device screenshot/video check).
- [ ] `flutter analyze` and `flutter test` pass; widget test for loop order (index wraps both ways, max 5 visible).

## Plan (Planner if high, else CEO)
## Design (Designer)
## Build notes (Builder)
## Test report (Tester)
## Review verdict (Reviewer)
<!-- VERDICT: PASS | NEEDS_FIXES -->
<!-- BLOCKING: ... -->
<!-- CEO_RECOMMENDATION (optional): ... -->

## Developer sign-off
- [ ] Approved on:
