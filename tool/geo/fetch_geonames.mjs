// Imports GeoNames populated places for Voronoi sites: assets/geo/<ISO>_sites.json.
// Usage: node tool/geo/fetch_geonames.mjs [CC2=BN] [ISO3=BRN] [--cached]
// --cached reuses tool/geo/raw/<CC2>.zip (stable ids on rebuild).
// Row format: [geonameid, name, lng, lat, population]. Licence: CC BY 4.0.
import { inflateRawSync } from 'node:zlib'
import { existsSync, readFileSync, statSync, writeFileSync, mkdirSync } from 'node:fs'
import { join } from 'node:path'
import { ASSETS, RAW, die, download, recordSource, sha256, today } from './common.mjs'

// shortcut: Voronoi in lib/geo is O(n^2), so keep the biggest places only; raise if Fortune lands.
const MAX_SITES = 300
// Living places only: no sections (PPLX), historical, abandoned, destroyed.
const CODES = new Set(['PPL', 'PPLA', 'PPLA2', 'PPLA3', 'PPLA4', 'PPLC', 'PPLG', 'PPLL', 'PPLS', 'PPLF', 'PPLR'])
// City state (T-053): neighbourhoods are "sections of populated place" (PPLX). Places with no
// population are mostly demolished villages, and the capital (PPLC) is the whole country: drop both.
const CITY_STATE = new Set(['SG'])

/** Reads one stored or deflated entry from a zip buffer (central directory). */
function unzipEntry(buf, name) {
  let eocd = -1
  for (let i = buf.length - 22; i >= Math.max(0, buf.length - 65557); i--) {
    if (buf.readUInt32LE(i) === 0x06054b50) { eocd = i; break }
  }
  if (eocd < 0) die('not a zip file')
  let p = buf.readUInt32LE(eocd + 16)
  const n = buf.readUInt16LE(eocd + 10)
  for (let k = 0; k < n; k++) {
    if (buf.readUInt32LE(p) !== 0x02014b50) die('bad zip directory')
    const method = buf.readUInt16LE(p + 10), size = buf.readUInt32LE(p + 20)
    const nl = buf.readUInt16LE(p + 28), el = buf.readUInt16LE(p + 30), cl = buf.readUInt16LE(p + 32)
    const local = buf.readUInt32LE(p + 42)
    if (buf.toString('utf8', p + 46, p + 46 + nl) === name) {
      if (buf.readUInt32LE(local) !== 0x04034b50) die('bad zip entry')
      const start = local + 30 + buf.readUInt16LE(local + 26) + buf.readUInt16LE(local + 28)
      const data = buf.subarray(start, start + size)
      if (method === 0) return data
      if (method === 8) return inflateRawSync(data, { maxOutputLength: 200 * 1024 * 1024 })
      die(`zip method ${method} not supported`)
    }
    p += 46 + nl + el + cl
  }
  die(`${name} not in zip`)
}

async function main(argv) {
  let [cc = 'BN', iso = 'BRN'] = argv.filter((a) => !a.startsWith('--'))
  cc = cc.toUpperCase(); iso = iso.toUpperCase()
  if (!/^[A-Z]{2}$/.test(cc) || !/^[A-Z]{3}$/.test(iso)) die('usage: [CC2] [ISO3] [--cached]')
  const url = `https://download.geonames.org/export/dump/${cc}.zip`
  const path = join(RAW, `${cc}.zip`)
  let dl, date = today()
  if (argv.includes('--cached') && existsSync(path)) {
    const buf = readFileSync(path)
    dl = { buf, sha256: sha256(buf) }
    date = statSync(path).mtime.toISOString().slice(0, 10)
  } else dl = await download(url, `${cc}.zip`)
  const city = CITY_STATE.has(cc)
  const codes = new Set(city ? [...CODES, 'PPLX'].filter((c) => c !== 'PPLC') : CODES)
  const rows = []
  for (const line of unzipEntry(dl.buf, `${cc}.txt`).toString('utf8').split('\n')) {
    const f = line.split('\t')
    if (f.length < 19 || f[6] !== 'P' || !codes.has(f[7]) || f[8] !== cc) continue
    const id = Number(f[0]), lat = Number(f[4]), lng = Number(f[5]), pop = Number(f[14]) || 0
    if (!Number.isInteger(id) || !(Math.abs(lat) <= 90) || !(Math.abs(lng) <= 180)) continue
    if (city && pop <= 0) continue
    rows.push([id, f[1].slice(0, 200), lng, lat, pop])
  }
  rows.sort((a, b) => b[4] - a[4] || a[0] - b[0])
  const sites = rows.slice(0, MAX_SITES).sort((a, b) => a[0] - b[0])
  const out = { version: 1, source: 'GeoNames', licence: 'CC BY 4.0', fetchDate: date, sites }
  const json = JSON.stringify(out)
  const file = `${iso}_sites.json`
  mkdirSync(ASSETS, { recursive: true })
  writeFileSync(join(ASSETS, file), json + '\n')
  recordSource(file, {
    url,
    licence: 'Creative Commons Attribution 4.0 (CC BY 4.0)',
    fetchDate: date,
    sha256: dl.sha256,
    assetSha256: sha256(Buffer.from(json + '\n')),
    credit: 'Places: GeoNames (www.geonames.org), CC BY 4.0.',
  })
  console.log(`${file}: ${sites.length} of ${rows.length} places, ${json.length} bytes`)
}

main(process.argv.slice(2)).catch((e) => die(e.stack ?? String(e)))
