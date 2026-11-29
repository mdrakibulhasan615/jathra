// Imports geoBoundaries shapes into assets/geo/<ISO>_<adm>.v<build>.json.gz.
// Usage:
//   node tool/geo/fetch_adm2.mjs [ISO3=MYS] [ADM=ADM2] [TOL=0.0005]
// TOL = Douglas-Peucker tolerance in degrees. 0 keeps the full source outline
// (BRN ADM0 uses 0, so the coast edges of rough cells follow the source).
//   node tool/geo/fetch_adm2.mjs --check-licence <metadata.json>
// Output format = lib/geo/area_codec.dart (format version 1).
import { gzipSync } from 'node:zlib'
import { readFileSync, writeFileSync, mkdirSync } from 'node:fs'
import { join } from 'node:path'
import { ASSETS, die, download, parseJson, recordSource, sha256, today } from './common.mjs'

let TOLERANCE = 0.0005 // degrees, about 55 m (Douglas-Peucker); argv[2] sets it
const DECIMALS = 5 // about 1 m

/** True for CC BY 4.0, CC BY 3.0 (developer OK, T-004) or public domain. No NC/ND/SA. */
function licenceOk(text) {
  const t = String(text ?? '')
  if (/non-?commercial|no-?deriv|share-?alike|\bBY-(NC|ND|SA)\b/i.test(t)) return false
  return /\b(CC BY [34]\.0|Creative Commons Attribution [34]\.0)/i.test(t) || /^public domain$/i.test(t.trim())
}

const licenceUrl = (t) => {
  const v = /Attribution ([34])\.0|CC BY ([34])\.0/i.exec(t ?? '')
  return v ? ` (https://creativecommons.org/licenses/by/${v[1] ?? v[2]}.0/)` : ''
}

function checkLicence(meta, what) {
  if (!licenceOk(meta.boundaryLicense)) {
    die(`licence not accepted for ${what}: "${meta.boundaryLicense}" (need CC BY 4.0, CC BY 3.0 or Public Domain)`)
  }
}

// --- geometry ---------------------------------------------------------

const ringArea = (r) => {
  let s = 0
  for (let i = 0, j = r.length - 1; i < r.length; j = i++) s += r[j][0] * r[i][1] - r[i][0] * r[j][1]
  return s / 2
}

function centroid(r) {
  let a = 0, cx = 0, cy = 0
  for (let i = 0, j = r.length - 1; i < r.length; j = i++) {
    const f = r[j][0] * r[i][1] - r[i][0] * r[j][1]
    a += f; cx += (r[j][0] + r[i][0]) * f; cy += (r[j][1] + r[i][1]) * f
  }
  return [cx / (3 * a), cy / (3 * a)]
}

function segDist(p, a, b) {
  const dx = b[0] - a[0], dy = b[1] - a[1]
  const l = dx * dx + dy * dy
  const t = l ? Math.max(0, Math.min(1, ((p[0] - a[0]) * dx + (p[1] - a[1]) * dy) / l)) : 0
  return Math.hypot(p[0] - a[0] - t * dx, p[1] - a[1] - t * dy)
}

function dp(pts, tol) {
  const keep = new Uint8Array(pts.length); keep[0] = keep[pts.length - 1] = 1
  const stack = [[0, pts.length - 1]]
  while (stack.length) {
    const [s, e] = stack.pop()
    let max = 0, idx = -1
    for (let i = s + 1; i < e; i++) { const d = segDist(pts[i], pts[s], pts[e]); if (d > max) { max = d; idx = i } }
    if (max > tol) { keep[idx] = 1; stack.push([s, idx], [idx, e]) }
  }
  return pts.filter((_, i) => keep[i])
}

const round = (v) => Number(v.toFixed(DECIMALS))

/** Closed GeoJSON ring -> open, simplified, rounded flat array, or null if degenerate. */
function simplifyRing(ring) {
  if (!Array.isArray(ring) || ring.length < 4) return null
  if (!ring.every((p) => Array.isArray(p) && Number.isFinite(p[0]) && Number.isFinite(p[1]))) die('bad coordinate')
  // Split the closed ring at its farthest point so DP keeps two anchors.
  const open = ring.slice(0, -1)
  let far = 1, max = -1
  for (let i = 1; i < open.length; i++) { const d = Math.hypot(open[i][0] - open[0][0], open[i][1] - open[0][1]); if (d > max) { max = d; far = i } }
  const a = dp(open.slice(0, far + 1), TOLERANCE)
  const b = dp([...open.slice(far), open[0]], TOLERANCE)
  const pts = [...a, ...b.slice(1, -1)].map(([x, y]) => [round(x), round(y)])
  if (pts.length < 3 || Math.abs(ringArea(pts)) < 1e-10) return null
  return pts.flat()
}

// Same hash as areaId() in lib/geo/area_id.dart. IDs never use index or source shapeID:
// geoBoundaries shapeIDs carry build digits, so they change between releases.
function fnv1a(str) {
  let h = 0x811c9dc5
  for (const b of Buffer.from(str, 'utf8')) h = Math.imul(h ^ b, 0x01000193) >>> 0
  return h.toString(16).padStart(8, '0')
}
const areaId = (iso, name, [x, y]) => `${iso}-H-${fnv1a(`${iso}|${name}|${x.toFixed(3)}|${y.toFixed(3)}`)}`

