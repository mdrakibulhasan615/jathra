// Adds legacy_ids to an asset written by another tool (the Brunei Dart generator).
// Usage: node tool/geo/add_legacy_ids.mjs <asset.json.gz> [prevAsset.json.gz]
// prevAsset: a copy of the same-name asset taken before the rewrite (rerun keeps its chain).
// The previous asset is the newest other version of the same country in the same folder.
// No previous asset: nothing changes. Empty map: the asset stays byte-identical.
import { gzipSync } from 'node:zlib'
import { existsSync, readFileSync, writeFileSync } from 'node:fs'
import { basename, dirname, join } from 'node:path'
import { die, sha256 } from './common.mjs'
import { buildLegacy, hasNews, prefixOf, readAsset, loadPrevious, previousAssetAreas, toMatchAreas } from './legacy_report.mjs'

const asset = process.argv[2] ?? die('usage: <asset.json.gz> [prevAsset.json.gz]')
const prevArg = process.argv[3]
const name = basename(asset)
const prefix = prefixOf(name) ?? die(`bad asset name ${name}`)
let prev, json
try {
  prev = prevArg ? loadPrevious(prevArg) : previousAssetAreas(dirname(asset), prefix, name)
  json = readAsset(asset)
} catch (e) { die(e.message) }
if (!prev) { console.log('no previous asset: no legacy_ids'); process.exit(0) }
const { legacy_ids, report } = buildLegacy(prev.areas, prev.legacy, toMatchAreas(json.areas))
const srcFile = join(dirname(asset), 'SOURCES.json') // next to the asset, never the repo file
const sources = existsSync(srcFile) ? JSON.parse(readFileSync(srcFile, 'utf8')) : {}
const entry = { ...(sources[name] ?? {}), ...(hasNews(report) ? { legacyIdReport: { from: prev.file, ...report } } : {}) }
if (Object.keys(legacy_ids).length) {
  json.legacy_ids = legacy_ids
  const gz = gzipSync(Buffer.from(JSON.stringify(json)), { level: 9 })
  writeFileSync(asset, gz)
  entry.assetSha256 = sha256(gz)
}
sources[name] = entry
writeFileSync(srcFile, JSON.stringify(sources, null, 2) + '\n')
console.log(`${name}: ${Object.keys(legacy_ids).length} legacy ids, ${report.unmatchedOld.length} unmatched old, ${report.unmatchedNew.length} unmatched new, ${report.ambiguous.length} ambiguous`)
