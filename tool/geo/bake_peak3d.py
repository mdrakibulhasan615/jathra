# T-041 3D hero baker. Run from anywhere: python -I tool/geo/bake_peak3d.py <QID> --half-km N [--scene id] [--max-scenes 8]
#   Commands per peak (box, grid, texture, scene): assets/peaks3d/SOURCES.md
# In: Copernicus GLO-30 COG (AWS S3), Sentinel-2 L2A TCI COG (earth-search STAC). Downloads are untrusted data and
# are cached in tool/geo/raw/peaks3d/ (git-ignored). Out: assets/peaks3d/<QID>.{bin,webp,json}. Needs numpy + Pillow.
# After a bake: LOOK at the webp (snow and cloud have the same cloud-cover numbers), check the Sentinel year in
# lib/app/settings/credits_sheet.dart.
import argparse, io, json, math, os, re, struct, urllib.request, zlib
import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
RAW = os.path.join(ROOT, 'tool', 'geo', 'raw', 'peaks3d')
OUT = os.path.join(ROOT, 'assets', 'peaks3d')
GRID, TEX = 128, 512
STAC = 'https://earth-search.aws.element84.com/v1/search'
TCI_HOST = 'https://sentinel-cogs.s3.us-west-2.amazonaws.com/'
MAX_DOWNLOAD = 100 * 1024 * 1024  # per run
downloaded = 0

# Camps and route (south col route), hand-entered and APPROXIMATE: (label or None, altitude m, lat, lon), bottom to top.
# Labelled points become markers; all points form the route line. The bake checks each altitude against the DEM.
ROUTES = {
    'Q513': [
        ('Base Camp', 5364, 28.0043, 86.8571),
        (None, 5600, 27.9985, 86.8660),   # Khumbu Icefall
        (None, 5850, 27.9965, 86.8750),
        ('Camp 1', 6065, 27.9890, 86.8800),
        (None, 6270, 27.9815, 86.8900),   # Western Cwm floor
        ('Camp 2', 6400, 27.9815, 86.9000),
        (None, 6750, 27.9735, 86.9145),   # foot of the Lhotse Face
        ('Camp 3', 7200, 27.9700, 86.9200),
        (None, 7600, 27.9715, 86.9255),   # Geneva Spur
        ('South Col', 7950, 27.9735, 86.9298),
        (None, 8420, 27.9830, 86.9275),   # Balcony
        (None, 8700, 27.9863, 86.9255),   # South Summit
        ('Summit', 8849, 27.98806, 86.9250),
    ],
}

TAGS = {'Base Camp': 'BC', 'Camp 1': 'C1', 'Camp 2': 'C2', 'Camp 3': 'C3', 'South Col': 'C4'}  # short text on the model

def fetch(req, limit):
    global downloaded
    with urllib.request.urlopen(req, timeout=120) as res:
        if req.has_header('Range') and res.status != 206:
            raise SystemExit('server ignored the Range header: ' + req.full_url)
        data = res.read(limit + 1)
    downloaded += len(data)
    if len(data) > limit or downloaded > MAX_DOWNLOAD:
        raise SystemExit('download limit hit: ' + req.full_url)
    return data

def get(url, first, last, cache=None):
    if cache and os.path.exists(cache):
        with open(cache, 'rb') as f:
            return f.read()
    req = urllib.request.Request(url, headers={'User-Agent': 'peak3d-baker', 'Range': 'bytes=%d-%d' % (first, last)})
    data = fetch(req, last - first + 1)
    if cache:
        with open(cache + '.part', 'wb') as f:
            f.write(data)
        os.replace(cache + '.part', cache)
    return data

TYPES = {1: 'B', 2: 'c', 3: 'H', 4: 'I', 5: 'II', 7: 'B', 12: 'd', 16: 'Q'}

def read_ifd(url, cache):  # first IFD (full resolution) of a little-endian classic TIFF
    head = get(url, 0, 65535, cache)
    assert head[:4] == b'II*\x00', 'only little-endian classic TIFF'
    off = struct.unpack('<I', head[4:8])[0]
    n = struct.unpack('<H', head[off:off + 2])[0]
    tags = {}
    for i in range(n):
        tag, typ, cnt, val = struct.unpack('<HHI4s', head[off + 2 + i * 12: off + 14 + i * 12])
        fmt = TYPES[typ]
        size = struct.calcsize('<' + fmt) * cnt
        raw = val
        if size > 4:
            vo = struct.unpack('<I', val)[0]
            raw = head[vo:vo + size] if vo + size <= len(head) else get(url, vo, vo + size - 1)
        tags[tag] = struct.unpack('<' + fmt * cnt, raw[:size])
    return tags

