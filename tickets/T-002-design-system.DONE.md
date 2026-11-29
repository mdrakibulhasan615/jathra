---
id: T-002
title: design-system
status: DONE
milestone: MVP
complexity: normal
tdd: false
ui: true
designer_codes: false
depends_on: [T-001]
completed: 2026-11-29
fix_loops: 1
---

# T-002 design-system
✅ DONE 2026-11-29

## Goal
Design system and base components from the references and Apple HIG principles. Tokens, Inter font, spacing, buttons, inputs, layout shell, colour-blind-safe status colours (GEO-02, NFR-05), dark mode.
Spec: PLAN_OVERVIEW.md. Context: PROJECT_CONTEXT.md.

## Acceptance criteria
- [x] Tokens and base components exist in code.
- [x] Status colours differ by more than colour (NFR-05).
- [x] Touch targets meet HIG size.
- [x] One demo screen shows all components.

## Plan (Planner)
- Layout: `lib/design/tokens/` (colors, spacing, typography, status), `lib/design/theme.dart` (buildTheme(Brightness), ThemeMode.system), `lib/design/components/` (app_button, app_text_field, status_chip, app_card, app_scaffold), barrel `design.dart`, `lib/design/demo/design_demo_screen.dart`. `main.dart` home = demo screen for now (T-010 replaces it).
- No new packages. Bundle Inter (Regular, Medium, SemiBold, OFL licence, about 1 MB) as asset in `fonts/`. Do not use google_fonts (runtime network). Builder downloads from the official release. If download fails, stop and report.
- `pubspec.yaml` has `material_ui ^1.1.0` from `flutter create`. Builder checks if needed. Ask CEO before removing.
- Status = colour + distinct icon + text label (Been: check, Lived: home, Wishlist: star, Unmarked: neutral, no icon). Okabe-Ito based colours. Contrast >= 3:1 against background in light and dark. Token `StatusStyle.pattern` (solid, hatch, dots) for T-003. No map code.
- `minTapTarget = 48`. Components take label strings from the caller (NFR-04). No l10n package.
- Tests in `test/design/`: tokens (unique colour/icon/label, contrast), theme (Inter, both modes), components (tap size >= 48, onPressed, disabled, error text, chip icon+label), demo (no overflow at 360dp and text scale 1.5, light and dark). Keep smoke test. Run analyze, test, then debug APK build once.
- Out of scope: map, navigation framework, state management.
- Developer questions (non-blocking): bundled Inter OK? Approve status palette and icons after design.

## Design (Designer)
Brief: travel/hiking tracker. Users are travellers and hikers. Mood: calm, clear, map-first. One accent only: ink (neutral) so the status colours are the only chroma. Style: flat minimal, light and dark designed as a pair. Font: Inter (400, 500, 600). Icons: Material Symbols Rounded outline, 24 px, one set only.

### Colour tokens (hex; contrast computed by WCAG formula)
| Token | Light | Dark | Notes |
|---|---|---|---|
| background | #F7F8FA | #0E1116 | screen |
| surface | #FFFFFF | #171B22 | cards, fields |
| outline (divider) | #D5DAE1 | #2A313B | decoration only |
| outlineStrong (field border) | #6B7280 | #8A93A3 | 4.83 / 5.58 on surface |
| text | #14181F | #EEF1F5 | 16.75 on bg / 16.69 on bg |
| textMuted | #505A68 | #A3ADBB | 6.58 on bg / 8.33 on bg |
| primary (ink) | #14181F | #EEF1F5 | fill of primary button |
| onPrimary | #FFFFFF | #0E1116 | 17.79 / 16.69 |
| error | #B3261E | #FF8A80 | 6.54 on surface / 7.56 on surface |
| focusRing | #0072B2 | #56B4E9 | 2 px, 2 px offset, >= 4.88 / 7.48 |

