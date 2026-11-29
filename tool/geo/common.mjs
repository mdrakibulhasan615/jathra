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
