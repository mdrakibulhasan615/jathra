# Prototype baker for D-012. Run: python -I tools/bake.py  (from proto/3d)
# Downloads go to raw/ (untrusted). Outputs: kinabalu_dem.png (Terrarium RGB crop), kinabalu_s2.jpg, meta.json
import io, json, math, os, struct, sys, urllib.request, zlib
import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RAW = os.path.join(HERE, 'raw')
LAT, LON, HALF_M = 6.0753, 116.5586, 3500.0   # Low's Peak, 7 km square
Z, GRID, TEX = 13, 256, 1024
dlat = HALF_M / 110574.0
dlon = HALF_M / (111320.0 * math.cos(math.radians(LAT)))
S, N, W, E = LAT - dlat, LAT + dlat, LON - dlon, LON + dlon

def get(url, rng=None, cache=None):
    if cache and os.path.exists(cache):
        return open(cache, 'rb').read()
    req = urllib.request.Request(url, headers={'User-Agent': 'proto-baker'})
    if rng: req.add_header('Range', 'bytes=%d-%d' % rng)
    data = urllib.request.urlopen(req, timeout=60).read()
    if cache: open(cache, 'wb').write(data)
    return data

# ---------- A: terrain (Terrarium, web mercator) ----------
def merc(lat, lon, z):
    n = 2 ** z * 256
    x = (lon + 180) / 360 * n
    y = (1 - math.asinh(math.tan(math.radians(lat))) / math.pi) / 2 * n
    return x, y

