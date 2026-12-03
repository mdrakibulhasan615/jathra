# Research: free dark-green satellite/terrain map (2026-12-03)
Source: general-purpose research agent. Not device-tested. Goes into the decision ticket when the map is charted.

- WARNING: MapLibre Native (Android) has no 3D terrain mesh (hillshade + tilt only). True 3D terrain needs Mapbox. maplibre 0.4.0 hillshade API not checked.
- Mapbox: mobile billing per MAU; satellite and terrain-dem tiles are inside MAU (no tile charge). Free tier 25,000 MAU/month with a card. No card = "demo access" with lower caps; at the cap all Mapbox APIs stop. Our "100 MAU" is probably the demo cap (not confirmed). Raster paint: saturation, hue-rotate, brightness-min/max, contrast → dark muted green possible. Keep logo + attribution; no tile caching outside the SDK offline API. Use of Mapbox tiles in MapLibre: unclear in terms (risk).
- EOX Sentinel-2 cloudless: 2016 = CC BY 4.0 (only free commercial satellite); 2018-2025 = CC BY-NC-SA (commercial needs paid licence). 10 m, ~z13-14. Hosted rate limits unknown.
- Esri World Imagery: key needed, ~2M tiles/month free, no offline caching/redistribution. Card not confirmed.
- MapTiler Satellite Free: no card, 5k sessions/100k requests, personal/non-commercial only, stops at quota.
- NASA GIBS Blue Marble shaded relief + bathymetry: NASA open data, credit requested, no key, bundling OK, ~500 m (useful to ~z6-8).
- DEM: Mapterhorn (Terrarium WebP, up to z17; global planet.pmtiles z0-12 downloadable for offline; credit per source). AWS Terrain Tiles (Mapzen terrarium z0-15, free, no key, mixed licences, credit). MapLibre demotiles terrain = Alps only (demo).
- Natural Earth shaded relief rasters: public domain, bundle offline, useful to ~z5-6. OpenFreeMap (OpenMapTiles schema, no key) for dark landcover vector (landcover layer and terms not checked).
- Recommendation: (a) z0-6: bundled NE or NASA Blue Marble raster tinted dark green (raster paint) + Mapterhorn hillshade cut to z0-6 + our country fills + thin white lines. Zero licence risk, larger app. (b) closer zoom: dark vector landcover (OpenFreeMap) + Mapterhorn hillshade. Mapbox satellite only on the existing Mapbox globe / 3D route. Avoid EOX 2018+, MapTiler Free, Esri for a freemium app.
