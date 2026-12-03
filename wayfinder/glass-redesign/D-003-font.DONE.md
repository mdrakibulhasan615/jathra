---
id: D-003
title: Font choice
type: prototype
afk: false
status: DONE
blocked_by: []
---

## Question
Which free OFL geometric font replaces Inter? Compare 2-3 candidates (for example Outfit, Urbanist, and one more close to the references) on the S24+: large thin numerals with a dimmed tail ("142,580", "12 of 197", "6.1%"), titles, labels, chips, at 100% and 200% text. Check licence, file size, weights 200-500, and digit shapes. Prototype in `wayfinder/glass-redesign/proto/font/`. The developer picks.

## Answer
DECISION (developer, 2026-12-03): **Outfit** (SIL OFL 1.1), weights 200-500, replaces Inter. Reason: closest to the references (round geometric digits, thin weight clear in large numerals). Known weak point: "I" and "l" look the same (avoid ambiguous codes in UI text). Spec must cap the text scale for large numerals and scale icons with text.

Prototype results (Designer, 2026-12-03). App "proto_font" on the S24+; source `proto/font/`.
- Fonts: Outfit, Urbanist, Manrope (+ Inter baseline). All SIL OFL 1.1 (OFL.txt in `proto/font/fonts/`).
- Sizes (one weight / weights 200-500 / variable): Outfit 48 / 191 / 111 KB; Urbanist 41 / 164 / 85 KB; Manrope 96 / 385 / 165 KB; Inter variable 877 KB.
- Designer ranking: 1 Outfit (closest to references, round digits, 200 clear at 64 px; "I"/"l" look the same). 2 Urbanist (thinnest; "11" looks like "ll" at body size; 400 body light on glass). 3 Manrope (most legible small and at 200%; least round, close to Inter; files 2x).
- 200% finding: large numerals wrap ("12 of" / "197"); icons do not scale. The spec needs a capped text scale for large numerals and icons that scale with text.
- Shots: `.shots/d003_{outfit,urbanist,manrope,inter}_{100,200}-android.png`. Cards are a translucent stand-in (no blur): contrast on real glass not checked.
