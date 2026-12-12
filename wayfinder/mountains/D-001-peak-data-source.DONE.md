---
id: D-001
title: Peak data source and licence
type: research
afk: true
status: DONE
blocked_by: []
---

## Question
Which source(s) give a checked list of a few thousand notable peaks (name, height m, prominence, coords, countries, range) with a licence that fits a closed commercial app? Compare Wikidata (CC0), GeoNames (CC BY), OSM (ODbL share-alike: does a derived bundled list trigger share-alike?), Peakbagger/other lists. Coverage check: Malaysia + nearby (Kinabalu, Tahan, Korbu), all country high points, Seven Summits, 14 eight-thousanders. Output: recommended source, licence duties (credit text), how to pull (SPARQL/dump), est. row count at prominence cut-offs 300/600/1000 m, known data errors.

## Answer
Research 2026-12-05 (live Wikidata SPARQL). Not legal advice.
- recommended: Wikidata (CC0) only bulk source + hand list of challenge peaks by QID (checked vs Wikipedia/national survey). No OSM (ODbL: bundled peak table = derivative db, must publish under ODbL). GeoNames optional gap fill (CC BY 4.0, credit "Contains data from GeoNames (geonames.org), licensed under CC BY 4.0"). Peakbagger: no reuse. Wikipedia lists: fact check only.
- credit (courtesy): "Mountain data: Wikidata (wikidata.org), CC0". Descriptive User-Agent on query service.
- pull: query.wikidata.org/sparql?format=json. Use psn: (normalised m) + BestRank for P2044 elevation, P2660 prominence; P625 coords; P17 countries (all); P4552 range; P30 continent. Do NOT filter P31=Q8502 (Kilimanjaro, Vinson, Vaalserberg not Q8502). Exclude classes range/region/island. UNION VALUES list of challenge QIDs.
- rows (prom, coords, any class): >=1000 m 1719 | >=600 m 3288 | >=300 m 5891 | all 17904. Q8502 with ele but no prom: 77146. >=1000 count above ~1524 known ultras (bad prom values likely).
- at >=600: 66 no country, 91 no ele, 684 no range, 82 multi prom, 197 multi country (border peaks).
- country high points: Q3624078 + P610, minus P576. 197 states -> 193 points. Gambia none. Hand-curate: Australia (Mawson vs Kosciuszko), Netherlands (Scenery vs Vaalserberg).
- coverage: Kinabalu 4095 OK; Tahan 2187 OK; Korbu 2183 no prom (add by QID); Everest 8848.86 (6 statements, BestRank); Kosciuszko 2228; Puncak Jaya 4884; Bukit Timah 163.63 (round); Vaalserberg 322 DE|BE|NL, no prom (add by QID); Mount Scenery 870 vs 887 (pick); Vinson 4892 no country (use P30); Elbrus, Denali, Aconcagua, Kilimanjaro OK; all 14 eight-thousanders OK, sub-summits drop at >=300.
- clean: raw wdt: elevations often feet; bogus units (Q110272053, Q6452016, Q199); region/range items with elevations; Kinabalu sub-peaks with wrong heights (Kemuncak King George 4218); same-name wrong class; multi values per QID (dedupe BestRank).
- UNVERIFIED: GeoNames/OSM counts and values; Kirmse prominence dataset licence.
- gaps for D-002: source choice confirm with developer; cut-off (600 m -> ~3.3k rows proposed).
