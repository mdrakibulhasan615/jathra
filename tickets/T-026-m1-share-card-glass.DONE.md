---
id: T-026
title: m1-share-card-glass
status: DONE
milestone: MVP
complexity: normal
tdd: false
ui: true
designer_codes: true
external: []
depends_on: [T-025]
completed: 2026-12-04
fix_loops: 0
---

✅ DONE 2026-12-04

# T-026 m1-share-card-glass

## Goal
Restyle the T-021 share card (D-006 Q21): a dark card, the vector world (`world_simple.v1.json`) in dark grey land, plain status tints (no patterns at card size), Outfit thin numerals with dimmed tail, legend with icons and labels. Keep the capture and `share_plus` flow from T-021. No app name on the card (D14 open).

## Acceptance criteria
- [x] The card matches the glass style; status is readable at card size; legend has icon + label.
- [x] The PNG is 1080 px wide; the Android share sheet opens on the S24+.
- [x] Existing share tests still pass; shot updated.

## Plan (Planner)
Planner (2026-12-04). SPEC §12 has no share card glass spec; this plan fills the gap. Designer owns the look.
- **Now:** share_card.dart is a flat `bgRaised` card, 360x450, light land #D5DAE1, hatch/dot tints over white, `pageTitle` numerals. Dark chrome over a light map: a mismatch.
- **Target:** `Palette.bg` card; land `Palette.mapLand`; borders 0.8 dp in `bg`; plain solid fills per status (no pattern); percent in `NumeralBlock`; `splitNumeral` dimmed tail ("12" + " of 197", "3" + " of 6"); legend = status icon + `statusLabel` (plain `Text`, no RichText).
- **No `Glass`/`GlassCard` in the card:** BackdropFilter + shader do not render in `toImage`. Paint "frosted" panels instead: RRect r28, `bg` 70%, hairline `Palette.rim`, optional top highlight (white 6% -> 0). Panels sit on the plain card background, not over the map.
- **Keep:** `ShareCard.size` 360x450, `shown` + default, keys filtered by `shown`, `withNoTextScaling`, one Semantics label, `WorldPainter` path cache + projection. No change to share_flow.dart or share_page.dart (T-027 chip row stays); only the preview frame radius if the card corners change.
- **Delete:** `_fillStatus` patterns, `_SwatchPainter`, local light consts.
- **Split:** Designer writes all of share_card.dart. Builder = check-only step (shown wiring, capture, tests); no-op if green.
- **Tests:** t021_logic capture 1080 wide + add height 1350; t021_views and t027_logic stay green; new: all hidden -> no keys and still captures; each key has its icon (`find.byIcon`); PNG corner alpha 255 or intended rounded corner. Shots: `t21_share_card_real.png`, t027 share shots (default, all, 200%), Outfit loaded.
- **Device (blocked):** share to Files, open 1080x1350 PNG: fills, small countries, sharp text, no black box; share sheet opens. Developer-named countries only (LESSONS).
- **Risks:** small countries invisible at card size; Lived vs Been close for colour-blind users; fallback font in test shots.

**CEO decisions (2026-12-04):** Q1 water = `Palette.bg`. Q2 keep 4:5 (1080x1350). Small countries: draw a small solid dot (status colour) on marked countries below a size limit, so Singapore and Malta show on the card. Colour-blind: the legend icons + 0.8 dp borders are enough for MVP.
## Design (Designer)
UI code (2026-12-04): rewrote `lib/app/share/share_card.dart`. Card 360x450 on `Palette.bg`, square opaque corners. Top `NumeralBlock` "My world" (% dimmed). World: land `mapLand`, 0.8 dp `bg` borders, solid status fills. Marked country < 5 dp gets a 3 dp dot in its status colour with a 1 dp dark ring. Bottom: painted panel (r28, white 10%->6%, hairline rim): Countries + Continents in `numeralLg` with dimmed tails, then legend (icon + plain `Text`, scales down, none when all hidden). Removed `_fillStatus`, `_SwatchPainter`, light consts. No Glass, no motion, no new tokens. `splitNumeral` imported from stats_tab_view.dart.
- Tests: new `test/app/t026_share_card_test.dart` (6: icon + label per key, all hidden captures 1080x1350, opaque corners, small-country dot); t021_logic adds height 1350; t021_extra shot marks Singapore + Malta. analyze 0; 459 pass, 38 skip.
- Shots: `.shots/t21_share_card_real.png`, `t27_share_{default,all,200}.png`.
- Found: Malta has an empty shape in world_simple (`"MLT": []`), so no dot. Fiji dot sits at the right edge (crosses 180°): accepted.
- CEO decision: Malta (and any country with an empty shape) gets its dot from `country_centers.v1.json`. Builder wires it (share_flow.dart may change for this).
## Build notes (Builder)
Builder (2026-12-04): `ShareCard`/`WorldPainter` take `centers` (default `const {}`). Marked country with empty/missing shape -> dot at its centre (same look); empty path no longer dots at (0,0). share_flow.dart reuses `AppServices.centers` (loaded once at bootstrap) and passes them with `filterMarks(_statuses, _shown)`, so `shown` filters these dots too. t026 +1 test (empty-shape marked -> dot, unmarked -> none); t21 real shot uses real centres, shows Malta. analyze 0; 460 pass, 38 skip.
## Test report (Tester)
Run 1 off-device (2026-12-04): PASS. analyze 0; full suite 460 pass, 38 skip; SHOTS t021_extra + t027_shots 11 pass; t026 9 pass (Tester added: zero marks captures 1080x1350; marked with no shape and no centre -> no crash, no dot). Shots: no overflow, legend icon + label, Malta + Singapore dots, no Wishlist key in default share. 200% shot cuts the Share button at the bottom: page scrolls, not a defect.
- Not tested: share sheet, real PNG in Files, text sharpness on device (phone unauthorized).
Device run (2026-12-04): PASS. Share chips solid, default Been + Lived, legend icon + label; Android share sheet opens, Back closes it (nothing sent); 200% page scrolls. Advisory: Singapore dot partly covers peninsular Malaysia. Not tested: saved 1080x1350 PNG, TalkBack. Share sheet shot deleted (showed contacts).
## Review verdict (Reviewer)
Review 1 (2026-12-04): PASS, no blocking items. No Glass/BackdropFilter in the capture; PNG 1080x1350, opaque corners tested; centre dots follow `filterMarks(_statuses, _shown)`; keys follow `shown`; icon + label legend, one Semantics label, no text scaling; dead code gone; tests stronger. analyze 0; share suites 42 pass, 1 skip. Device (share sheet, real PNG) still open.
- CEO_RECOMMENDATION: the T-027 share chip swatches still show hatch/dot patterns and muted tints; make them solid status colours so the chip row matches the card. Small, share_page.dart. For the developer: apply now / new ticket / archive.

## Developer sign-off
- [x] Approved on: 2026-12-04
