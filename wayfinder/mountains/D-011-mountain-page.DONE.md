---
id: D-011
title: Mountain page layout
type: prototype
afk: false
status: DONE
blocked_by: [D-006]
---

## Question
Mountain profile page opened by tapping a peak (list or map). Ref proto/ref-mountain-page.png: hero (3D model or image), name, region, big thin height numerals, rank tiles (country rank + Jathra rank, scope per D-003), climb card (Climbed, date, route, partners, Self-reported chip), photos row (private by default), Wishlist + Log another climb buttons. Designer proto in proto/ in D20 glass style.

## Answer
Developer, 2026-12-05. Proto: proto/page/ (index.html, page.png). Proto = CSS approximation; build uses real glass shader/components (SPEC D20). Proto ranks are sample data. Proto hero relief is a fake procedural shape, NOT the 3D model: developer rejects that look -> D-012.
- order: hero, name + region/range, height numerals, rank tiles (country rank per country; Jathra rank + info), challenge chips, your climbs (newest first, card menu edit/delete, Self-reported), photos (all climbs, private lock, + add / sign-in prompt), "Report an error".
- after first climb: hide Wishlist; one full-width "Log another climb".
- after save: same sheet offers "Mark <country> as Been?" only if country not Been/Lived.
- action buttons fixed at bottom over fade.
- hero fallback: newest climb photo, else glass "3D view needs internet once" (D-010).
