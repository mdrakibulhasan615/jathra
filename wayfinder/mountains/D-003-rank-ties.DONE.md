---
id: D-003
title: Rank rule for equal heights
type: grilling
afk: false
status: DONE
blocked_by: [D-002]
---

## Question
World and country rank when heights are equal (shared rank 1224 vs ordinal, tie-break by prominence?). Wording of the 'rank within the app list' notice (MTN-03).

## Answer
Developer, 2026-12-05.
- ties: shared rank (1224: two at 2000 m both #5, next #7). List order within tie: prominence desc, then name.
- compare whole-metre heights (same displayed height = same rank).
- wording: never "world rank"; "#12 of 3,300 peaks in Jathra" + info button (checked notable peaks only).
- rank scopes: World (default), Continent, Country. Ranked list has a scope filter: default World, pick a continent or a country to see ranks within it.
- border peaks: a rank in each of their countries (Everest #1 NP, #1 CN). Same for continents if a peak spans two.
- ranks computed in the data build script per data version (world, per continent, per country). App does not compute ranks.