### Status tokens (Okabe-Ito based, per-mode value; ratio vs background / vs surface)
| Status | Light | Dark | Icon (Material) | Pattern | Label |
|---|---|---|---|---|---|
| Been | #0072B2 (4.88 / 5.19) | #56B4E9 (7.48 / 8.20) | `check_circle` | solid | "Been" |
| Lived | #007A5A (5.03 / 5.34) | #2FC79A (8.02 / 8.79) | `home` | hatch | "Lived" |
| Wishlist | #B35F00 (4.34 / 4.61) | #E69F00 (7.67 / 8.40) | `star` | dots | "Wishlist" |
| Unmarked | #6B7280 (4.55 / 4.83) | #8A93A3 (5.58 / 6.11) | none | none (no fill) | "Not visited" |
All 8 values are >= 3:1 on both backgrounds of their own mode (lowest 4.34). Hues: blue, bluish green, orange, grey. Status differs by icon + pattern + label, not by colour only (NFR-05).
Chip fill = status colour at 12% alpha on surface. Chip text and icon = status colour. Chip text on this tint stays >= 4.5:1 (check in test; if it fails, use `text` for the label).
Error and Wishlist differ: error is red and is used only with an error icon and message text.
Developer must approve: palette, icons, bundled Inter.

### Type scale (Inter; line height ratio; max 2 weights per view)
| Role | Size / line | Weight |
|---|---|---|
| display | 32 / 40 | 600 |
| title | 22 / 28 | 600 |
| subtitle | 18 / 24 | 500 |
| body | 16 / 24 | 400 |
| label (buttons, chips) | 14 / 20 | 500 |
| caption | 12 / 16 | 400 (helper text only; never body) |
Text uses system scale (Dynamic type). Do not clamp below 1.5x. Wrap, do not truncate.

### Spacing, radius, elevation, size
- Spacing (4pt): 4, 8, 12, 16, 24, 32, 48. Screen padding 16 (>= 600 dp: 24). Gap between tap targets >= 8.
- Radius: sm 8 (chip, field), md 12 (button), lg 16 (card). Chip is a stadium (full).
- Elevation: e0 none (default; use outline), e1 card on light: blur 8, y 2, 8% black. Dark mode: no shadow, use outline + surface colour step.
- minTapTarget 48. Icon size 24 (inline 20 inside chips).

### Components
- AppButton (primary, secondary, text). Height 48 (min), horizontal padding 24 (text: 16), radius md, label style. Primary: fill primary, text onPrimary. Secondary: fill none, 1.5 px outlineStrong border, text `text`. Text: no fill, text `text`, underline off. Optional leading icon 20, gap 8. States: hover (web/desktop) +8% overlay; pressed +12% overlay and scale 0.98 (120 ms); focus-visible: focusRing; disabled: 38% opacity, no ripple, semantics disabled; loading: label replaced by 20 px spinner, width kept, taps off, semantics "busy". Full width option. Primary: only one per screen.
- AppTextField. Visible label above field (never placeholder-only), height 56 min, padding 16 x 12, radius sm, fill surface, 1 px outlineStrong border. States: focus 2 px focusRing border; error 2 px error border + error icon + message below (caption, `error`) linked to the field; disabled 38% opacity; read-only: no border, text colour kept. Helper text below in textMuted. Required mark in label text ("(required)"), not colour only.
- StatusChip (status, label from caller). Height 32 visual, hit area 48 when tappable (selected state), padding 12 x 4, gap 4, icon 20 + label. Unmarked has no icon. Selected: 2 px border in status colour + semantics selected. Disabled: 38% opacity. The Semantics label = status name. Row wraps, never truncates.
- AppCard. surface fill, radius lg, padding 16, 1 px outline border, e1 in light. Tappable card: min height 48, pressed overlay 8%, focus ring. Slots: title, body, trailing. Empty variant: icon 24 + one line + one text button.
- AppScaffold. Fills background, top app bar (title style, height 56, back icon 48 target), body inside SafeArea, scroll area padding 16, max content width 640 centred on wide screens. Bottom inset respected for gesture bar. Status bar icons follow theme.

