# Green map tiles (T-024)

Builds `assets/green/green_moss_z6.v1.pmtiles`: the "Green" map look (D-002, D-005, variant A Moss, z0-6).
Raster WebP tiles, 256 px, Web Mercator. Hillshade is baked in. Antarctica and Greenland are darker.

Raw inputs are never in git. Keep them outside the repo or in a git-ignored folder.

## Tool versions
- Python 3.14.0
- Pillow 12.1.1, numpy 2.4.6, pmtiles 3.8.1 (`pip install pillow==12.1.1 numpy==2.4.6 pmtiles==3.8.1`)
- Same inputs and versions give the same output bytes. Other Pillow or libwebp versions can change the bytes.

## Inputs
| Input | Source | sha256 |
|---|---|---|
| `bmng_topo_july_21600.jpg` (21600 x 10800) | NASA Earth Observatory, Blue Marble Next Generation, topography, July 2004. URL: TO CONFIRM (candidate: `https://eoimages.gsfc.nasa.gov/images/imagerecords/73000/73751/world.topo.200407.3x21600x10800.jpg`) | `40a42c4511ccfbcdc6928d026a50da190e718772c7e6141ebd4ee9dbe946eda8` |
| Mapterhorn DEM z0-5 (Terrarium WebP, 1042 tiles, about 80 MB) | `https://download.mapterhorn.com/planet.pmtiles` (HTTP range requests, `fetch_dem.py`). Data: Copernicus GLO-30 and others. | not pinned (remote file can change) |
| `shade_merc.png` (16384 px) | `hillshade.py` output from the DEM above | `b104d80867f88f16989f6a0a61a2ea8efa7444f50ecd7dd3ca61a8db1766a624` |
| `ne_50m_admin_0_countries.geojson` | `assets/m0/` (Natural Earth 50m, public domain; see `assets/m0/SOURCES.md`) | `3e458fc036ad0a66411f2c1e6cac49c5d7bfb81cb1123bc513b22511a2b7fdeb` |

## Steps
Run from the project root. `<raw>` is a folder outside git.
1. Download the NASA jpg to `<raw>/bmng_topo_july_21600.jpg`. Check the sha256 above.
2. Fetch the DEM: `python -P -E scripts/green_map/fetch_dem.py <raw>/dem 5`
3. Make the hillshade: `python -P -E scripts/green_map/hillshade.py <raw>/dem <raw>/shade_merc.png 10`
4. Build the tiles:
   ```
   python -P -E scripts/green_map/build_tiles.py --bmng <raw>/bmng_topo_july_21600.jpg \
     --countries assets/m0/ne_50m_admin_0_countries.geojson --shade <raw>/shade_merc.png \
     --out assets/green/green_moss_z6.v1.pmtiles
   ```
   Options: `--maxz 6`, `--dark-factor 0.55` (Antarctica and Greenland colour factor), `--dark-blur 20`,
   `--seam-base 1.4` (hillshade gain `base ** (6 - z)`; change it only if the zoom seam shows on the device).
5. Write the new size into `greenTilesBytes` (`lib/app/map/green_tiles.dart`) and the sha256 into `assets/green/SOURCES.md`.
6. A changed output gets a new version in the file name (`v2`): the app then copies the new file and deletes the old one.

## Device check
`bash scripts/green_map/pan_measure.sh com.example.summit_tracker [device serial]` pans the open map
with 20 swipes and prints the frame summary.
