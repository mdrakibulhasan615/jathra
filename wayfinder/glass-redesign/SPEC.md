# D-004 Dark liquid-glass design system (spec)

Prototype: `proto/system/` (app "proto_system", com.example.proto_system). Code is the reference:
`lib/tokens.dart` (all tokens), `lib/glass.dart` (glass surface), `lib/components.dart` (components), `lib/main.dart` (sample screens).
Replaces T-002 (light theme, Inter, Material Symbols). Dark only.

Brief: travel tracker for people who log countries. Mood: calm, precise, night. Reference: the developer's dark "control room" concept (near-black, frosted dark glass, thin numerals). Main action per screen: Map = see and mark countries; Stats = read the totals; Settings = back up.

## 1. Palette

| Token | Value | Use |
|---|---|---|
| `bg` | #0B0D10 | app background, glass tint colour |
| `bgRaised` | #14181D | opaque surface (no map behind, fallback lists) |
| `mapWater` / `mapLand` | #0E1116 / #2A313B | flat dark map |
| `ink` | #F4F6F8 | primary text and icons |
| `ink2` | ink 72% | secondary text |
| `ink3` | ink 55% | small labels (uppercase, 12 px) |
| `inkTail` | ink 40% | dimmed numeral tail; large text only (>= 24 px) |
| `inkDisabled` | ink 38% | disabled (no contrast rule) |
| `fillHover` | white 6% | pressed list row |
| `fillSecondary` | white 10% | secondary button, corner arrow |
| `fillActive` | white 14% | active chip, pill highlight ("lighter glass") |
| `rim` / `rimStrong` | white 20% / 40% | hairline borders / active chip rim, dashed ring |
| `focus` | ink 90% | 2 dp focus ring |
| `scrim` | black 60% | behind dialogs |

Glass levels (dark tint over the blurred map, shader recipe B from D-001):
- `base` 70%: cards, bottom pill, map buttons.
- `raised` 80%: sheets, dialogs, banners (text-heavy).
- Rim and edge light come from the shader. Do not add a Flutter border on glass.

Pages without the map focus (Stats, Settings): the map stays live behind, dimmed by `bg` 50%. A `bg` fade covers the status bar area so scrolled text never meets system icons.

