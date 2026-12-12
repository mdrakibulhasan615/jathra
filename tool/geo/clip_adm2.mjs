// Clips geoBoundaries ADM2 districts to the Natural Earth 50m country polygon (T-004 Part C).
// The districts then tile the country exactly: no part outside, no gap, no overlap.
// Usage (after `npm install` in tool/geo):
//   node tool/geo/clip_adm2.mjs [ISO3=MYS] [VERSION=20261130] [TOL=0.0005] [MAX_KB=400] [ADM=ADM2]
// Input: tool/geo/raw/<ISO>_<ADM>.geojson if present, else the newest assets/geo/<ISO>_<adm>.v*.json.gz.
// Output: assets/geo/<ISO>_<adm>.v<VERSION>.json.gz (lib/geo/area_codec.dart format) + SOURCES.json.
import { gunzipSync, gzipSync } from 'node:zlib'
import { existsSync, readFileSync, readdirSync, unlinkSync, writeFileSync } from 'node:fs'
import { join } from 'node:path'
import { Worker, isMainThread } from 'node:worker_threads'
import pc from 'polygon-clipping'
import { overlapPairs } from './overlap.mjs'
import { ASSETS, RAW, ROOT, areaId, centroid, die, dp, excluded, recordSource, ringArea, segDist, sha256 } from './common.mjs'

const NE_FILE = 'assets/m0/ne_50m_admin_0_countries.geojson'
const ON_EDGE = 1e-9 // degrees: a gap edge closer than this to a district edge is shared

const iso = (process.argv[2] ?? 'MYS').toUpperCase()
const VERSION = process.argv[3] ?? '20261130' // shortcut: fixed build tag, bump by hand when the inputs change
const TOLERANCE = Number(process.argv[4] ?? 0.0005) // degrees, about 55 m, same as fetch_adm2.mjs
const MAX_ASSET = Number(process.argv[5] ?? 400) * 1024
const ADM = (process.argv[6] ?? 'ADM2').toUpperCase()
const adm = ADM.toLowerCase()
if (!/^[A-Z]{3}$/.test(iso) || !/^\d{8}$/.test(VERSION) || !(TOLERANCE >= 0 && TOLERANCE <= 0.1) || !(MAX_ASSET > 0) || !/^ADM[0-5]$/.test(ADM)) {
  die('usage: [ISO3] [YYYYMMDD] [TOL 0..0.1] [MAX_KB] [ADM0..ADM5]')
}

const r5 = (v) => Number(v.toFixed(5))
const r7 = (v) => Number(v.toFixed(7)) // 1e-8 deg: keeps coast points on the coast (test tolerance 1e-7)
const key = (p) => `${p[0]},${p[1]}`
const close = (r) => [...r, r[0]]
const polyArea = (p) => Math.abs(ringArea(p[0])) - p.slice(1).reduce((s, h) => s + Math.abs(ringArea(h)), 0)
const multiArea = (m) => m.reduce((s, p) => s + polyArea(p), 0)

// --- inputs ---------------------------------------------------------------

const assetRe = new RegExp(`^${iso}_${adm}\\.v(\\d+)\\.json\\.gz$`)
const file = `${iso}_${adm}.v${VERSION}.json.gz`
// A fresh fetch_adm2 output (other version) wins over an older clipped output of this VERSION.
const found = readdirSync(ASSETS).filter((f) => assetRe.test(f)).sort()
const prevFile = found.filter((f) => f !== file).at(-1) ?? found[0] ?? die(`no ${iso}_${adm} asset`)
const prev = JSON.parse(gunzipSync(readFileSync(join(ASSETS, prevFile))).toString('utf8'))
const prevIds = new Set(prev.areas.map((a) => a.id))

