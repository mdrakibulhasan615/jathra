---
id: D-006
title: Mountains in the app navigation
type: prototype
afk: false
status: DONE
blocked_by: []
---

## Question
Where Mountains lives: 4th item in the glass pill (Map, Mountains, Stats, Settings) vs a map look/layer vs both. Peaks on the map: which map looks show peak pins, clustering, tap to mountain page. Rough proto in wayfinder/mountains/proto/ (designer).

## Answer
Developer, 2026-12-05. Proto: proto/nav/ (option-a/b/c .html/.png). Proto errors to ignore: "#412 in the world" (use "in Jathra", D-003); "Volcanoes of SE Asia" challenge (not decided, D-007).
- option C, two steps: (1) pill tab Mountains (Map, Mountains, Stats, Settings): Peaks | Challenges segments, search, scope chips, filters, mountain page; (2) later M2 ticket: peak pin layer on map (Simple + Green looks first, clusters at low zoom), pin tap -> preview card -> mountain page.
- pin filter: Mountains button in top-left map bar (next to Been-style toggles). Tap opens floating glass dropdown (CEO pick over tap-to-cycle: 5 states too many to cycle blind): All (default) | Climbed | Not climbed | Wishlist | None. Choice remembered.
- share card (map image): same mountain filter choice, same dropdown in share preview; defaults to current map choice.
- check 4-tab pill at 1.3x text scale on device before build.