Contrast (WCAG, measured against: base #0B0D10 / glass over land #14181D / active chip #262B32 / worst case bare land #2A313B):

| Colour | base | glass | chip | worst | Rule |
|---|---|---|---|---|---|
| ink #F4F6F8 | 18.0 | 16.5 | 13.2 | 12.1 | text 4.5 |
| ink2 72% | 9.5 | 9.0 | 7.6 | 7.1 | text 4.5 |
| ink3 55% | 5.9 | 5.7 | 5.1 | 4.8 | text 4.5 |
| inkTail 40% | ~3.7 | ~3.7 | ~3.5 | ~3.3 | large text 3.0 |
| Been #6CC0F0 | 9.7 | 8.9 | 7.1 | 6.5 | text 4.5 |
| Lived #3DD6A3 | 10.5 | 9.6 | 7.7 | 7.1 | text 4.5 |
| Wishlist / warning #F2A93B | 9.7 | 8.9 | 7.1 | 6.6 | text 4.5 |
| danger #FF7A6B | 7.6 | 7.0 | 5.6 | 5.2 | text 4.5 |
| online #4ADE80 | 11.2 | 10.2 | 8.2 | 7.5 | icon 3.0 |

## 2. Status (never colour alone)
| Status | Colour | Icon (Phosphor Light) | Map pattern |
|---|---|---|---|
| Been | #6CC0F0 | check-circle | solid fill |
| Lived | #3DD6A3 | house | hatch |
| Wishlist | #F2A93B | star | dots |
| Unmarked | #8A93A3 | none | none |
- Every status shows colour + icon + word (or the word in the TalkBack label for compact chips).
- Orange is the only accent: Wishlist, warnings, chart highlights. Danger (#FF7A6B) is for destructive actions only.
- Connection: green 8 dp dot + "Online"; orange warning triangle + "Offline" in orange text.

## 3. Type (Outfit, OFL, static 200/300/400/500, ~191 KB)
| Style | Size / weight / height | Use |
|---|---|---|
| numeralXl | 64 / 200 / 1.0, tracking -1.5 | hero number |
| numeralLg | 40 / 200 / 1.05 | card numbers |
| numeralMd | 28 / 200 / 1.1 | small stats |
| title | 22 / 300 (28 for page titles) | sheet, dialog, page titles |
| headline | 18 / 400 | section heads |
| body | 16 / 400 / 1.45 | body, list titles |
| bodySm | 14 / 400, ink2 | subtitles, captions |
| label | 12 / 400, tracking 1.2, UPPERCASE, ink3 | small labels |
| button | 16 / 500 | button labels, chip counts |
| chip | 14 / 400 | chip words |
- Max two weights per view: 200 numerals + 400 text. 500 only for button labels and chip counts.
- Numerals: tabular figures. Dimmed tail: "12" + " of 197" (tail at 40% size), "142," + "580", "6" + ".1%" (tail same size). Tail colour `inkTail`.
- Text scale: body follows the system scale fully. Large numerals cap at 1.3x and use scale-down to fit, so they never wrap (D-003 finding). Bottom pill labels and map button icons cap at 1.3x. Attribution text does not scale (legal strip).
- Do not use codes where "I" and "l" look the same.

## 4. Spacing, radius, lines
- Spacing (dp): 4, 8, 12, 16, 20, 24, 32, 40, 56. Screen edge 16. Card padding 20. Dialog padding 24. Gap between cards 12.
- Radius (dp): xs 8, sm 12, md 16, lg 24 (banner), card 28, sheet 32, full = half the height (pills, circles).
- Nested corners: `concentricRadius(outer, padding, own:)` in `tokens.dart` (self-check `test/radius_test.dart`):
  - padding <= 6: concentric, inner = outer - padding (pill highlight 32 - 6 = 26; toggle thumb 16 - 4 = 12).
  - 6 < padding < 24: half the outer radius.
  - padding >= 24, or padding >= 2x the concentric radius: the inner element keeps its own radius (buttons in a dialog stay pills).
  - A border counts as padding.
- Lines (dp): hairline 1 (rims, dividers); icon stroke 1.5 at 24 (fixed by Phosphor Light); dashed ring 1 (36 dashes, 50% duty, `rimStrong`); country borders 0.8; route 2 (solid white = travelled, dashed white = planned, M5); focus ring 2.

## 5. Icons
- Phosphor Light (MIT): bundled TTF `fonts/Phosphor-Light.ttf` + own `IconData` constants (`Ph` in `tokens.dart`). Do not use `phosphor_flutter` (does not build on Flutter 3.50). Release builds tree-shake the font to ~6 KB.
- Sizes: 16 (chips), 20 (buttons, close, caret), 24 (rows, tabs, map buttons). Icons in rows and chips scale with text (`Ic.scaled`, max 2x); icons in fixed controls cap at 1.3x.
- White line art only. Status icons carry the status colour. One icon set; no emoji; large pictures are own line art.

## 6. Components (all in `components.dart`)
- `Press`: shared tap, keyboard (Enter/Space), focus ring, TalkBack label, selected/toggled state. Press = scale 0.97 + haptic tick.
- `GlassCard`: base glass, radius 28, padding 20. Optional `CornerArrow` "↗" (40 dp circle, 48 dp target, 8 dp from the corner); text keeps 56 dp clear of it.
- `PillChip`: 40 dp visual in a 48 dp target, pill. Idle = rim only. Active = `fillActive` + `rimStrong`. Optional status icon and count. `compact` = icon + count (word stays in TalkBack).
- `AppButton`: 52 dp high, pill, label 16/500. Primary = solid ink with dark text (one per screen). Secondary = `fillSecondary` + rim. Destructive = danger 12% fill + danger rim + danger text. Disabled = 38% opacity. Loading = 20 dp spinner, label kept in TalkBack.
- `RoundMapButton`: 52 dp base-glass circle, icon 24. Plain (no ring). Active state tints the icon Been blue.
- `ZoomCapsule`: one glass capsule 52 x 104, "+" and "-" targets, hairline divider.
- `TripMarker` (M5 trip replay, NOT on the map tab): navigation arrow in a 44 dp glass disc with a white dashed ring 12 dp outside. Rotates with the heading.
- `BottomPill`: floating base glass, 64 dp high (grows with text up to 1.3x), 3 tabs x 96 dp (Map, Stats, Settings), icon + label. Highlight = `fillActive` + rim, radius concentric (26), slides with a transform.
- `GlassSheet`: floating raised glass, 8 dp from the screen edges, radius 32, drag handle 36 x 4, title + close (48 dp). Covers the pill while open. Back closes it.
- `GlassDialog`: raised glass, radius 28, padding 24, max width 400, `scrim` behind. Title 22/300, body 16 ink2, stacked full-width buttons (Cancel first with autofocus, then the destructive action; CEO decision T-025, 2026-12-04). Back and scrim tap cancel.
- `GlassToggle`: track 52 x 32 (radius 16), thumb 24 (radius 12). Off = `fillSecondary` + `rimStrong`, thumb ink2. On = ink track, dark thumb. Thumb slides 200 ms.
- `ListRow`: min 56 dp, icon 24, title body + subtitle bodySm, trailing widget or caret.
- `NumeralBlock`: label (uppercase) + numeral with dimmed tail + optional caption. One TalkBack label ("Countries visited: 12 of 197, 6.1% of the world").
- `GlassBanner`: raised glass, radius 24, orange warning triangle, title + body + optional text action (orange, 48 dp target) + close. Live region.
- `StatusDot`: see section 2.

## 7. Map-tab layout
- Stats card on top: full width minus 16 dp edges, below the status bar (safe top + 8). Numeral "12 of 197", caption, compact status chips, corner arrow opens Stats.
- Right column, 16 dp from the edge, 12 dp gaps: search, map choice (opens the Map style sheet: Simple / Globe / Green), locate, zoom capsule. Its bottom sits 24 dp + 16 dp above the pill.
- Bottom pill centred, 16 dp above the gesture bar.
- Attribution strip: 24 dp directly above the pill, left aligned, never covered (Mapbox logo and attribution go here on the globe).
- Banners (for example "Location is off") sit left of the button column, at the same bottom line.

## 8. Motion
| Trigger | Duration | Easing | Reduce motion |
|---|---|---|---|
| Press (scale 0.97) | 120 ms | easeOutCubic | 0 ms |
| Chip, toggle, state change | 200 ms | easeOutCubic | 0 ms |
| Pill highlight slide | 300 ms | easeOutCubic | 0 ms |
| Sheet open / close | 300 / 200 ms (slide from below) | easeOutCubic | 0 ms (shows at once) |
| Page dim on tab change | 200 ms fade | linear | 0 ms |
- All durations go through `M.of(context, d)`: `MediaQuery.disableAnimations` = 0. Animate transform and opacity only. Every animation can be interrupted (a new tap sets the new end state).
- Glass that moves (sheet slide, scroll, press scale) reads its screen rect in `paint()`. Rule: no `RepaintBoundary` between a moving parent and a `Glass` (ListView adds one per item: use `addRepaintBoundaries: false` or a Column in a scroll view).

## 9. Accessibility
- Touch targets >= 48 dp, gaps >= 8 dp. Map buttons 52 dp.
- 200% text (S24+ "font size max" = Android non-linear 2.0): checked on Map and Stats. Body wraps; numerals cap and scale down; pill grows; nothing overlaps.
- TalkBack: every control has a label and state (selected tab "Map, tab 1 of 3"; toggles report on/off; loading buttons say "loading"). Decorative icons are excluded. Sheet and dialog titles are headers. Banners are live regions.
- Keyboard: Enter/Space activate; 2 dp focus ring.
- Status is never colour only (section 2).

## 10. Fallback
- `ImageFilter.isShaderFilterSupported == false` (no Impeller) -> frosted recipe C: blur sigma 16 + `bg` tint (level - 10%) + hairline rim lit from the top-left. Same layout and tokens. Settings has a prototype switch "Frosted glass" to compare.

## 11. Measured (S24+, profile, 5 s map pan per view, ms)
| View | frames | UI p90 | raster p90 | raster p50 | > 8.3 ms |
|---|---|---|---|---|---|
| map (card, 4 buttons, pill) | 301 / 302 | 1.5 / 1.5 | 5.9 / 6.3 | 4.8 / 4.9 | 0 / 1 |
| map + sheet open | 302 / 301 | 1.7 / 1.8 | 6.5 / 6.6 | 5.3 / 5.1 | 0 / 2 |
| stats (5 cards, pill) | 302 / 302 | 0.9 / 1.2 | 6.6 / 6.7 | 5.4 / 5.0 | 3 / 13 |
| settings (4 cards, pill) | 301 | 1.9 | 6.6 | 5.2 | 10 |
Two runs (run 2 stopped after "stats": another prototype app took the phone). 60 Hz display. 120 Hz and heat not tested.

## 12. Open for the build
- Glass over the green map look: not checked here.
- Country fills with patterns (hatch, dots) on the map: pattern assets not made here.
- Share card in glass style: not specified.
