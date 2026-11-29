# MapLibre style (T-017)

Colours are hex values from `lib/design/tokens/colors.dart`. No new colours.

| Layer | Light | Token | Dark | Token |
|---|---|---|---|---|
| water (background) | #D5DAE1 | outline | #0E1116 | background |
| land (fill) | #FFFFFF | surface | #171B22 | surface |
| borders (line) | #6B7280 at 0.5 opacity | outlineStrong | #8A93A3 at 0.35 opacity | outlineStrong |

Status fill sits on top at 0.6 opacity. Status colours from `status.dart` stay readable on both land colours.

Source `land` holds `"data": "REPLACE_BY_CODE"`. The Builder must replace it with the Natural Earth GeoJSON before the style loads. Land and borders use this one source.
The Builder must declare the two JSON files in `pubspec.yaml`.