/** [{ id, name, polys: [[ring(open)...]] }] with ids exactly as in the previous asset. */
function loadDistricts() {
  const raw = join(RAW, `${iso}_${ADM}.geojson`)
  if (!existsSync(raw)) {
    const ring = (f) => Array.from({ length: f.length / 2 }, (_, i) => [f[2 * i], f[2 * i + 1]])
    return prev.areas.map((a) => ({ id: a.id, name: a.name, polys: a.polygons.map((p) => p.map(ring)) }))
  }
  const gj = JSON.parse(readFileSync(raw, 'utf8'))
  if (gj?.type !== 'FeatureCollection' || !Array.isArray(gj.features)) die('raw is not a FeatureCollection')
  return gj.features.filter((f) => !excluded(iso, f?.properties?.shapeName)).map((f) => {
    const g = f?.geometry
    const name = String(f?.properties?.shapeName ?? '').trim()
    const polys = g?.type === 'Polygon' ? [g.coordinates] : g?.type === 'MultiPolygon' ? g.coordinates : die(`bad geometry for ${name}`)
    // Same id rule as fetch_adm2.mjs: largest raw outer ring, before any change.
    const big = polys.map((p) => p[0]).reduce((m, r) => (Math.abs(ringArea(r)) > Math.abs(ringArea(m)) ? r : m))
    const id = areaId(iso, name, centroid(big.slice(0, -1)))
    if (!prevIds.has(id)) die(`id ${id} (${name}) is not in ${prevFile}`)
    return { id, name, polys: polys.map((p) => p.map((r) => r.slice(0, -1))) }
  }).sort((a, b) => a.id.localeCompare(b.id))
}

function loadLand() {
  const buf = readFileSync(join(ROOT, NE_FILE))
  const ne = JSON.parse(buf.toString('utf8'))
  const iso3 = (p) => ['ISO_A3', 'ADM0_A3'].map((k) => p?.[k]).find((v) => typeof v === 'string' && v.length === 3 && v !== '-99')
  const land = ne.features
    .filter((f) => iso3(f.properties) === iso)
    .flatMap((f) => (f.geometry.type === 'Polygon' ? [f.geometry.coordinates] : f.geometry.coordinates))
  if (!land.length) die(`${iso} not in ${NE_FILE}`)
  return { land, sha: sha256(buf) }
}

// --- topology-safe simplify ------------------------------------------------
// Shared borders are cut at the same nodes and each arc is simplified once,
// so both neighbours get the same line (no slivers, no overlaps).

function simplifyAll(districts) {
  const open = (r) => {
    const out = []
    for (const p of r) {
      const q = [r5(p[0]), r5(p[1])]
      if (!out.length || key(out.at(-1)) !== key(q)) out.push(q)
    }
    while (out.length > 1 && key(out[0]) === key(out.at(-1))) out.pop()
    return out
  }
  for (const d of districts) d.polys = d.polys.map((p) => p.map(open).filter((r) => r.length >= 3))
  const nb = new Map()
  for (const r of districts.flatMap((d) => d.polys.flat())) {
    r.forEach((p, i) => {
      const k = key(p), s = nb.get(k) ?? nb.set(k, new Set()).get(k)
      s.add(key(r[(i + 1) % r.length])).add(key(r[(i + r.length - 1) % r.length]))
    })
  }
  const isNode = (p) => nb.get(key(p)).size !== 2
  const cache = new Map()
  const arc = (a) => {
    const ka = key(a[0]), kb = key(a.at(-1))
    const rev = ka > kb || (ka === kb && a.length > 2 && key(a[1]) > key(a.at(-2)))
    const c = rev ? [...a].reverse() : a
    const k = c.map(key).join(';')
    const s = cache.get(k) ?? cache.set(k, dp(c, TOLERANCE)).get(k)
    return rev ? [...s].reverse() : s
  }
  const ring = (r) => {
    let start = r.findIndex(isNode)
    if (start < 0) start = r.reduce((m, p, i) => (key(p) < key(r[m]) ? i : m), 0)
    const rr = close([...r.slice(start), ...r.slice(0, start)])
    const out = []
    let from = 0
    for (let i = 1; i < rr.length; i++) {
      if (i === rr.length - 1 || isNode(rr[i])) {
        out.push(...arc(rr.slice(from, i + 1)).slice(0, -1))
        from = i
      }
    }
    return out
  }
  for (const d of districts) {
    const simple = d.polys
      .map((p) => p.map(ring).filter((r) => r.length >= 3 && Math.abs(ringArea(r)) > 1e-12))
      .filter((p) => p.length && Math.abs(ringArea(p[0])) > 1e-12)
    // A district of islets only (IDN Kepulauan Seribu) can vanish: keep its full outline then.
    d.polys = (simple.length ? simple : d.polys).map((p) => p.map(close)) // polygon-clipping input: closed rings
  }
}

