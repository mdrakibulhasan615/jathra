// Builds the downloadable area files + assets/geo/areas_manifest.json (T-053).
// Usage (after `npm install` in tool/geo; `dart` on PATH for the generated areas):
//   node tool/geo/build_areas.mjs [--refresh]
// Raw downloads in tool/geo/raw are reused (stable ids); --refresh downloads again.
// MYS and BRN files are frozen: listed in the manifest, never rebuilt. New files are
// not in pubspec.yaml: the app downloads them (T-055).
import { execFileSync } from 'node:child_process'
import { readFileSync, readdirSync, writeFileSync } from 'node:fs'
import { join } from 'node:path'
import { ASSETS, ROOT, die, sha256 } from './common.mjs'

const VERSION = '20261213' // shortcut: fixed build tag, bump by hand when the inputs change
const FROZEN = { MYS: 'MYS_adm2.v20261130.json.gz', BRN: 'BRN_vor.v20261130.json.gz' }
// Generated (Voronoi) areas from GeoNames places (ISO3: ISO2): no usable boundary licence.
const GENERATED = { SGP: 'SG' }
// tol = Douglas-Peucker degrees; maxKb = size guard; simplified = the source's full file is too big.
const COUNTRIES = {
  THA: { adm: 'ADM2', tol: 0.002, maxKb: 1024 },
  IDN: { adm: 'ADM2', tol: 0.005, maxKb: 1536 },
  VNM: { adm: 'ADM2', tol: 0.002, maxKb: 1024 },
  PHL: { adm: 'ADM3', tol: 0.002, maxKb: 1536, simplified: true }, // cities and municipalities
}

const exec = (cmd, args, opts) => execFileSync(cmd, args, { stdio: 'inherit', cwd: ROOT, ...opts })
const run = (script, ...args) =>
  exec(process.execPath, ['--max-old-space-size=8192', join(ROOT, 'tool', 'geo', script), ...args])

const cached = process.argv.includes('--refresh') ? [] : ['--cached']
const built = [] // [iso3, file]
const build = (iso, file, steps) => {
  try { steps() } catch { die(`${iso} failed (see above); manifest not written`) }
  built.push([iso, file])
}
for (const [iso, cc] of Object.entries(GENERATED)) {
  build(iso, `${iso}_vor.v${VERSION}.json.gz`, () => {
    run('fetch_geonames.mjs', cc, iso, ...cached)
    // One command string: dart is a .bat on Windows, so it needs a shell. No user input in it.
    exec(`dart run tool/geo/gen_brn_voronoi.dart ${iso} ${VERSION}`, [], { shell: true })
  })
}
for (const [iso, c] of Object.entries(COUNTRIES)) {
  build(iso, `${iso}_${c.adm.toLowerCase()}.v${VERSION}.json.gz`, () => {
    run('fetch_adm2.mjs', iso, c.adm, String(c.tol), ...cached, ...(c.simplified ? ['--simplified'] : []))
    run('clip_adm2.mjs', iso, VERSION, String(c.tol), String(c.maxKb), c.adm)
  })
}

const files = readdirSync(ASSETS)
const countries = [...Object.entries(FROZEN), ...built]
  .map(([iso3, file]) => {
    if (!files.includes(file)) die(`${file} missing`)
    const buf = readFileSync(join(ASSETS, file))
    return { iso3, version: /\.v(\d{8})\./.exec(file)[1], file, sha256: sha256(buf), size: buf.length }
  })
writeFileSync(join(ASSETS, 'areas_manifest.json'), JSON.stringify({ version: 1, countries }, null, 2) + '\n')
for (const c of countries) console.log(`${c.iso3}: ${c.file}, ${c.size} bytes gz`)
