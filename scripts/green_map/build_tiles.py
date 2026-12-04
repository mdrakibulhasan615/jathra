"""T-024: build the green map raster tiles (Web Mercator, 256 px, WebP) as one PMTiles file.

Inputs (read only; raw downloads, never in git):
  --bmng       NASA Blue Marble NG, topography, July 2004, 21600x10800 jpg (NASA Earth Observatory).
  --countries  Natural Earth 50m countries GeoJSON (land mask, so the ocean is transparent; ATA/GRL mask).
  --shade      hillshade from the Mapterhorn z5 DEM (hillshade.py), Web Mercator 16384 px png.
Output: --out <file>.pmtiles, zoom 0..--maxz, hillshade baked in, Antarctica and Greenland darkened.

Run: python -P -E scripts/green_map/build_tiles.py --bmng <jpg> --countries <geojson> --shade <png> --out <pmtiles>
Deterministic: same inputs and tool versions (README.md) give the same bytes (tile ids sorted).
"""
import argparse
import io
import json
import math

import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from pmtiles.tile import Compression, TileType, zxy_to_tileid
from pmtiles.writer import Writer

Image.MAX_IMAGE_PIXELS = None
TILE = 256
MAX_LAT = 85.0511287798
SHADOW, HIGHLIGHT = 0.8, 0.3  # baked hillshade strength
DARK_CODES = ("ATA", "GRL")  # ice sheets: the grade makes them bright, so they get darker


def polygons(geojson_path, codes=None):
    for f in json.load(open(geojson_path, encoding="utf-8"))["features"]:
        if codes is not None and f["properties"].get("ADM0_A3") not in codes:
            continue
        g = f["geometry"]
        yield from (g["coordinates"] if g["type"] == "MultiPolygon" else [g["coordinates"]])


def mask(geojson_path, w, h, blur, codes=None):
    m = Image.new("L", (w, h), 0)
    d = ImageDraw.Draw(m)
    px = lambda lon, lat: ((lon + 180) / 360 * w, (90 - lat) / 180 * h)
    for poly in polygons(geojson_path, codes):
        for i, ring in enumerate(poly):
            d.polygon([px(*p[:2]) for p in ring], fill=0 if i else 255)
    return m.filter(ImageFilter.GaussianBlur(blur))


def merc_lat(y_norm):
    """y_norm 0..1 from the top of the Mercator world -> latitude in degrees."""
    return math.degrees(math.atan(math.sinh(math.pi * (1 - 2 * y_norm))))


def band(img, z, ty, src_h):
    """Rows ty*256..+256 of the Mercator world at zoom z, sampled from an equirectangular image."""
    world = TILE << z
    ys = (np.arange(TILE) + ty * TILE + 0.5) / world
    lats = np.array([merc_lat(v) for v in ys])
    s = (90 - lats) / 180 * src_h  # fractional source rows
    # Wide margin: the resample kernel must not reach the crop edge, else tile rows show seams.
    m = int(3 * 2 * src_h / world) + 8
    r0, r1 = max(int(s.min()) - m, 0), min(int(math.ceil(s.max())) + m, src_h)
    hc = max(int(round((r1 - r0) * world / (2 * src_h))), 2)
    crop = np.asarray(img.crop((0, r0, img.width, r1)).resize((world, hc), Image.LANCZOS), dtype=np.float32)
    rows = np.clip((s - r0) / (r1 - r0) * hc - 0.5, 0, hc - 1)
    lo = np.floor(rows).astype(int)
    hi = np.minimum(lo + 1, hc - 1)
    t = (rows - lo).reshape(-1, *([1] * (crop.ndim - 1)))
    return crop[lo] * (1 - t) + crop[hi] * t


# Green + grey grade by brightness: forest -> dark moss, grassland -> sage, desert/rock -> grey,
# ice -> light grey (not white). Keeps 20 % of the original colour difference.
RAMP_X = [0.0, 0.12, 0.3, 0.55, 0.8, 1.0]
RAMP = np.array([
    [12, 17, 13],
    [30, 42, 30],
    [62, 76, 56],
    [104, 112, 98],
    [124, 130, 120],
    [144, 148, 141],
], np.float32)


def grade(c):
    lum = (c @ np.array([0.3, 0.59, 0.11], np.float32)) / 255
    out = np.stack([np.interp(lum, RAMP_X, RAMP[:, i]) for i in range(3)], axis=-1)
    return out + (c - lum[..., None] * 255) * 0.2