// --- clip, remove overlaps, fill gaps --------------------------------------

const bboxOf = (m) => {
  const b = [Infinity, Infinity, -Infinity, -Infinity]
  for (const p of m.flat(2)) { b[0] = Math.min(b[0], p[0]); b[1] = Math.min(b[1], p[1]); b[2] = Math.max(b[2], p[0]); b[3] = Math.max(b[3], p[1]) }
  return b
}
const hits = (a, b, e = 0) => a[0] <= b[2] + e && b[0] <= a[2] + e && a[1] <= b[3] + e && b[1] <= a[3] + e

// polygon-clipping 0.15 can throw on near-equal float vertices (seen on IDN).
// Only then: retry with the inputs snapped to a 1e-7 degree grid.
const snap = (m) => (typeof m[0][0][0] === 'number' ? [m] : m).map((p) => p.map((r) => r.map(([x, y]) => [r7(x), r7(y)])))
const clip = (op, ...geoms) => {
  try {
    return pc[op](...geoms)
  } catch (e) {
    console.log(`polygon-clipping ${op} failed, retry on 1e-7 grid: ${e.message.slice(0, 80)}`)
    return pc[op](...geoms.map((g) => (g.length ? snap(g) : g)))
  }
}

// polygon-clipping 0.15 fails ("Unable to complete output ring") on one union of all
// districts. A pairwise tree of unions works and gives the same shape.
function treeUnion(ms) {
  while (ms.length > 1) {
    const next = []
    for (let i = 0; i < ms.length; i += 2) next.push(i + 1 < ms.length ? clip('union', ms[i], ms[i + 1]) : ms[i])
    ms = next
  }
  return ms[0] ?? []
}

