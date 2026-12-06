<p align="center">
  <img src="assets/brand/jathra_logo_192.png" width="96" alt="Jathra logo">
</p>

<h1 align="center">Jathra</h1>

<p align="center">
  Colour in the world as you travel. Log countries and mountains, keep photos, and watch your map fill up.<br>
  Android app built with Flutter. Free. Currently in beta.
</p>

## Features

- **Map:** flat world map and a 3D globe. Mark countries **Been**, **Lived** or **Wishlist**. 197 countries (193 UN members plus Vatican, Palestine, Taiwan and Kosovo). Territories such as Northern Cyprus count only if you turn them on.
- **Countries:** year visited, number of visits, notes and photos for each one. Add many countries at once.
- **Photos:** private gallery per country, compressed on the phone and shown only through signed links.
- **Stats:** countries out of 197, share of the world, continents. Share your map as an image.
- **Mountains (in progress):** 3,324 peaks from Wikidata, ranked by height. Log climbs, keep a wishlist and work through challenges: Seven Summits, the 8,000ers, country high points and Malaysia's 10 highest.
- **Account and data:** works without an account, all data stays on the phone. Sign in with email or Google to back up and sync across phones, with offline use. Export your data, or delete your account and everything in it.

## What it looks like

### Map: colour in the world
Tap any country to mark it. **Been** is blue, **Lived** is green with stripes, **Wishlist** is orange. Switch between a flat map and a 3D globe.

<table>
<tr>
<td align="center" valign="top" width="33%"><img src="docs/screenshots/map-flat.png" width="230" alt="Flat world map with two countries marked as been"><br><sub><b>Flat map.</b> Pan, zoom and search. The legend at the top filters what you see.</sub></td>
<td align="center" valign="top" width="33%"><img src="docs/screenshots/map-globe.png" width="230" alt="3D globe"><br><sub><b>3D globe.</b> The same marks on a spinning globe.</sub></td>
<td align="center" valign="top" width="33%"><img src="docs/screenshots/country-sheet.png" width="230" alt="Country sheet for Thailand with status, year, visits, notes and photos"><br><sub><b>Country sheet.</b> Tap a country: set the status, year, number of visits and notes.</sub></td>
</tr>
</table>

### Add countries fast
<table>
<tr>
<td align="center" valign="top" width="33%"><img src="docs/screenshots/add-countries.png" width="230" alt="Bulk add: tick countries you have been to"><br><sub><b>Add in bulk.</b> Tick many countries at once, grouped by continent. Countries you already marked show their status.</sub></td>
<td></td>
<td></td>
</tr>
</table>

### Photos
Add photos to each country. They are stored privately, and the cards fan out like a hand of cards.

<table>
<tr>
<td align="center" valign="top" width="33%"><img src="docs/screenshots/photos-collapsed.png" width="230" alt="Country sheet with a stack of photos"><br><sub><b>Stacked.</b> Photos sit in a small stack under your notes.</sub></td>
<td align="center" valign="top" width="33%"><img src="docs/screenshots/photos-expanded.png" width="230" alt="Photo cards fanned out over the sheet"><br><sub><b>Fanned out.</b> Tap to open the deck, swipe to move between photos.</sub></td>
<td></td>
</tr>
</table>

<sub>The photos in these two screenshots are drawn sample images.</sub>

### Stats: how much of the world
<table>
<tr>
<td align="center" valign="top" width="33%"><img src="docs/screenshots/stats.png" width="230" alt="Stats: 10 of 197 countries, 5 percent of the world, 2 of 6 continents"><br><sub><b>Your numbers.</b> Countries out of 197, share of the world and continents. Share your map as an image.</sub></td>
<td></td>
<td></td>
</tr>
</table>

### Mountains
Browse 3,324 peaks ranked by height, log your climbs and work through challenges.

<table>
<tr>
<td align="center" valign="top" width="33%"><img src="docs/screenshots/mountains-peaks.png" width="230" alt="Ranked list of peaks with search and filters"><br><sub><b>Peaks.</b> Search, filter by continent, country or height. A tick marks peaks you have climbed.</sub></td>
<td align="center" valign="top" width="33%"><img src="docs/screenshots/mountain-page.png" width="230" alt="Mount Kinabalu page with rank, challenges and logged climbs"><br><sub><b>Mountain page.</b> Height, rank in its country and in Jathra, the challenges it counts for, and your climbs.</sub></td>
<td align="center" valign="top" width="33%"><img src="docs/screenshots/mountains-challenges.png" width="230" alt="Challenges: Seven Summits, the 8,000ers, country high points, Malaysia's 10 highest"><br><sub><b>Challenges.</b> Seven Summits, the 8,000ers, country high points and more, with progress rings.</sub></td>
</tr>
</table>

## Tech stack

| Part | Choice |
|---|---|
| App | Flutter (Dart), Android |
| Flat map | MapLibre with an own style |
| Globe | Mapbox |
| Local database | drift (SQLite), offline-first with sync |
| Backend | Supabase: Postgres with row-level security, auth, private storage |
| Design | Dark "liquid glass" UI, Outfit font, Phosphor icons |

## Run it locally

1. Install Flutter 3.50+, JDK 17 and the Android SDK.
2. Create `env.local.json` in the project root (it is git-ignored):
   ```json
   {
     "SUPABASE_URL": "https://<your-project>.supabase.co",
     "SUPABASE_ANON_KEY": "<publishable anon key>",
     "GOOGLE_WEB_CLIENT_ID": "<Google OAuth web client id>",
     "MAPBOX_TOKEN": "<Mapbox public token>"
   }
   ```
   Without it the app still runs in guest mode, without sign-in or sync.
3. Run:
   ```bash
   flutter pub get
   flutter run --dart-define-from-file=env.local.json
   ```

Tests: `flutter test`. Lint: `flutter analyze`. Database tests: `npm --prefix supabase/tests test`.

## Data and credits

- Country shapes: [Natural Earth](https://www.naturalearthdata.com/) (public domain).
- Malaysian district shapes: [geoBoundaries](https://www.geoboundaries.org/) (CC BY 3.0).
- Peaks: [Wikidata](https://www.wikidata.org/) (CC0).
- Elevation and imagery: Copernicus, NASA, Mapterhorn.
- Globe: [Mapbox](https://www.mapbox.com/). Flat map: [MapLibre](https://maplibre.org/).
