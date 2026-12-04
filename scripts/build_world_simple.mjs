// Builds assets/geo/world_simple.v1.json for the share image (T-021) from Natural Earth 50m.
// Run: node scripts/build_world_simple.mjs   (offline, no packages, deterministic)
// Output: {"v":1,"scale":10,"shapes":{"AFG":[[x,y,...],...]}}; x = lon*10, y = lat*10 (ints).
import { readFileSync, writeFileSync } from 'node:fs';
import { createHash } from 'node:crypto';

const SRC = 'assets/m0/ne_50m_admin_0_countries.geojson';
const COUNTRIES = 'assets/geo/countries.v1.json';
const OUT = 'assets/geo/world_simple.v1.json';
const TOL = 0.1; // degrees. 0.05 = 248 KB, 0.1 = 151 KB, 0.2 = 83 KB (T-021 plan).
const SCALE = 10;

function fail(msg) {
  console.error(`build_world_simple: ${msg}`);
  process.exit(1);
}

// Copy of iso3Of in scripts/build_countries.mjs (same rule as lib/app/map/country_layer.dart).
function iso3Of(p) {
  for (const k of ['ISO_A3', 'ADM0_A3']) {
    const v = p[k];
    if (typeof v === 'string' && v.length === 3 && v !== '-99') return v;
  }
  return null;
}

// Douglas-Peucker on [[lon, lat], ...]; keeps the first and the last point. Iterative (no deep recursion).
function simplify(pts, tol) {
  if (pts.length < 3) return pts;
  const keep = new Uint8Array(pts.length);
  keep[0] = keep[pts.length - 1] = 1;
  const stack = [[0, pts.length - 1]];
  const tol2 = tol * tol;
  while (stack.length) {
    const [a, b] = stack.pop();
    const [ax, ay] = pts[a];
    const [bx, by] = pts[b];
    const dx = bx - ax;
    const dy = by - ay;
    const len2 = dx * dx + dy * dy;
    let best = -1;
    let bestD = tol2;
    for (let i = a + 1; i < b; i++) {
      const [px, py] = pts[i];
      let d;
      if (len2 === 0) {
        d = (px - ax) ** 2 + (py - ay) ** 2;
      } else {
        const t = Math.max(0, Math.min(1, ((px - ax) * dx + (py - ay) * dy) / len2));
        d = (px - ax - t * dx) ** 2 + (py - ay - t * dy) ** 2;
      }
      if (d > bestD) {
        bestD = d;
        best = i;
      }
    }
    if (best >= 0) {
      keep[best] = 1;
      stack.push([a, best], [best, b]);
    }
  }
  return pts.filter((_, i) => keep[i]);
}

function ringToInts(ring) {
  const out = [];
  for (const [lon, lat] of simplify(ring, TOL)) {
    const x = Math.round(lon * SCALE);
    const y = Math.round(lat * SCALE);
    const n = out.length;
    if (n && out[n - 2] === x && out[n - 1] === y) continue; // equal neighbour
    out.push(x, y);
  }
  // Drop the closing point: the painter closes each ring.
  if (out.length >= 4 && out[0] === out[out.length - 2] && out[1] === out[out.length - 1]) out.length -= 2;
  return out.length >= 6 ? out : null; // < 3 points: no area
}

const ne = JSON.parse(readFileSync(SRC, 'utf8'));
const shapes = new Map();
for (const f of ne.features) {
  const id = iso3Of(f.properties);
  if (!id || id === 'ATA') continue;
  if (shapes.has(id)) fail(`duplicate id ${id}`);
  const g = f.geometry;
  const polys = g.type === 'Polygon' ? [g.coordinates] : g.type === 'MultiPolygon' ? g.coordinates : fail(`${id}: geometry ${g.type}`);
  const rings = [];
  for (const poly of polys) for (const ring of poly) {
    const r = ringToInts(ring);
    if (r) rings.push(r);
  }
  shapes.set(id, rings);
}

// Every country of the app list except ATA needs a key. Microstates can simplify to [] (not drawn).
const rows = JSON.parse(readFileSync(COUNTRIES, 'utf8'));
const missing = rows.map((r) => r.iso3).filter((c) => c !== 'ATA' && !shapes.has(c));
if (missing.length) fail(`no shape for: ${missing.join(' ')}`);

for (const [id, rings] of shapes) for (const r of rings) {
  for (let i = 0; i < r.length; i += 2) {
    const j = (i + 2) % r.length; // closing segment too
    if (Math.abs(r[j] - r[i]) > 1800) fail(`${id}: segment crosses 180° (|dx| > 1800)`);
  }
}

const lines = [...shapes.keys()].sort().map((id) => `${JSON.stringify(id)}:${JSON.stringify(shapes.get(id))}`);
const text = `{"v":1,"scale":${SCALE},"shapes":{\n${lines.join(',\n')}\n}}\n`;
const kb = Buffer.byteLength(text) / 1024;
if (kb < 80 || kb > 250) fail(`size ${kb.toFixed(1)} KB is out of 80-250 KB`);
writeFileSync(OUT, text);
const empty = lines.length - [...shapes.values()].filter((r) => r.length).length;
console.log(`${shapes.size} shapes (${empty} empty), ${kb.toFixed(1)} KB, sha256 ${createHash('sha256').update(text).digest('hex')}`);