function buildAreas(gj, iso, stats) {
  if (gj?.type !== 'FeatureCollection' || !Array.isArray(gj.features)) die('not a FeatureCollection')
  const ids = new Set()
  return gj.features.map((f) => {
    const g = f?.geometry
    const name = String(f?.properties?.shapeName ?? '').trim()
    if (!name) die('feature with no shapeName')
    const polys = g?.type === 'Polygon' ? [g.coordinates] : g?.type === 'MultiPolygon' ? g.coordinates : die(`bad geometry for ${name}`)
    // ID from the largest raw outer ring, before simplify.
    const big = polys.map((p) => p[0]).reduce((m, r) => (Math.abs(ringArea(r)) > Math.abs(ringArea(m)) ? r : m))
    const id = areaId(iso, name, centroid(big.slice(0, -1)))
    if (ids.has(id)) die(`duplicate area ID ${id} (${name})`)
    ids.add(id)
    const out = []
    for (const p of polys) {
      const outer = simplifyRing(p[0])
      if (!outer) { stats.droppedRings++; continue }
      const holes = p.slice(1).map(simplifyRing)
      stats.droppedRings += holes.filter((h) => !h).length
      out.push([outer, ...holes.filter(Boolean)])
      stats.vertices += out.at(-1).reduce((s, r) => s + r.length / 2, 0)
    }
    if (!out.length) die(`all rings dropped for ${name}`)
    return { id, name, polygons: out }
  }).sort((a, b) => a.id.localeCompare(b.id))
}

// --- main ---------------------------------------------------------------

async function main(argv) {
  if (argv[0] === '--check-licence') {
    if (!argv[1]) die('usage: --check-licence <file>')
    const meta = parseJson(readFileSync(argv[1]), argv[1])
    checkLicence(meta, argv[1])
    console.log(`licence ok: ${meta.boundaryLicense}`)
    return
  }
  const iso = (argv[0] ?? 'MYS').toUpperCase(), adm = (argv[1] ?? 'ADM2').toUpperCase()
  if (!/^[A-Z]{3}$/.test(iso) || !/^ADM[0-5]$/.test(adm)) die('usage: [ISO3] [ADM0..ADM5] [TOL]')
  if (argv[2] !== undefined) {
    TOLERANCE = Number(argv[2])
    if (!Number.isFinite(TOLERANCE) || TOLERANCE < 0 || TOLERANCE > 0.1) die('TOL must be 0..0.1 degrees')
  }

  const api = `https://www.geoboundaries.org/api/current/gbOpen/${iso}/${adm}/`
  const metaDl = await download(api, `${iso}_${adm}.meta.json`)
  const meta = parseJson(metaDl.buf, 'API reply')
  checkLicence(meta, `${iso} ${adm}`) // before the big download

  // Parse as UTC: a local-time parse shifts the date by one day.
  const build = new Date(`${meta.buildDate} 00:00 UTC`)
  if (Number.isNaN(build.getTime())) die(`bad buildDate: ${meta.buildDate}`)
  const ver = build.toISOString().slice(0, 10).replaceAll('-', '')
  const gjDl = await download(meta.gjDownloadURL, `${iso}_${adm}.geojson`)
  const stats = { droppedRings: 0, vertices: 0 }
  const gj = parseJson(gjDl.buf, 'GeoJSON')
  const areas = buildAreas(gj, iso, stats)

  const out = {
    version: 1,
    source: 'geoBoundaries',
    dataVersion: ver,
    licence: meta.boundaryLicense,
    legacy_ids: {}, // fill by hand when an ID changes (CITY-08)
    areas,
  }
  const gz = gzipSync(Buffer.from(JSON.stringify(out)), { level: 9 })
  const file = `${iso}_${adm.toLowerCase()}.v${ver}.json.gz`
  mkdirSync(ASSETS, { recursive: true })
  writeFileSync(join(ASSETS, file), gz)
  recordSource(file, {
    url: api,
    downloadUrl: meta.gjDownloadURL,
    buildDate: meta.buildDate,
    licence: meta.boundaryLicense,
    licenceSource: meta.licenseSource ?? '',
    upstreamSource: meta.boundarySource ?? '',
    fetchDate: today(),
    simplifyTolerance: TOLERANCE,
    featureCount: gj.features.length,
    admUnitCount: Number(meta.admUnitCount), // API metadata; can differ from the file
    sha256: gjDl.sha256,
    assetSha256: sha256(gz),
    credit: `Boundaries: geoBoundaries (www.geoboundaries.org), ${meta.boundarySource ?? ''}. ${meta.boundaryLicense}${licenceUrl(meta.boundaryLicense)}.`,
  })
  console.log(`${file}: ${areas.length} areas, ${stats.vertices} vertices, ${stats.droppedRings} rings dropped, ${gz.length} bytes`)
}

main(process.argv.slice(2)).catch((e) => die(e.stack ?? String(e)))