function clipAndFill(districts, land) {
  let clippedOut = 0, overlap = 0
  // Overlaps first, on the 5-decimal grid shapes (polygon-clipping is more stable there).
  const disjoint = []
  for (const d of districts) {
    let m = clip('union', d.polys) // also cleans self-touching rings
    const bb = bboxOf(m)
    const earlier = disjoint.filter((s) => s.length && hits(bb, bboxOf(s)))
    if (earlier.length) {
      const a = multiArea(m)
      m = clip('difference', m, ...earlier) // overlap goes to the district with the lower id
      overlap += a - multiArea(m)
    }
    disjoint.push(m)
  }
  // Missed islands: a part with no overlap with the 50m land stays as it is (extra land).
  // A part that overlaps the land only partly is clipped like the rest.
  const landBoxes = land.map((p) => bboxOf([p]))
  const extras = disjoint.map(() => [])
  disjoint.forEach((m, i) => {
    disjoint[i] = m.filter((p) => {
      const bb = bboxOf([p])
      const out = !landBoxes.some((b) => hits(bb, b)) || !clip('intersection', [p], land).length
      if (out) extras[i].push(p)
      return !out
    })
  })
  // Gap = land minus all districts. Pieces join a district before the clip, so the
  // clip makes the coast exact and no overlap can appear.
  const gap = clip('difference', land, treeUnion(disjoint.filter((s) => s.length)))
  const shapes = disjoint
  const segs = shapes.map((m) => m.flat().flatMap((r) => r.slice(1).map((p, i) => [r[i], p])))
  const boxes = shapes.map((m) => (m.length ? bboxOf(m) : null))
  const cents = shapes.map((m) => (m.length ? centroid(m.map((p) => p[0]).reduce((a, b) => (Math.abs(ringArea(a)) > Math.abs(ringArea(b)) ? a : b))) : null))
  const add = shapes.map(() => [])
  let byNearest = 0
  for (const piece of gap) {
    const bb = bboxOf([piece])
    const shared = new Map()
    const cand = shapes.map((_, i) => i).filter((i) => boxes[i] && hits(bb, boxes[i], ON_EDGE))
    for (const r of piece) {
      for (let j = 1; j < r.length; j++) {
        const a = r[j - 1], b = r[j], mid = [(a[0] + b[0]) / 2, (a[1] + b[1]) / 2]
        for (const i of cand) {
          if (segs[i].some(([s, e]) => segDist(mid, s, e) < ON_EDGE)) {
            shared.set(i, (shared.get(i) ?? 0) + Math.hypot(b[0] - a[0], b[1] - a[1]))
          }
        }
      }
    }
    let best = [...shared].sort((x, y) => y[1] - x[1] || x[0] - y[0])[0]?.[0]
    if (best === undefined) {
      const c = centroid(piece[0].slice(0, -1))
      best = cents.reduce((m, q, i) => (q && (m < 0 || Math.hypot(q[0] - c[0], q[1] - c[1]) < Math.hypot(cents[m][0] - c[0], cents[m][1] - c[1])) ? i : m), -1)
      byNearest++
    }
    add[best].push([piece])
  }
  const final = shapes.map((m, i) => (m.length || add[i].length ? clip('intersection', add[i].length ? clip('union', m, ...add[i]) : m, land) : []))
  // Districts + gap cover the land with no overlap, so the rest is the part outside the land.
  clippedOut = disjoint.reduce((s, m) => s + multiArea(m), 0) + multiArea(gap) - multiArea(land)
  return { final, gap, clippedOut, overlap, byNearest, extras }
}

// --- main -----------------------------------------------------------------

// polygon-clipping recurses once per nested output ring; the gap step needs a big stack.
if (isMainThread) {
  new Worker(new URL(import.meta.url), { argv: process.argv.slice(2), resourceLimits: { stackSizeMb: 512 } })
    .on('error', (e) => die(e.stack ?? String(e)))
    .on('exit', (c) => { process.exitCode = c })
} else main()

