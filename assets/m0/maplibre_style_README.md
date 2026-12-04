# MapLibre style (T-017)

Colours are hex values from `lib/design/tokens/colors.dart`. No new colours.

| Layer | Light | Token | Dark | Token |
|---|---|---|---|---|
| water (background) | #D5DAE1 | outline | #0E1116 | background |
| land (fill) | #FFFFFF | surface | #2A313B | outline |
| borders (line) | #6B7280 at 0.5 opacity | outlineStrong | #FFFFFF 0.8 dp at 0.6 opacity (T-023, MapFill) | MapFill.border* |

Status fill sits below the borders. T-023: its opacity follows the zoom (`tintOpacityByZoom` in `lib/app/map/country_layer.dart`, MapFill tokens). Status colours from `status.dart` stay readable on both land colours.

Source `land` holds `"data": "REPLACE_BY_CODE"`. The Builder must replace it with the Natural Earth GeoJSON before the style loads. Land and borders use this one source.
The Builder must declare the two JSON files in `pubspec.yaml`.

## Contrast (WCAG ratios, status at 0.6 opacity blended on land)
| Check | Light | Dark |
|---|---|---|
| land vs water | 1.41:1 | 1.44:1 (was 1.10 with surface) |
| Been on land | 2.54 | 3.03 |
| Lived on land | 2.56 | 3.16 |
| Wishlist on land | 2.37 | 3.03 |

Dark passes 3:1 at 0.6. Light at 0.6 stays under 3:1 for all three colours (no token swap helps: white is the lightest land), so light uses 0.8 in code. Light at 0.8 (computed by the CEO): Been 3.62, Lived 3.68, Wishlist 3.29. All pass 3:1.
