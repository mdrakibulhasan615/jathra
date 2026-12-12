---
id: D-002
title: Summit inclusion rule and list size
type: grilling
afk: false
status: DONE
blocked_by: [D-001]
---

## Question
Which peaks are in the launch list? Min prominence cut-off, listed exceptions (popular peaks, local list peaks, country high points always in), target row count. Settles PLAN §4 OPEN 'rule for a separate summit'.

## Answer
Developer, 2026-12-05.
- source: Wikidata (CC0) bulk + hand QID list. No OSM data.
- cut-off: prominence >= 600 m (~3.3k rows). Lower later (e.g. 300 m) if testers request many missing peaks; never remove peaks once users log on them.
- always in, any prominence: all country high points; all challenge peaks (Seven Summits both versions, 14 eight-thousanders); local list peaks.
- Malaysia local list: all MY peaks >= 1000 m from Wikidata, each hand-checked (= "local peaks are checked" exit check).
- doubtful sub-peaks: drop unless >= cut-off and lower than main peak. Missing ones via peak requests (D-008).
- conflicting heights: Wikidata BestRank value, else hand choice. Record source per peak. Display whole metres (Everest 8849).
- Antarctica: included; world rank + continent filter; no country rank.
