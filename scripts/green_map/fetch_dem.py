"""T-024 (from the D-002 prototype): fetch Mapterhorn Terrarium DEM tiles z0..MAXZ by HTTP range requests (no full download).

Run: python -P -E scripts/green_map/fetch_dem.py <out dir> [maxz=5]
Writes <out>/<z>/<x>/<y>.webp (512 px Terrarium WebP). z0-5 is about 82 MB (D-005).
Attribution: Mapterhorn; Copernicus GLO-30 (see the app credits).
"""
import functools
import os
import sys
import urllib.request
from concurrent.futures import ThreadPoolExecutor

from pmtiles.reader import Reader

URL = "https://download.mapterhorn.com/planet.pmtiles"


@functools.lru_cache(maxsize=4096)  # directories repeat for every tile
def get_bytes(offset, length):
    req = urllib.request.Request(URL, headers={"Range": f"bytes={offset}-{offset + length - 1}", "User-Agent": "green-map-build"})
    with urllib.request.urlopen(req, timeout=60) as r:
        data = r.read()
    if len(data) != length:
        raise IOError(f"short read {len(data)} != {length}")
    return data


def main(out, maxz=5):
    reader = Reader(get_bytes)
    h = reader.header()
    print("tile type", h["tile_type"], "zoom", h["min_zoom"], h["max_zoom"])
    jobs = [(z, x, y) for z in range(maxz + 1) for x in range(1 << z) for y in range(1 << z)]

    def one(zxy):
        z, x, y = zxy
        path = f"{out}/{z}/{x}/{y}.webp"
        if os.path.exists(path):
            return 0
        data = reader.get(z, x, y)
        if not data:
            return 0
        os.makedirs(os.path.dirname(path), exist_ok=True)
        tmp = path + ".part"  # a stopped run leaves only .part files, never a cut tile that a later run skips
        with open(tmp, "wb") as f:
            f.write(data)
        os.replace(tmp, path)
        return len(data)

    reader.header()  # warm the cache before threads start
    with ThreadPoolExecutor(8) as ex:
        total = sum(ex.map(one, jobs))
    print("bytes", total)


if __name__ == "__main__":
    main(sys.argv[1], int(sys.argv[2]) if len(sys.argv) > 2 else 5)
