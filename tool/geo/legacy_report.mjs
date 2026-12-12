// Glue between asset files and legacy_ids.mjs (T-018).
import { gunzipSync } from 'node:zlib'
import { existsSync, readdirSync, readFileSync } from 'node:fs'
import { basename, join } from 'node:path'
import { centroid, ringArea } from './common.mjs'
import { composeLegacy, matchAreas } from './legacy_ids.mjs'

/** Centroid of the largest outer ring (same rule as the area id). Flat [x,y,...] ring. */
function stored(a) {
  const rings = a.polygons.map((p) => {
    const f = p[0]
    return Array.from({ length: f.length / 2 }, (_, i) => [f[2 * i], f[2 * i + 1]])
  })
  const big = rings.reduce((m, r) => (Math.abs(ringArea(r)) > Math.abs(ringArea(m)) ? r : m))
  return { id: a.id, name: a.name, centroid: centroid(big) }
}

/** Reads and parses an asset. Throws one clear line for a corrupt file. */
export function readAsset(path) {
  try {
    return JSON.parse(gunzipSync(readFileSync(path)).toString('utf8'))
  } catch {
    throw new Error(`${basename(path)}: not a valid gzip asset`)
  }
}

/** Newest `<prefix>.v<digits>.json.gz` in dir, other than excludeFile. null if none. */
export function previousAssetAreas(dir, prefix, excludeFile) {
  const re = new RegExp(String.raw`^${prefix}\.v(\d+)\.json\.gz$`)
  const file = readdirSync(dir).filter((f) => re.test(f) && f !== excludeFile).sort().at(-1)
  if (!file) return null
  return loadPrevious(join(dir, file))
}

/** Reads one asset as a previous asset: { file, areas, legacy }. */
export function loadPrevious(path) {
  const j = readAsset(path)
  return { file: basename(path).replace(/\.prev$/, ''), areas: j.areas.map(stored), legacy: j.legacy_ids ?? {} }
}

/** Before a write: the same-name asset if it exists (a rerun keeps its chain), else the newest other. */
export function previousFor(dir, prefix, outFile) {
  const same = join(dir, outFile)
  return existsSync(same) ? loadPrevious(same) : previousAssetAreas(dir, prefix, outFile)
}

export function buildLegacy(prevAreas, prevLegacy, newAreas) {
  const ids = new Set(newAreas.map((a) => a.id))
  const oldIds = new Set(prevAreas.map((a) => a.id))
  // Same id = same area (hash of name + source centroid): only changed ids need a match. A clipped
  // previous asset moves centroids, so matching them too reports every islet area as unmatched.
  const r = matchAreas(prevAreas.filter((a) => !ids.has(a.id)), newAreas.filter((a) => !oldIds.has(a.id)))
  // A target that is not in the new asset is dead (area deleted): drop it.
  const legacy_ids = Object.fromEntries(Object.entries(composeLegacy(prevLegacy, r.legacy)).filter(([, v]) => ids.has(v)))
  const report = {
    paired: Object.keys(r.legacy).length,
    unmatchedOld: r.unmatchedOld,
    unmatchedNew: r.unmatchedNew,
    ambiguous: r.ambiguous,
  }
  return { legacy_ids, report }
}

/** False for a rebuild with the same ids: nothing to record in SOURCES.json. */
export const hasNews = (r) => r.paired + r.unmatchedOld.length + r.unmatchedNew.length + r.ambiguous.length > 0

/** Reads the prefix `ISO_adm2` out of `ISO_adm2.v123.json.gz`. */
export const prefixOf = (file) => /^(.+)\.v\d+\.json\.gz$/.exec(file)?.[1]

/** areas as read by decodeAreas -> matcher shape. */
export const toMatchAreas = (areas) => areas.map(stored)