def inflate(b, size):
    out = zlib.decompressobj().decompress(b, size)
    assert len(out) == size, 'bad tile size'
    return out

def window(url, tags, key, r0, r1, c0, c1, decode, dest):
    """Copy pixel rows r0..r1, cols c0..c1 (inclusive, image coords) of a tiled COG into dest."""
    tw, th, width = tags[322][0], tags[323][0], tags[256][0]
    assert 0 < tw <= 2048 and 0 < th <= 2048
    per_row = (width + tw - 1) // tw
    for tr in range(r0 // th, r1 // th + 1):
        for tc in range(c0 // tw, c1 // tw + 1):
            i = tr * per_row + tc
            off, cnt = tags[324][i], tags[325][i]
            tile = decode(get(url, off, off + cnt - 1, os.path.join(RAW, '%s_t%d.bin' % (key, i))), th, tw)
            ra, rb = max(r0, tr * th), min(r1 + 1, (tr + 1) * th)
            ca, cb = max(c0, tc * tw), min(c1 + 1, (tc + 1) * tw)
            dest[ra - r0:rb - r0, ca - c0:cb - c0] = tile[ra - tr * th:rb - tr * th, ca - tc * tw:cb - tc * tw]

def bilinear(m, x, y):
    xi, yi = np.floor(x).astype(int), np.floor(y).astype(int)
    fx, fy = x - xi, y - yi
    if m.ndim == 3:
        fx, fy = fx[..., None], fy[..., None]
    return (m[yi, xi] * (1 - fx) * (1 - fy) + m[yi, xi + 1] * fx * (1 - fy)
            + m[yi + 1, xi] * (1 - fx) * fy + m[yi + 1, xi + 1] * fx * fy)

# ---------- height: Copernicus GLO-30 (float32, deflate, predictor 3, 1 arc second below 50 deg latitude) ----------
def cop_decode(b, th, tw):
    a = np.frombuffer(inflate(b, th * tw * 4), np.uint8).reshape(th, tw * 4)
    a = np.cumsum(a, axis=1, dtype=np.uint8)       # undo byte differencing
    a = a.reshape(th, 4, tw).transpose(0, 2, 1)    # byte planes, MSB first
    return a.copy().view('>f4')[..., 0]

def bake_dem(s, n, w, e, size=GRID):
    lats, lons = np.linspace(n, s, size), np.linspace(w, e, size)
    x, y = np.meshgrid(lons * 3600, -lats * 3600)   # global pixel coords; centres are whole arc seconds
    gx0, gx1 = int(math.floor(x.min())), int(math.floor(x.max())) + 1
    gy0, gy1 = int(math.floor(y.min())), int(math.floor(y.max())) + 1
    big = np.full((gy1 - gy0 + 1, gx1 - gx0 + 1), np.nan, np.float32)
    for lat in range(math.floor(s), math.floor(n + 1 / 3600) + 1):
        for lon in range(math.floor(w - 1 / 3600), math.floor(e + 1 / 3600) + 1):
            ns, ew = '%s%02d' % ('N' if lat >= 0 else 'S', abs(lat)), '%s%03d' % ('E' if lon >= 0 else 'W', abs(lon))
            # Tile (lat, lon) holds global cols lon*3600 .. +3599, rows -(lat+1)*3600 .. +3599.
            left, top = lon * 3600, -(lat + 1) * 3600
            c0, c1 = max(gx0, left), min(gx1, left + 3599)
            r0, r1 = max(gy0, top), min(gy1, top + 3599)
            if c0 > c1 or r0 > r1:
                continue
            name = 'Copernicus_DSM_COG_10_%s_00_%s_00_DEM' % (ns, ew)
            url = 'https://copernicus-dem-30m.s3.amazonaws.com/%s/%s.tif' % (name, name)
            key = 'cop30' if (ns, ew) == ('N06', 'E116') else 'cop30_' + ns + ew  # first name: prototype cache
            t = read_ifd(url, os.path.join(RAW, key + '_head.bin'))
            assert t[259][0] == 8 and t[317][0] == 3 and t[339][0] == 3 and t[256][0] == 3600, 'unexpected COG layout'
            assert abs(t[33922][3] - lon) < 1e-3 and abs(t[33922][4] - lat - 1) < 1e-3, 'unexpected tile origin'
            window(url, t, key, r0 - top, r1 - top, c0 - left, c1 - left, cop_decode,
                   big[r0 - gy0:r1 - gy0 + 1, c0 - gx0:c1 - gx0 + 1])
    assert np.isfinite(big).all() and big.min() > -500, 'DEM does not cover the box'
    return bilinear(big, x - gx0, y - gy0), float(big.max())

# ---------- texture: Sentinel-2 L2A true colour ----------
def utm(lat, lon, zone):  # WGS84 -> UTM north (Snyder), metres
    a, f, k0 = 6378137.0, 1 / 298.257223563, 0.9996
    e2 = f * (2 - f)
    ep2 = e2 / (1 - e2)
    phi, lam = math.radians(lat), math.radians(lon)
    lam0 = math.radians((zone - 1) * 6 - 180 + 3)
    nn = a / math.sqrt(1 - e2 * math.sin(phi) ** 2)
    t, c = math.tan(phi) ** 2, ep2 * math.cos(phi) ** 2
    q = math.cos(phi) * (lam - lam0)
    m = a * ((1 - e2 / 4 - 3 * e2 ** 2 / 64 - 5 * e2 ** 3 / 256) * phi
             - (3 * e2 / 8 + 3 * e2 ** 2 / 32 + 45 * e2 ** 3 / 1024) * math.sin(2 * phi)
             + (15 * e2 ** 2 / 256 + 45 * e2 ** 3 / 1024) * math.sin(4 * phi)
             - (35 * e2 ** 3 / 3072) * math.sin(6 * phi))
    x = k0 * nn * (q + (1 - t + c) * q ** 3 / 6 + (5 - 18 * t + t * t + 72 * c - 58 * ep2) * q ** 5 / 120) + 500000
    y = k0 * (m + nn * math.tan(phi) * (q * q / 2 + (5 - t + 9 * c + 4 * c * c) * q ** 4 / 24
                                       + (61 - 58 * t + t * t + 600 * c - 330 * ep2) * q ** 6 / 720))
    return x, y

def tci_window(item_id, url, s, n, w, e, zone, size):
    """Float image (size x size x samples) over the box, or None when the scene tile does not hold the whole box."""
    t = read_ifd(url, os.path.join(RAW, item_id + '_head.bin'))
    spp, wide = t.get(277, (1,))[0], t[258][0] // 8
    assert (spp, wide) in ((3, 1), (1, 2)), 'unexpected pixel type'
    kind = '<u%d' % wide
    comp, pred = t[259][0], t.get(317, (1,))[0]
    assert comp in (8, 32946), 'compression %d not handled' % comp
    sx, sy, ox, oy = t[33550][0], t[33550][1], t[33922][3], t[33922][4]
    # UTM is smooth: exact on a 17x17 lattice, bilinear between.
    k = 17
    cx, cy = np.zeros((k, k)), np.zeros((k, k))
    for i, la in enumerate(np.linspace(n, s, k)):
        for j, lo in enumerate(np.linspace(w, e, k)):
            x, y = utm(la, lo, zone)
            cx[i, j], cy[i, j] = (x - ox) / sx - 0.5, (oy - y) / sy - 0.5
    u = np.linspace(0, k - 1 - 1e-9, size)
    uu, vv = np.meshgrid(u, u)
    col, row = bilinear(cx, uu, vv), bilinear(cy, uu, vv)
    c0, c1 = int(math.floor(col.min())), int(math.floor(col.max())) + 1
    r0, r1 = int(math.floor(row.min())), int(math.floor(row.max())) + 1
    if c0 < 0 or r0 < 0 or c1 >= t[256][0] or r1 >= t[257][0]:
        return None

    def decode(b, th, tw):
        a = np.frombuffer(inflate(b, th * tw * spp * wide), kind).reshape(th, tw, spp)
        return np.cumsum(a, axis=1, dtype=a.dtype) if pred == 2 else a

    big = np.zeros((r1 - r0 + 1, c1 - c0 + 1, spp), kind)
    window(url, t, item_id, r0, r1, c0, c1, decode, big)
    return bilinear(big.astype(np.float32), col - c0, row - r0)

def search(s, n, w, e, zone):
    cache = os.path.join(RAW, 'stac_%d_%.4f_%.4f.json' % (zone, s, w))
    if not os.path.exists(cache):
        body = {'collections': ['sentinel-2-l2a'], 'bbox': [w, s, e, n], 'limit': 100,
                'query': {'eo:cloud_cover': {'lt': 20}},
                'sortby': [{'field': 'properties.eo:cloud_cover', 'direction': 'asc'}]}
        req = urllib.request.Request(STAC, json.dumps(body).encode(),
                                     {'Content-Type': 'application/json', 'User-Agent': 'peak3d-baker'})
        data = fetch(req, 10 * 1024 * 1024)
        with open(cache, 'wb') as f:
            f.write(data)
    with open(cache, 'rb') as f:
        found = json.load(f)['features']
    ok = []
    for f in found:
        m = re.fullmatch(r'S2[ABC]_(\d{1,2})[A-Z]{3}_\d{8}_\d_L2A', str(f.get('id')))
        href = str(f.get('assets', {}).get('visual', {}).get('href'))
        if m and int(m.group(1)) == zone and href.startswith(TCI_HOST):
            p = f['properties']
            ok.append((f['id'], href, p['datetime'][:10], float(p['eo:cloud_cover']),
                       float(p['view:sun_azimuth']), float(p['view:sun_elevation'])))
    # Dry season (Oct-Dec) first, then the scene cloud number. No pixel cloud test: snow looks like cloud.
    return sorted(ok, key=lambda x: (int(x[2][5:7]) < 10, x[3]))

def shade_snow(img, raw, heights, cell_m, sun_az, sun_el):
    """TCI clips bright snow to flat white: give those pixels relief from the DEM, lit by the scene's own sun."""
    down, east = np.gradient(heights, cell_m)   # row 0 = north, so d/dnorth = -down
    az, el = math.radians(sun_az), math.radians(sun_el)
    lit = ((-east * math.sin(az) + down * math.cos(az)) * math.cos(el) + math.sin(el)) / np.sqrt(east ** 2 + down ** 2 + 1)
    shadow = np.array([0.40, 0.44, 0.52])       # slightly cool, as snow in shade
    wrap = np.clip((lit + 0.6) / 1.5, 0, 1)     # slopes facing away from the sun keep their form
    light = shadow + (0.95 - shadow) * wrap[..., None]
    bright = np.clip((raw.min(-1) - 220) / 34, 0, 1)[..., None]  # only (nearly) clipped pixels
    return img * (1 - bright * (1 - light))

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('qid')
    ap.add_argument('--half-km', type=float, required=True)
    ap.add_argument('--scene')
    ap.add_argument('--max-scenes', type=int, default=8)
    ap.add_argument('--center', type=float, nargs=2, metavar=('LAT', 'LON'), help='box centre (default: the summit)')
    ap.add_argument('--grid', type=int, default=GRID)
    ap.add_argument('--tex', type=int, default=TEX)
    ap.add_argument('--bands', action='store_true', help='colour from raw B04/B03/B02 (TCI clips snow)')
    args = ap.parse_args()
    assert re.fullmatch(r'Q\d+', args.qid) and 1 <= args.half_km <= 10, 'bad QID or box'
    assert 2 <= args.grid <= 256 and args.tex in (512, 1024), 'bad grid or texture size'
    with open(os.path.join(ROOT, 'assets', 'geo', 'peaks.v1.json'), encoding='utf-8') as f:
        peaks = json.load(f)
    peaks = peaks['peaks'] if isinstance(peaks, dict) else peaks
    peak = next(p for p in peaks if p['id'] == 'peak:' + args.qid)
    lat, lon = args.center or (peak['lat'], peak['lon'])
    half = args.half_km * 1000
    assert 0 < lat < 50, 'only north latitudes below 50 deg are handled'
    dlat, dlon = half / 110574.0, half / (111320.0 * math.cos(math.radians(lat)))
    s, n, w, e = lat - dlat, lat + dlat, lon - dlon, lon + dlon
    zone = int((lon + 180) // 6) + 1
    os.makedirs(RAW, exist_ok=True)
    os.makedirs(OUT, exist_ok=True)

    h, cop_peak = bake_dem(s, n, w, e, args.grid)
    print('DEM grid %d..%d m, source max %d m, list %d m' % (h.min(), h.max(), cop_peak, peak['height']))
    assert abs(cop_peak - peak['height']) <= 200, 'DEM max is far from the list height'

    markers, route = [], []
    for name, metres, la, lo in ROUTES.get(args.qid, []):
        u, v = (lo - w) / (e - w) * 2 - 1, (n - la) / (n - s) * 2 - 1
        assert math.hypot(u, v) < 0.8, 'route point in the faded edge: widen or move the box'
        dem = float(bilinear(h, np.array((u + 1) / 2 * (args.grid - 1)), np.array((v + 1) / 2 * (args.grid - 1))))
        print('  %-10s list %d m, DEM %d m' % (name or '.', metres, dem))
        assert abs(dem - metres) <= 200, 'DEM height far from the camp altitude: move the point'
        route.append([round(u, 4), round(v, 4)])
        if name:
            markers.append(dict(name=name, tag=TAGS.get(name, name), m=metres, u=route[-1][0], v=route[-1][1]))

    scenes = search(s, n, w, e, zone)
    if args.scene:
        scenes = [x for x in scenes if x[0] == args.scene]
    img, size = None, max(args.tex, TEX * 2)
    if args.tex == 1024:
        size = 1024  # about the 10 m source resolution
    for item_id, url, date, cloud, sun_az, sun_el in scenes[:args.max_scenes]:
        if args.bands:  # band files sit next to TCI.tif
            parts = [tci_window(item_id + '_' + bd, url.rsplit('/', 1)[0] + '/' + bd + '.tif', s, n, w, e, zone, size)
                     for bd in ('B04', 'B03', 'B02')]
            got = None if any(p is None for p in parts) else np.concatenate(parts, -1)
        else:
            got = tci_window(item_id, url, s, n, w, e, zone, size)
        nodata = 1.0 if got is None else float((got.max(-1) < 1).mean())
        print('%s %s cloud %.2f%% nodata %.3f' % (item_id, date, cloud, nodata))
        if nodata < 0.01:
            img = got
            break
    assert img is not None, 'no usable scene'

    if args.bands:
        # One black and white point for all bands (keeps the colour); gamma lifts rock, snow keeps its relief.
        lo, hi = np.percentile(img, 0.5), np.percentile(img, 99.7)
        img = np.clip((img - lo) / (hi - lo), 0, 1) ** 0.65 * 250
    else:
        lo, hi = np.percentile(img, 1), np.percentile(img, 99.5)
        raw, img = img, np.clip((img - lo) / (hi - lo), 0, 1) ** 0.9 * 255
        fine = bake_dem(s, n, w, e, size)[0]
        img = shade_snow(img, raw, fine, 2 * half / (size - 1), sun_az, sun_el)
    tex = np.array(Image.fromarray(img.astype(np.uint8)).resize((args.tex, args.tex), Image.LANCZOS))
    g = np.linspace(-1, 1, args.tex)
    tex[np.hypot(*np.meshgrid(g, g)) > 1.01] = 0    # never visible (edge fade ends at 0.98): saves bytes

    path = os.path.join(OUT, args.qid)
    heights = np.clip(np.round(h), 0, 65535).astype('<u2')  # row 0 = north
    with open(path + '.bin', 'wb') as f:
        f.write(heights.tobytes())
    budget = (250 if args.tex > 512 else 100) * 1024  # per peak
    for q in range(80, 30, -5):
        buf = io.BytesIO()
        Image.fromarray(tex).save(buf, 'WEBP', quality=q, method=6)
        if len(buf.getvalue()) + heights.nbytes <= budget:
            break
    assert len(buf.getvalue()) + heights.nbytes <= budget, 'over the size budget'
    with open(path + '.webp', 'wb') as f:
        f.write(buf.getvalue())
    meta = dict(grid=args.grid, sizeKm=args.half_km * 2, base=int(heights.min()) // 100 * 100, scene=item_id,
                date=date, cloud=round(cloud, 2), copPeak=round(cop_peak))
    if markers:
        meta.update(markers=markers, route=route)
    with open(path + '.json', 'w', newline='\n') as f:
        json.dump(meta, f)
    print(meta, 'webp q%d %d B, downloaded %.1f MB' % (q, len(buf.getvalue()), downloaded / 1e6))

if __name__ == '__main__':
    main()
