// Run: node --test tool/geo/peaks_asset.test.mjs   (T-032 spot checks on the built asset)
// Asset shape per ticket Plan: {version, credit, wikidataFetched, totals, challenges{hp,seven{bass,messner},'8000',my10},
//   peaks[{id,name,height,prominence,lat,lon,countries,continents,range,source,rank{world,continent{},country{}},challenges,highPointOf}]}
// Peaks are looked up by name (highest match), not by hardcoded QID.
import { test } from 'node:test'
import assert from 'node:assert/strict'
import { readFileSync } from 'node:fs'
import { fileURLToPath } from 'node:url'

const root = new URL('../../', import.meta.url)
const asset = JSON.parse(readFileSync(fileURLToPath(new URL('assets/geo/peaks.v1.json', root)), 'utf8'))
const fixes = JSON.parse(readFileSync(fileURLToPath(new URL('tool/geo/peaks_fixes.json', root)), 'utf8'))
const peaks = asset.peaks
const byId = new Map(peaks.map((p) => [p.id, p]))
const find = (re) => {
  const m = peaks.filter((p) => re.test(p.name)).sort((a, b) => b.height - a.height)
  assert.ok(m.length, `no peak named ${re}`)
  return m[0]
}

test('credit text', () => {
  assert.equal(asset.credit, 'Mountain data: Wikidata (wikidata.org), CC0')
})

test('ids unique and shaped peak:Q<n>', () => {
  assert.equal(byId.size, peaks.length)
  for (const p of peaks) assert.match(p.id, /^peak:Q\d+$/)
})

test('Kinabalu 4095, #1 in MYS', () => {
  const k = find(/Kinabalu/)
  assert.equal(k.height, 4095)
  assert.ok(k.countries.includes('MYS'))
  assert.equal(k.rank.country.MYS, 1)
})

test('Tahan 2187 and Korbu 2183 present in MYS', () => {
  for (const [re, h] of [[/Tahan/, 2187], [/Korbu/, 2183]]) {
    const p = find(re)
    assert.equal(p.height, h, p.name)
    assert.ok(p.countries.includes('MYS'), p.name)
  }
})

test('Everest 8849, #1 world, NPL and CHN', () => {
  const e = find(/^Mount Everest$/)
  assert.equal(e.height, 8849)
  assert.equal(e.rank.world, 1)
  assert.equal(e.rank.country.NPL, 1)
  assert.equal(e.rank.country.CHN, 1)
})

test('Vaalserberg is the NLD high point', () => {
  const v = find(/Vaalserberg/)
  assert.equal(asset.challenges.hp.NLD, v.id)
  assert.ok(v.highPointOf.includes('NLD'))
})

test('Vinson: no country, no country rank, Antarctica', () => {
  const v = find(/Vinson/)
  assert.deepEqual(v.countries, [])
  assert.deepEqual(v.rank.country, {})
  assert.ok(v.continents.includes('Antarctica'))
})

test('14 eight-thousanders, all >= 8000 m and in the asset', () => {
  const l = asset.challenges['8000']
  assert.equal(l.length, 14)
  for (const id of l) assert.ok(byId.get(id)?.height >= 8000, id)
})

test('Seven Summits: bass 7, messner 7, 8 distinct', () => {
  const { bass, messner } = asset.challenges.seven
  assert.equal(new Set(bass).size, 7)
  assert.equal(new Set(messner).size, 7)
  assert.equal(new Set([...bass, ...messner]).size, 8)
  for (const id of [...bass, ...messner]) assert.ok(byId.has(id), id)
})

test('hp has 197 countries, each id in the asset', () => {
  assert.equal(Object.keys(asset.challenges.hp).length, 197)
  for (const [iso, id] of Object.entries(asset.challenges.hp)) {
    assert.ok(byId.has(id), `${iso} -> ${id}`)
    assert.ok(byId.get(id).highPointOf.includes(iso), `${iso} highPointOf`)
  }
})

test('my10 has 10 MYS peaks', () => {
  assert.equal(asset.challenges.my10.length, 10)
  for (const id of asset.challenges.my10) assert.ok(byId.get(id)?.countries.includes('MYS'), id)
})

test('rank invariant: 1 + count strictly higher (world, continent, country)', () => {
  const heights = (pick) => {
    const g = new Map()
    for (const p of peaks) for (const k of pick(p)) (g.get(k) ?? g.set(k, []).get(k)).push(p.height)
    for (const a of g.values()) a.sort((x, y) => y - x)
    return g
  }
  const higher = (sorted, h) => { let n = 0; while (n < sorted.length && sorted[n] > h) n++; return n }
  const world = peaks.map((p) => p.height).sort((x, y) => y - x)
  const cont = heights((p) => p.continents)
  const ctry = heights((p) => p.countries)
  for (const p of peaks) {
    assert.ok(Number.isInteger(p.height), p.id)
    assert.equal(p.rank.world, 1 + higher(world, p.height), `${p.id} world`)
    assert.deepEqual(Object.keys(p.rank.continent).sort(), [...p.continents].sort(), `${p.id} continent keys`)
    for (const c of p.continents) assert.equal(p.rank.continent[c], 1 + higher(cont.get(c), p.height), `${p.id} ${c}`)
    assert.deepEqual(Object.keys(p.rank.country).sort(), [...p.countries].sort(), `${p.id} country keys`)
    for (const c of p.countries) assert.equal(p.rank.country[c], 1 + higher(ctry.get(c), p.height), `${p.id} ${c}`)
  }
})

test('every MYS peak >= 1000 m has a myChecks entry with the same height', () => {
  for (const p of peaks.filter((x) => x.countries.includes('MYS') && x.height >= 1000)) {
    const c = fixes.myChecks?.[p.id.slice(5)]
    assert.ok(c, `${p.id} ${p.name} missing myChecks`)
    assert.equal(c.height, p.height, `${p.id} ${p.name}`)
    assert.ok(c.source, `${p.id} source`)
  }
})