def darken(c, d, factor):
    """d 0..255 mask: 255 multiplies the colour by factor, 0 keeps it."""
    return c * (1 - d[..., None] / 255 * (1 - factor))


def webp(arr, q):
    buf = io.BytesIO()
    Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGBA").save(buf, "WEBP", quality=q, alpha_quality=80, method=6)
    return buf.getvalue()


def self_check():
    assert abs(merc_lat(0.5)) < 1e-9 and abs(merc_lat(0) - MAX_LAT) < 1e-6  # Mercator
    c = np.full((1, 2, 3), 200, np.float32)
    out = darken(c, np.array([[255, 0]], np.float32), 0.55)
    assert np.allclose(out[0, 0], 110) and np.allclose(out[0, 1], 200)  # full mask x0.55, no mask unchanged


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--bmng", required=True)
    ap.add_argument("--countries", required=True)
    ap.add_argument("--shade", required=True)
    ap.add_argument("--out", required=True)
    ap.add_argument("--maxz", type=int, default=6)
    ap.add_argument("--dark-factor", type=float, default=0.55, help="colour factor on Antarctica and Greenland")
    ap.add_argument("--dark-blur", type=float, default=20, help="mask blur in source px (21600 px = 360 deg)")
    ap.add_argument("--seam-base", type=float, default=1.4, help="hillshade gain = base ** (6 - z), max 4")
    a = ap.parse_args()
    if not 0 <= a.dark_factor <= 1:
        ap.error("--dark-factor must be 0..1")
    if not 0 <= a.maxz <= 6:
        ap.error("--maxz must be 0..6 (the hillshade is a zoom 6 world)")
    self_check()

    color = Image.open(a.bmng).convert("RGB")
    shade = Image.open(a.shade).convert("L")  # Mercator already, world at zoom 6
    w, h = color.size
    land = mask(a.countries, w, h, 1.2)  # soft coast, no jaggies
    dark = mask(a.countries, w, h, a.dark_blur, DARK_CODES)
    flat = 180  # hillshade.FLAT

    tiles = {}
    for z in range(0, a.maxz + 1):
        n = 1 << z
        hs = np.asarray(shade.resize((TILE * n,) * 2, Image.LANCZOS), np.float32)
        gain = min(a.seam_base ** (6 - z), 4.0)  # downscaling averages light and shadow: boost it back
        for ty in range(n):
            c = grade(band(color, z, ty, h))
            al = band(land, z, ty, h)
            v = flat + (hs[ty * TILE:(ty + 1) * TILE] - flat) * gain
            # Bake the hillshade into the colour: darken shadows, lighten lit slopes.
            # A separate shade overlay was 134 MB at z6 (alpha detail does not compress).
            sh = np.clip((flat - v) / flat * 1.6, 0, 1)[..., None]
            li = np.clip((v - flat) / (255 - flat) * 1.2, 0, 1)[..., None]
            c = c * (1 - sh * SHADOW) + (255 - c) * li * HIGHLIGHT
            c = darken(c, band(dark, z, ty, h), a.dark_factor)  # after the shade: the factor is exact
            for tx in range(n):
                sl = slice(tx * TILE, (tx + 1) * TILE)
                alpha = al[:, sl]
                if alpha.max() < 2:
                    continue  # open ocean: no tile, the style background shows the water
                tiles[zxy_to_tileid(z, tx, ty)] = webp(np.dstack([c[:, sl], alpha]), 72)
        print("zoom", z, "tiles", len(tiles))

    with open(a.out, "wb") as f:
        wr = Writer(f)
        for tid in sorted(tiles):
            wr.write_tile(tid, tiles[tid])
        wr.finalize(
            {
                "tile_type": TileType.WEBP,
                "tile_compression": Compression.NONE,
                "min_zoom": 0,
                "max_zoom": a.maxz,
                "min_lon_e7": -1800000000,
                "min_lat_e7": int(-MAX_LAT * 1e7),
                "max_lon_e7": 1800000000,
                "max_lat_e7": int(MAX_LAT * 1e7),
                "center_zoom": 0,
                "center_lon_e7": 0,
                "center_lat_e7": 0,
            },
            {
                "attribution": "NASA Earth Observatory (Blue Marble NG); Mapterhorn, Copernicus GLO-30; Natural Earth",
                "name": "green-moss",
            },
        )
    print(a.out)


if __name__ == "__main__":
    main()
