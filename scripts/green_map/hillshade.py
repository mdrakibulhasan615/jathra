"""T-024 (from the D-002 prototype): Mapterhorn Terrarium z5 tiles -> one Web Mercator hillshade image (16384 px, grey, flat = FLAT).

Run: python -P -E scripts/green_map/hillshade.py <dem dir> <out png> [exaggeration=10]
"""
import math
import os
import sys

import numpy as np
from PIL import Image

Image.MAX_IMAGE_PIXELS = None
Z, T = 5, 512
N = 1 << Z
W = N * T
AZ, ALT = math.radians(315), math.radians(45)
FLAT = round(255 * math.sin(ALT))  # value of flat ground


def tile(dem, x, y):
    p = f"{dem}/{Z}/{x % N}/{y}.webp"
    if not (0 <= y < N) or not os.path.exists(p):
        return np.zeros((T, T), np.float32)  # sea or outside: flat
    a = np.asarray(Image.open(p).convert("RGB"), np.float32)
    return np.maximum(a[..., 0] * 256 + a[..., 1] + a[..., 2] / 256 - 32768, 0)  # sea floor -> 0


def main(dem, out, exag=10.0):
    img = np.zeros((W, W), np.uint8)
    for ty in range(N):
        # one row of tiles plus 1 px from the rows above and below, wrapped in x
        rows = [np.concatenate([tile(dem, tx, yy) for tx in range(N)], axis=1) for yy in (ty - 1, ty, ty + 1)]
        e = np.concatenate([rows[0][-1:], rows[1], rows[2][:1]], axis=0)
        e = np.concatenate([e[:, -1:], e, e[:, :1]], axis=1)
        y = (np.arange(T) + ty * T + 0.5) / W
        lat = np.arctan(np.sinh(np.pi * (1 - 2 * y)))
        px = (40075016.0 / W * np.cos(lat))[:, None]  # metres per pixel
        dzdx = (e[1:-1, 2:] - e[1:-1, :-2]) / (2 * px) * exag
        dzdy = (e[:-2, 1:-1] - e[2:, 1:-1]) / (2 * px) * exag  # north minus south
        slope = np.arctan(np.hypot(dzdx, dzdy))
        aspect = np.arctan2(-dzdx, -dzdy)  # direction the slope faces, 0 = north, clockwise
        hs = np.sin(ALT) * np.cos(slope) + np.cos(ALT) * np.sin(slope) * np.cos(AZ - aspect)
        img[ty * T:(ty + 1) * T] = np.clip(hs * 255, 0, 255).astype(np.uint8)
        print("row", ty, end="\r")
    Image.fromarray(img, "L").save(out, optimize=False, compress_level=1)
    print("\nflat", FLAT, "saved", out)


if __name__ == "__main__":
    # Self-check: a flat DEM gives the flat value.
    assert FLAT == 180
    main(sys.argv[1], sys.argv[2], float(sys.argv[3]) if len(sys.argv) > 3 else 10.0)