### Motion rules
- Tokens: fast 120 ms (press, hover), base 200 ms (state change, chip select), slow 300 ms (screen enter). Exit = 70% of enter.
- Easing: Curves.easeOutCubic for enter, easeInCubic for exit. No bounce. Animate opacity and transform only.
- Max one kind of motion per interaction. No loops except the loading spinner. All animations can be cancelled by new input.
- Reduce motion: when `MediaQuery.disableAnimations` is true, set durations to 0 (fades allowed at 0). Spinner becomes a static "Loading" text with a progress icon.

### Demo screen layout (DesignDemoScreen, in AppScaffold, scrolls)
1. Title "Design system" and a theme note "Follows system light/dark".
2. Section "Status": 4 StatusChips in a Wrap (Been, Lived, Wishlist, Not visited), plus one selected.
3. Section "Buttons": primary "Save country", secondary "Add photo", text "Cancel", disabled primary, loading primary.
4. Section "Fields": field "Country" with helper "Start typing a name"; field "Email" in error "Enter an email like name@example.com".
5. Section "Cards": card "Malaysia" with chip Been and body "Visited 3 times"; empty card "No places yet" with button "Mark a country".
Sections use title style, 24 gap; items 8-12 gap. Must not overflow at 360 dp and text scale 1.5.

### HIG mapping (D11)
- Clarity: ink-only accent, one primary button per screen, status colours carry the meaning.
- Hierarchy: 6 type roles, 2 weights max per view, spacing steps group related items.
- Safe areas: AppScaffold uses SafeArea and bottom inset.
- Touch targets: 48 (above HIG 44), 8 gap.
- Motion: short, purposeful, cancelable, reduce-motion respected.
- Accessibility: contrast >= 4.5 text, >= 3 non-text; focus ring; semantics labels; icon + pattern + text for status; Dynamic type.
- Dark mode: designed with light; tonal lighter hues, not inverted. Android back gesture and share sheet kept (no custom nav in this ticket).
## Build notes (Builder)
- Built per spec. analyze 0 issues, 19/19 tests, debug APK builds. Not seen on a device.
- Files: `lib/design/` (tokens, theme, components, demo, `design.dart`), `main.dart` home = demo, `fonts/` Inter 400/500/600 v4.1 + OFL.txt (+1.2 MB), `test/design/` (3 files).
- Deviations: chip label uses `text` colour (4.5:1 test). Added `AppPressable`. Home icon filled (no outline in Rounded set). Reduce-motion loading shows hourglass icon (no hard-coded string). No semantics busy flag (Flutter has none).
- `material_ui` is needed: `package:flutter/material.dart` is deprecated in this Flutter version. Keep it.
- No widget test for focus ring, hover, press scale.
## Test report (Tester)
Result: PASS (no code failures; one spec typo, see Notes).
Commands: flutter analyze = 0 issues. flutter test = 19/19 pass. flutter build apk --debug = built app-debug.apk. Device R5CX60MHHHZ listed by adb.
Criteria:
- Tokens and base components exist: PASS (lib/design/tokens, theme.dart, 5 components + AppPressable, demo).
- Status differs by more than colour: PASS. Icons check/home/star/none, patterns solid/hatch/dots/none, labels from caller. Tests cover icon + label.
- Touch targets: PASS. minTapTarget 48 in button, chip (tappable), card, back icon. Field min 56. Tests assert >= 48 and >= 56.
- One demo screen shows all components: PASS (demo test, no overflow at 360dp, scale 1.5, light and dark).
Independent checks:
- Token hex values equal the Design spec (all colour, status tokens).
- Contrast recomputed (WCAG), status vs bg / vs surface: light Been 4.88/5.19, Lived 5.03/5.34, Wishlist 4.34/4.61, Unmarked 4.55/4.83. Dark Been 8.20/7.48, Lived 8.79/8.02, Wishlist 8.40/7.67, Unmarked 6.11/5.58. All >= 3:1.
- Chip label (`text` colour on 12% tint): 12.3 to 15.3:1, passes 4.5. Status-colour text would fail (3.95 to 4.38 for Been/Wishlist/Unmarked light), so the `text` deviation is right.
- No hard-coded user-facing strings in components (labels come from the caller). Only an hourglass icon in reduce-motion.
- Fonts: Inter-Regular/Medium/SemiBold.ttf and OFL.txt exist in fonts/, match pubspec.
Notes (non-blocking):
- Spec dark status ratios have bg and surface swapped (spec says Been dark 7.48/8.20, real is bg 8.20, surface 7.48). Values still pass. Owner: designer (doc fix).
- Icons are the `_outline_rounded` variants for check and star, as designed. No test for focus ring, hover, press scale (as Builder noted).
Not tested: visual look on device (see run result in the reply), reduce-motion behaviour.

