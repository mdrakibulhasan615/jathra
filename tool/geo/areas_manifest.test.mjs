// T-053: area manifest + SOURCES.json contract. Offline: checks the committed outputs.
import { test } from 'node:test'
import assert from 'node:assert/strict'
import { existsSync, readFileSync, readdirSync, statSync } from 'node:fs'
import { join } from 'node:path'
import { gunzipSync } from 'node:zlib'
import { ASSETS, ROOT, sha256 } from './common.mjs'

const FROZEN = {
  MYS: { file: 'MYS_adm2.v20261130.json.gz', sha256: 'ef809f37c634ad8fa2404c1ed674ab73fadf21f766686afb592bd3820834a5cd' },
  BRN: { file: 'BRN_vor.v20261130.json.gz', sha256: 'a2eeb63485c99b53e25ff4073aab19bf90cecbf15488577a2de2d3e523e060e3' },
}
const NEW = ['SGP', 'THA', 'IDN', 'VNM', 'PHL'] // any of these may be unsupported

const readJson = (f) => JSON.parse(readFileSync(f, 'utf8'))
const manifest = () => readJson(join(ASSETS, 'areas_manifest.json'))

test('one build command exists', () => {
  assert.ok(existsSync(join(ROOT, 'tool', 'geo', 'build_areas.mjs')), 'tool/geo/build_areas.mjs missing')
})

test('manifest shape: MYS, BRN and at least one new country, no duplicates', () => {
  const m = manifest()
  assert.equal(m.version, 1)
  const isos = m.countries.map((c) => c.iso3)
  assert.equal(new Set(isos).size, isos.length, 'duplicate iso3')
  for (const iso of ['MYS', 'BRN']) assert.ok(isos.includes(iso), `${iso} missing`)
  assert.ok(isos.some((i) => NEW.includes(i)), 'no new country built')
  for (const iso of isos) assert.ok(['MYS', 'BRN', ...NEW].includes(iso), `unexpected ${iso}`)
})

test('manifest files: versioned name, size and sha256 match the file', () => {
  for (const c of manifest().countries) {
    const name = new RegExp(`^${c.iso3}_(adm[0-5]|vor)\\.v(\\d{8})\\.json\\.gz$`).exec(c.file)
    assert.ok(name, `bad file name ${c.file}`)
    assert.equal(String(c.version), name[2], `${c.iso3} version`)
    const path = join(ASSETS, c.file)
    assert.equal(c.size, statSync(path).size, `${c.file} size`)
    assert.equal(c.sha256, sha256(readFileSync(path)), `${c.file} sha256`)
    console.log(`${c.iso3}: ${c.size} bytes gz`)
  }
})

test('MYS and BRN files are frozen', () => {
  const m = manifest()
  for (const [iso, f] of Object.entries(FROZEN)) {
    assert.equal(sha256(readFileSync(join(ASSETS, f.file))), f.sha256, `${f.file} changed`)
    const c = m.countries.find((x) => x.iso3 === iso)
    assert.equal(c?.file, f.file)
    assert.equal(c?.sha256, f.sha256)
  }
})

test('no unlisted area file in assets/geo', () => {
  const listed = new Set(manifest().countries.map((c) => c.file))
  const extra = readdirSync(ASSETS).filter((f) => f.endsWith('.json.gz') && !listed.has(f))
  assert.deepEqual(extra, [])
})

test('SOURCES.json: source, licence, credit, hash, count per file', () => {
  const sources = readJson(join(ASSETS, 'SOURCES.json'))
  for (const c of manifest().countries) {
    const s = sources[c.file]
    assert.ok(s, `${c.file} has no SOURCES entry`)
    assert.ok(s.url || s.generatedFrom?.length, `${c.file} source`)
    assert.ok(s.licence, `${c.file} licence`)
    assert.ok(s.credit, `${c.file} credit`)
    assert.equal(s.assetSha256, c.sha256, `${c.file} assetSha256`)
    const n = JSON.parse(gunzipSync(readFileSync(join(ASSETS, c.file)))).areas.length
    assert.equal(s.areaCount ?? s.featureCount, n, `${c.file} count`)
  }
})

test('licences allow commercial use with credit; no GADM or share-alike source', () => {
  const sources = readJson(join(ASSETS, 'SOURCES.json'))
  for (const c of manifest().countries) {
    const s = sources[c.file]
    assert.match(s.licence, /CC BY [34]\.0|Creative Commons Attribution [34]\.0|public domain|CC0/i, c.file)
    assert.doesNotMatch(s.licence, /non-?commercial|no-?deriv|share-?alike|BY-(NC|ND|SA)|ODbL/i, c.file)
    const origin = [s.url, s.downloadUrl, s.upstreamSource, s.licenceSource, s.licence].join(' ')
    assert.doesNotMatch(origin, /\bgadm\b|openstreetmap|\bOSM\b|ODbL/i, c.file)
    const asset = JSON.parse(gunzipSync(readFileSync(join(ASSETS, c.file))))
    assert.doesNotMatch(asset.licence, /non-?commercial|no-?deriv|share-?alike|BY-(NC|ND|SA)|ODbL/i, c.file)
  }
})

test('new countries: credit is not the Malaysia/Brunei text', () => {
  const sources = readJson(join(ASSETS, 'SOURCES.json'))
  for (const c of manifest().countries.filter((x) => NEW.includes(x.iso3))) {
    const s = sources[c.file]
    assert.doesNotMatch(s.credit, /Malaysia|Brunei/, c.file)
    if (/geoboundaries/i.test(s.url ?? '')) assert.match(s.credit, /geoBoundaries/i, c.file)
  }
})

test('new area files are not bundled in pubspec.yaml', () => {
  const pubspec = readFileSync(join(ROOT, 'pubspec.yaml'), 'utf8')
  for (const c of manifest().countries.filter((x) => NEW.includes(x.iso3))) {
    assert.ok(!pubspec.includes(c.file), `${c.file} is in pubspec.yaml`)
  }
})