function main() {
const t0 = Date.now()
const districts = loadDistricts()
if (districts.length !== prevIds.size) die(`${districts.length} districts, ${prevFile} has ${prevIds.size}`)
const { land, sha: neSha } = loadLand()
simplifyAll(districts)
const { final, gap, clippedOut, overlap, byNearest, extras } = clipAndFill(districts, land)

const flat = (r) => {
  const out = []
  for (const p of r.slice(0, -1)) {
    const q = [r7(p[0]), r7(p[1])]
    if (!out.length || key(out.at(-1)) !== key(q)) out.push(q)
  }
  while (out.length > 1 && key(out[0]) === key(out.at(-1))) out.pop()
  return out.length >= 3 && Math.abs(ringArea(out)) > 0 ? out.flat() : null
}
let dropped = 0
const extraList = [] // [{ name, km2 }]
const km2 = (p) => polyArea(p) * 111.32 ** 2 * Math.cos((centroid(p[0].slice(0, -1))[1] * Math.PI) / 180)
const toFlat = (ps) => ps.map((p) => p.map(flat)).filter((p) => p[0]).map((p) => {
  dropped += p.filter((r) => !r).length
  return p.filter(Boolean)
})
const areas = districts.map((d, i) => {
  const land = toFlat(final[i]), extra = toFlat(extras[i])
  dropped += final[i].length + extras[i].length - land.length - extra.length
  for (const p of extras[i]) extraList.push({ name: d.name, km2: Number(km2(p).toFixed(2)) })
  const polygons = [...land, ...extra]
  if (!polygons.length) die(`${d.id} (${d.name}) is empty`)
  return { id: d.id, name: d.name, polygons, ...(extra.length ? { extra: extra.map((_, j) => land.length + j) } : {}) }
})

// Check: the districts tile the land (sum = land) and no pair overlaps.
const landArea = multiArea(land)
const sum = final.reduce((s, m) => s + multiArea(m), 0)
// Guard on the shapes as written (7 decimals): polygon-clipping is stable there.
const closed = (f) => close(Array.from({ length: f.length / 2 }, (_, k) => [f[2 * k], f[2 * k + 1]]))
const bad = overlapPairs(areas.map((a) => a.polygons.map((p) => p.map(closed))))
if (bad.length) die(`overlaps: ${bad.map(([i, j, s]) => `${districts[i].name}/${districts[j].name} ${s.toExponential(2)} deg2`).join(', ')}`)
const ppm = (v) => Math.round((v / landArea) * 1e6)
const gapArea = multiArea(gap)
console.log(`land ${landArea.toFixed(6)} deg2, sum ${ppm(sum - landArea)} ppm, no pair overlaps over 1e-9 deg2`)
console.log(`cut outside ${clippedOut.toFixed(6)} deg2, overlap removed ${overlap.toExponential(2)} deg2, gap ${gapArea.toFixed(6)} deg2 in ${gap.length} pieces (${byNearest} by nearest centroid), ${dropped} tiny rings dropped`)
console.log(`extra (missed islands): ${extraList.length} parts, ${extraList.reduce((s, x) => s + x.km2, 0).toFixed(1)} km2: ${extraList.map((x) => `${x.name} ${x.km2}`).join('; ')}`)
if (Math.abs(sum - landArea) > 1e-4 * landArea) die('districts do not tile the land')

const out = { version: 1, source: prev.source, dataVersion: VERSION, licence: prev.licence, legacy_ids: prev.legacy_ids ?? {}, areas }
const gz = gzipSync(Buffer.from(JSON.stringify(out)), { level: 9 })
if (gz.length > MAX_ASSET) die(`asset is ${gz.length} bytes (limit ${MAX_ASSET})`)
writeFileSync(join(ASSETS, file), gz)

const srcFile = join(ASSETS, 'SOURCES.json')
const sources = JSON.parse(readFileSync(srcFile, 'utf8'))
const base = sources[prevFile] ?? {}
const stale = found.filter((f) => f !== file)
for (const f of stale) delete sources[f]
writeFileSync(srcFile, JSON.stringify(sources, null, 2) + '\n')
for (const f of stale) unlinkSync(join(ASSETS, f))
const changes = 'simplified and clipped to the Natural Earth country shape (public domain).'
const credit = iso === 'MYS'
  ? `Malaysia districts: derived from geoBoundaries (www.geoboundaries.org; upstream author citypopulation.de), CC BY 3.0 (https://creativecommons.org/licenses/by/3.0/); ${changes}`
  : base.credit?.endsWith(changes) ? base.credit : `${base.credit.replace(/\.$/, '')}; ${changes}`
const pcVersion = JSON.parse(readFileSync(join(ROOT, 'tool', 'geo', 'node_modules', 'polygon-clipping', 'package.json'), 'utf8')).version
recordSource(file, {
  ...base,
  simplifyTolerance: TOLERANCE,
  clippedTo: { file: NE_FILE, sha256: neSha },
  polygonClipping: pcVersion,
  areaCount: areas.length,
  countryArea: Number(landArea.toFixed(8)),
  totalArea: Number(sum.toFixed(8)),
  gapAreaAssigned: Number(gapArea.toFixed(8)),
  gapPieces: gap.length,
  cutOutside: Number(clippedOut.toFixed(8)),
  extraParts: extraList.length,
  extraAreaKm2: Number(extraList.reduce((s, x) => s + x.km2, 0).toFixed(2)),
  extraAreas: [...new Set(extraList.map((x) => x.name))],
  assetSha256: sha256(gz),
  credit,
})
console.log(`${file}: ${areas.length} areas, ${gz.length} bytes, ${Date.now() - t0} ms`)
}
