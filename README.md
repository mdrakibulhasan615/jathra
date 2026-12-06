<p align="center">
  <img src="assets/brand/jathra_logo_192.png" width="96" alt="Jathra logo">
</p>

<h1 align="center">Jathra</h1>

<p align="center">
  Colour in the world as you travel. Log countries and mountains, keep photos, and watch your map fill up.<br>
  Android app built with Flutter. Free. Currently in beta.
</p>

## Screenshots

| World map | Globe | Country sheet |
|:---:|:---:|:---:|
| <img src="docs/screenshots/map-flat.png" width="240" alt="Flat world map with visited countries"> | <img src="docs/screenshots/map-globe.png" width="240" alt="3D globe view"> | <img src="docs/screenshots/country-sheet.png" width="240" alt="Country sheet with status, year, visits and photos"> |

| Stats | Mountains | Challenges |
|:---:|:---:|:---:|
| <img src="docs/screenshots/stats.png" width="240" alt="Stats: countries, share of the world, continents"> | <img src="docs/screenshots/mountains-peaks.png" width="240" alt="Ranked list of peaks"> | <img src="docs/screenshots/mountains-challenges.png" width="240" alt="Peak challenges such as the Seven Summits"> |

| Photos | Photos, opened |
|:---:|:---:|
| <img src="docs/screenshots/photos-collapsed.png" width="240" alt="Country sheet with a stack of photos"> | <img src="docs/screenshots/photos-expanded.png" width="240" alt="Photo cards fanned out over the sheet"> |

<sub>Photo screenshots use drawn sample images.</sub>

## Features

**Map**
- Flat world map and a 3D globe. Tap a country to mark it **Been**, **Lived** or **Wishlist**.
- Search, zoom, locate me, and map layers.
- 197 countries (193 UN members plus Vatican, Palestine, Taiwan, Kosovo). Territories such as Northern Cyprus can be counted from Settings.

**Countries**
- Per country: status, year visited, number of visits, notes and photos.
- Add many countries at once from Settings.

**Photos**
- Private photo gallery per country, shown as a fanned card carousel.
- Stored privately, compressed on the phone, shown only through signed links.

**Stats**
- Countries visited out of 197, share of the world, continents.
- Share your map as an image.

**Mountains** (in progress)
- 3,324 peaks from Wikidata, ranked by height. Filter by continent, country, height and range.
- Log climbs and keep a peak wishlist.
- Challenges: Seven Summits, the 8,000ers, country high points, Malaysia's 10 highest.

**Account and data**
- Works without an account: everything stays on the phone.
- Sign in with email or Google to back up and sync across phones. Works offline and syncs later.
- Export your data, or delete your account and everything in it.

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