### Round 2 (Tester)
Result: PASS.
Commands: flutter analyze = 0 issues. flutter test = 21/21 pass (2 new). flutter build apk --debug = built. Installed on R5CX60MHHHZ (Samsung S24+, 1080x2340) and run.
Review items (code read):
- 2 app_scaffold.dart:30 tooltip `backLabel ?? MaterialLocalizations...backButtonTooltip`: fixed.
- 3 app_text_field.dart:43 `fullLabel` with requiredMark in semantics: fixed (test added).
- Extras: app_button no `() {}` stub (onPressed null path used): fixed. status_chip StadiumBorder: fixed. main.dart LicenseRegistry loads fonts/OFL.txt, listed in pubspec: fixed.
- 1 Screenshots in `.shots/`: t002-light-1x(.png,-b,-c), t002-dark-1x(.png,-b,-c), t002-dark-1.5x(.png,-b,-c,-d). Phone is 1080 px wide (about 411 dp); 360 dp is covered by the widget test only.
Visual check (all pages, light, dark, scale 1.5): no clipped text, no overlap, no overflow. Chips are stadium shaped. Status chips differ by icon, tint and label (blue, green, orange, grey; Not visited has no icon). Selected chip has a 2 px border. Error field has red border, icon and message. At 1.5x, chips and error text wrap, not truncate. Contrast looks fine in both modes. Disabled button is grey, clearly distinct.
Minor (non-blocking):
- Gap between title "Design system" and the "Follows system light/dark" note looks large (about 40 dp) vs 8-12 spec. Owner: builder/designer.
- Text buttons ("Cancel", "Mark a country") look indented by 16 dp, so they do not align with the left edge. Per spec padding 16; designer may want to confirm.
- Fields show no text or placeholder (empty by design).
- DEBUG banner is a debug-build artefact.
Phone restored: font_scale 1.0 (original), night mode yes (original). App left running in the foreground.
## Review verdict (Reviewer)
Round 1: NEEDS_FIXES
1. [tester] No screenshots in `.shots/` (light, dark, 360dp, text scale 1.0 and 1.5). Capture them.
2. [builder] `app_scaffold.dart:30`: back button has no semantics label when `backLabel` is null. Fix: tooltip `backLabel ?? MaterialLocalizations.of(context).backButtonTooltip`.
3. [builder] `app_text_field.dart:44,87`: semantics label lacks the required mark. Use `requiredMark == null ? label : '$label $requiredMark'`. Add a test.
CEO_RECOMMENDATION (CEO decided to apply now, small): remove `() {}` stub in `app_button.dart:80`; use StadiumBorder in `status_chip.dart:37`; add LicenseRegistry entry for `fonts/OFL.txt` (Inter OFL).
Not blocking: no tests for focus ring, hover, reduce motion, fullWidth button.

## Developer sign-off
- [x] Approved on: 2026-11-29







