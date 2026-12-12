// Shared helpers for the geo import scripts. Node built-ins only.
// Downloads are untrusted data: we only JSON.parse or split text. Never run them.
import { createHash } from 'node:crypto'
import { mkdirSync, readFileSync, writeFileSync, existsSync } from 'node:fs'
import { dirname, join } from 'node:path'
import { fileURLToPath } from 'node:url'

export const ROOT = join(dirname(fileURLToPath(import.meta.url)), '..', '..')
export const RAW = join(ROOT, 'tool', 'geo', 'raw')
export const ASSETS = join(ROOT, 'assets', 'geo')
const MAX_BYTES = 300 * 1024 * 1024

// Developer-approved hosts only (T-004).
const HOSTS = new Set([
  'www.geoboundaries.org', 'geoboundaries.org',
  'github.com', 'raw.githubusercontent.com', 'media.githubusercontent.com',
  'download.geonames.org',
])

export function die(msg) { console.error(`error: ${msg}`); process.exit(1) }

/** Downloads [url] into raw/[name]. Returns { buf, sha256 }. */
export async function download(url, name) {
  const u = new URL(url)
  if (u.protocol !== 'https:' || !HOSTS.has(u.hostname)) die(`host not approved: ${u.hostname}`)
  const res = await fetch(u, { signal: AbortSignal.timeout(300_000), redirect: 'follow' })
  if (!res.ok) die(`HTTP ${res.status} for ${url}`)
  const final = new URL(res.url)
  if (final.protocol !== 'https:' || !HOSTS.has(final.hostname)) die(`redirect to unapproved host: ${final.hostname}`)
  const buf = Buffer.from(await res.arrayBuffer())
  if (buf.length > MAX_BYTES) die(`download too big: ${buf.length} bytes`)
  mkdirSync(RAW, { recursive: true })
  writeFileSync(join(RAW, name), buf)
  return { buf, sha256: sha256(buf) }
}

export const sha256 = (buf) => createHash('sha256').update(buf).digest('hex')

export function parseJson(buf, what) {
  try { return JSON.parse(buf.toString('utf8')) } catch (e) { die(`${what} is not JSON: ${e.message}`) }
}

/** Merges [entry] under [key] in assets/geo/SOURCES.json. */
export function recordSource(key, entry) {
  const file = join(ASSETS, 'SOURCES.json')
  const all = existsSync(file) ? JSON.parse(readFileSync(file, 'utf8')) : {}
  all[key] = entry
  mkdirSync(ASSETS, { recursive: true })
  writeFileSync(file, JSON.stringify(all, null, 2) + '\n')
}

export const today = () => new Date().toISOString().slice(0, 10)

// Source features that are never areas (T-053): IDN forests, lakes, reservoirs (their land joins the
// neighbours in clip_adm2); VNM disputed islands Hoang Sa and Truong Sa.
const EXCLUDE = { IDN: /^(Hutan|Danau|Waduk|Wadung)\b/i, VNM: /^(Hoang Sa|Truong Sa)$/i }
export const excluded = (iso, name) => EXCLUDE[iso]?.test(String(name ?? '').trim()) ?? false

// --- geometry (shared by fetch_adm2.mjs and clip_adm2.mjs) ---

export const ringArea = (r) => {
  let s = 0
  for (let i = 0, j = r.length - 1; i < r.length; j = i++) s += r[j][0] * r[i][1] - r[i][0] * r[j][1]
  return s / 2
}

export function centroid(r) {
  let a = 0, cx = 0, cy = 0
  for (let i = 0, j = r.length - 1; i < r.length; j = i++) {
    const f = r[j][0] * r[i][1] - r[i][0] * r[j][1]
    a += f; cx += (r[j][0] + r[i][0]) * f; cy += (r[j][1] + r[i][1]) * f
  }
  return [cx / (3 * a), cy / (3 * a)]
}

export function segDist(p, a, b) {
  const dx = b[0] - a[0], dy = b[1] - a[1]
  const l = dx * dx + dy * dy
  const t = l ? Math.max(0, Math.min(1, ((p[0] - a[0]) * dx + (p[1] - a[1]) * dy) / l)) : 0
  return Math.hypot(p[0] - a[0] - t * dx, p[1] - a[1] - t * dy)
}

export function dp(pts, tol) {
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

// Same hash as areaId() in lib/geo/area_id.dart. IDs never use index or source shapeID:
// geoBoundaries shapeIDs carry build digits, so they change between releases.
export function fnv1a(str) {
  let h = 0x811c9dc5
  for (const b of Buffer.from(str, 'utf8')) h = Math.imul(h ^ b, 0x01000193) >>> 0
  return h.toString(16).padStart(8, '0')
}
export const areaId = (iso, name, [x, y]) => `${iso}-H-${fnv1a(`${iso}|${name}|${x.toFixed(3)}|${y.toFixed(3)}`)}`