def bake_dem():
    x0, y0 = merc(N, W, Z); x1, y1 = merc(S, E, Z)
    tx0, ty0, tx1, ty1 = int(x0 // 256), int(y0 // 256), int(x1 // 256), int(y1 // 256)
    mosaic = np.zeros(((ty1 - ty0 + 1) * 256, (tx1 - tx0 + 1) * 256), np.float32)
    for ty in range(ty0, ty1 + 1):
        for tx in range(tx0, tx1 + 1):
            url = 'https://s3.amazonaws.com/elevation-tiles-prod/terrarium/%d/%d/%d.png' % (Z, tx, ty)
            b = get(url, cache=os.path.join(RAW, 'terr_%d_%d_%d.png' % (Z, tx, ty)))
            im = np.asarray(Image.open(io.BytesIO(b)).convert('RGB'), np.float32)
            h = im[..., 0] * 256 + im[..., 1] + im[..., 2] / 256 - 32768
            mosaic[(ty - ty0) * 256:(ty - ty0 + 1) * 256, (tx - tx0) * 256:(tx - tx0 + 1) * 256] = h
    # bilinear resample to GRID x GRID; rows evenly in latitude (small area, mercator ~ linear)
    lats = np.linspace(N, S, GRID); lons = np.linspace(W, E, GRID)
    px = np.array([merc(LAT, lo, Z)[0] for lo in lons]) - tx0 * 256 - 0.5
    py = np.array([merc(la, LON, Z)[1] for la in lats]) - ty0 * 256 - 0.5
    X, Y = np.meshgrid(px, py)
    xi, yi = np.floor(X).astype(int), np.floor(Y).astype(int); fx, fy = X - xi, Y - yi
    m = mosaic
    h = (m[yi, xi] * (1 - fx) * (1 - fy) + m[yi, xi + 1] * fx * (1 - fy)
         + m[yi + 1, xi] * (1 - fx) * fy + m[yi + 1, xi + 1] * fx * fy)
    v = np.round((h + 32768) * 256).astype(np.int64)   # Terrarium re-encode, 1/256 m
    rgb = np.stack([(v >> 16) & 255, (v >> 8) & 255, v & 255], -1).astype(np.uint8)
    Image.fromarray(rgb).save(os.path.join(HERE, 'kinabalu_dem_srtm.png'), optimize=True)
    return float(h.min()), float(h.max()), float(mosaic.max())

# ---------- B: Sentinel-2 TCI COG window ----------
def utm(lat, lon, zone=50):  # WGS84 -> UTM north (Snyder), metres
    a, f, k0 = 6378137.0, 1 / 298.257223563, 0.9996
    e2 = f * (2 - f); ep2 = e2 / (1 - e2)
    phi, lam = math.radians(lat), math.radians(lon)
    lam0 = math.radians((zone - 1) * 6 - 180 + 3)
    Nn = a / math.sqrt(1 - e2 * math.sin(phi) ** 2)
    T, C = math.tan(phi) ** 2, ep2 * math.cos(phi) ** 2
    A = math.cos(phi) * (lam - lam0)
    M = a * ((1 - e2 / 4 - 3 * e2 ** 2 / 64 - 5 * e2 ** 3 / 256) * phi
             - (3 * e2 / 8 + 3 * e2 ** 2 / 32 + 45 * e2 ** 3 / 1024) * math.sin(2 * phi)
             + (15 * e2 ** 2 / 256 + 45 * e2 ** 3 / 1024) * math.sin(4 * phi)
             - (35 * e2 ** 3 / 3072) * math.sin(6 * phi))
    x = k0 * Nn * (A + (1 - T + C) * A ** 3 / 6 + (5 - 18 * T + T * T + 72 * C - 58 * ep2) * A ** 5 / 120) + 500000
    y = k0 * (M + Nn * math.tan(phi) * (A * A / 2 + (5 - T + 9 * C + 4 * C * C) * A ** 4 / 24
                                       + (61 - 58 * T + T * T + 600 * C - 330 * ep2) * A ** 6 / 720))
    return x, y

TYPES = {1: 'B', 2: 'c', 3: 'H', 4: 'I', 5: 'II', 7: 'B', 12: 'd', 16: 'Q'}

def read_ifd(url, cache):
    head = get(url, (0, 65535), cache)
    assert head[:4] == b'II*\x00', 'only little-endian classic TIFF'
    off = struct.unpack('<I', head[4:8])[0]
    n = struct.unpack('<H', head[off:off + 2])[0]
    tags = {}
    for i in range(n):
        tag, typ, cnt, val = struct.unpack('<HHI4s', head[off + 2 + i * 12: off + 14 + i * 12])
        fmt = TYPES[typ]; size = struct.calcsize('<' + fmt) * cnt
        raw = val if size <= 4 else None
        if raw is None:
            vo = struct.unpack('<I', val)[0]
            raw = head[vo:vo + size] if vo + size <= len(head) else get(url, (vo, vo + size - 1))
        vals = struct.unpack('<' + fmt * cnt, raw[:size])
        tags[tag] = vals
    return tags

def to_terrarium_png(h, name):
    v = np.round((h + 32768) * 256).astype(np.int64)
    rgb = np.stack([(v >> 16) & 255, (v >> 8) & 255, v & 255], -1).astype(np.uint8)
    Image.fromarray(rgb).save(os.path.join(HERE, name), optimize=True)

COP = 'https://copernicus-dem-30m.s3.amazonaws.com/Copernicus_DSM_COG_10_N06_00_E116_00_DEM/Copernicus_DSM_COG_10_N06_00_E116_00_DEM.tif'

def bake_dem_cop():  # Copernicus GLO-30 (float32, deflate, predictor 3, geographic 1/3600 deg)
    t = read_ifd(COP, os.path.join(RAW, 'cop30_head.bin'))
    assert t[259][0] == 8 and t[317][0] == 3 and t[339][0] == 3, 'unexpected COG layout'
    tw, th, W_ = t[322][0], t[323][0], t[256][0]
    sx, sy = t[33550][0], t[33550][1]; ox, oy = t[33922][3], t[33922][4]
    tpr = (W_ + tw - 1) // tw
    lats = np.linspace(N, S, GRID); lons = np.linspace(W, E, GRID)
    X, Y = np.meshgrid((lons - ox) / sx - 0.5, (oy - lats) / sy - 0.5)  # pixel-is-area centres
    c0, c1, r0, r1 = int(X.min()) // tw, int(X.max() + 1) // tw, int(Y.min()) // th, int(Y.max() + 1) // th
    big = np.zeros(((r1 - r0 + 1) * th, (c1 - c0 + 1) * tw), np.float32)
    for r in range(r0, r1 + 1):
        for c in range(c0, c1 + 1):
            i = r * tpr + c
            b = get(COP, (t[324][i], t[324][i] + t[325][i] - 1), os.path.join(RAW, 'cop30_t%d.bin' % i))
            a = np.frombuffer(zlib.decompress(b), np.uint8).reshape(th, tw * 4)
            a = np.cumsum(a, axis=1, dtype=np.uint8)            # undo byte differencing
            a = a.reshape(th, 4, tw).transpose(0, 2, 1)          # byte planes, MSB first
            big[(r - r0) * th:(r - r0 + 1) * th, (c - c0) * tw:(c - c0 + 1) * tw] = a.copy().view('>f4')[..., 0]
    X -= c0 * tw; Y -= r0 * th
    xi, yi = np.floor(X).astype(int), np.floor(Y).astype(int); fx, fy = X - xi, Y - yi
    m = big
    h = (m[yi, xi] * (1 - fx) * (1 - fy) + m[yi, xi + 1] * fx * (1 - fy)
         + m[yi + 1, xi] * (1 - fx) * fy + m[yi + 1, xi + 1] * fx * fy)
    assert 3900 < big.max() < 4200 and h.min() > 0, 'GLO-30 decode looks wrong'  # self-check
    to_terrarium_png(h, 'kinabalu_dem_cop.png')
    return float(h.min()), float(h.max()), float(big.max())

def tci_window(item_id, url):
    t = read_ifd(url, os.path.join(RAW, item_id + '_head.bin'))
    comp, pred = t[259][0], t.get(317, (1,))[0]
    tw, th, W_ = t[322][0], t[323][0], t[256][0]
    offs, cnts = t[324], t[325]
    sx, sy = t[33550][0], t[33550][1]; ox, oy = t[33922][3], t[33922][4]
    assert comp in (8, 32946), 'compression %d not handled' % comp
    tpr = (W_ + tw - 1) // tw
    # pixel coords of each output texel
    # utm is smooth: evaluate exactly on a coarse 17x17 lattice, interpolate bilinearly
    k = 17; cl = np.linspace(0, TEX - 1, k)
    cx = np.zeros((k, k)); cy = np.zeros((k, k))
    for a_, la in enumerate(np.linspace(N, S, k)):
        for b_, lo in enumerate(np.linspace(W, E, k)):
            x, y = utm(la, lo); cx[a_, b_] = (x - ox) / sx; cy[a_, b_] = (oy - y) / sy
    from numpy import interp
    ii = np.arange(TEX)
    def up(c):
        r = np.array([interp(ii, cl, c[a_]) for a_ in range(k)])
        return np.array([interp(ii, cl, r[:, j]) for j in range(TEX)]).T
    col, row = up(cx), up(cy)
    c0, c1, r0, r1 = int(col.min()) // tw, int(col.max()) // tw, int(row.min()) // th, int(row.max()) // th
    tiles = {}
    for r in range(r0, r1 + 1):
        for c in range(c0, c1 + 1):
            idx = r * tpr + c
            b = get(url, (offs[idx], offs[idx] + cnts[idx] - 1), os.path.join(RAW, '%s_t%d.bin' % (item_id, idx)))
            a = np.frombuffer(zlib.decompress(b), np.uint8).reshape(th, tw, 3).copy()
            if pred == 2: a = np.cumsum(a, axis=1, dtype=np.uint8)
            tiles[(r, c)] = a
    big = np.zeros(((r1 - r0 + 1) * th, (c1 - c0 + 1) * tw, 3), np.uint8)
    for (r, c), a in tiles.items():
        big[(r - r0) * th:(r - r0 + 1) * th, (c - c0) * tw:(c - c0 + 1) * tw] = a
    X = col - c0 * tw - 0.5; Y = row - r0 * th - 0.5
    xi, yi = np.floor(X).astype(int), np.floor(Y).astype(int); fx, fy = (X - xi)[..., None], (Y - yi)[..., None]
    b_ = big.astype(np.float32)
    out = (b_[yi, xi] * (1 - fx) * (1 - fy) + b_[yi, xi + 1] * fx * (1 - fy)
           + b_[yi + 1, xi] * (1 - fx) * fy + b_[yi + 1, xi + 1] * fx * fy)
    return out, sx

def cloudiness(img):  # crude: share of bright, low-saturation pixels
    mx, mn = img.max(-1), img.min(-1)
    return float(((mn > 170) & (mx - mn < 40)).mean()), float((mx < 1).mean())

def main():
    os.makedirs(RAW, exist_ok=True)
    hmin, hmax, peak = bake_dem()
    print('DEM grid min/max', round(hmin), round(hmax), 'source peak', round(peak))
    cmin, cmax, cpeak = bake_dem_cop()
    print('GLO-30 grid min/max', round(cmin), round(cmax), 'source peak', round(cpeak))
    if len(sys.argv) > 1 and sys.argv[1] == 'dem': return
    stac = json.load(open(os.path.join(RAW, 'stac.json')))
    best = None
    for f in stac['features'][:int(sys.argv[1]) if len(sys.argv) > 1 else 8]:
        img, res = tci_window(f['id'], f['assets']['visual']['href'])
        cl, nod = cloudiness(img)
        print(f['id'], f['properties']['eo:cloud_cover'], 'window cloud~%.3f nodata %.3f' % (cl, nod))
        if nod < 0.01 and (best is None or cl < best[0]): best = (cl, f, img, res)
    cl, f, img, res = best
    # mild contrast stretch (TCI is flat/hazy): 1st..99.5th percentile per image
    lo, hi = np.percentile(img, 1), np.percentile(img, 99.5)
    img = np.clip((img - lo) / (hi - lo), 0, 1) ** 0.9 * 255
    Image.fromarray(img.astype(np.uint8)).save(os.path.join(HERE, 'kinabalu_s2.jpg'), quality=85)
    meta = dict(bounds=[W, S, E, N], grid=GRID, tex=TEX, scene=f['id'], date=f['properties']['datetime'][:10],
                scene_cloud=f['properties']['eo:cloud_cover'], window_cloud=cl, src_m_px=res,
                tex_m_px=2 * HALF_M / TEX, srtm_peak=peak, cop_peak=cpeak)
    json.dump(meta, open(os.path.join(HERE, 'meta.json'), 'w'), indent=1)
    print(meta)

if __name__ == '__main__':
    main()
