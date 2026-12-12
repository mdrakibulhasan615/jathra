// Run: node --test tool/geo/peaks.test.mjs   (T-032, written test-first)
//
// Assumed pure API (tool/geo/peaks.mjs). Builder: match these shapes or tell the Tester.
//
// Binding = one SPARQL JSON result row (Q4 details), vars as {value: string}, any var may be absent:
//   item      'http://www.wikidata.org/entity/Q123'
//   itemLabel name
//   height    P2044 psn normalised metres, e.g. '4095.2'
//   prom      P2660 psn metres
//   coord     'Point(<lon> <lat>)'
//   iso3      P17 -> P298, e.g. 'MYS'
//   continent P30 entity URI (Q48 Asia, Q46 Europe, Q51 Antarctica, ...)
//   rangeLabel P4552 label
//   class     P31 entity URI
//   partOf    P361 entity URI
//
// groupBindings(bindings) -> {QID: {qid, name, heights[], prominences[], coords[[lon,lat]], countries[],
//                                   continents[] (QIDs), ranges[], classes[] (QIDs), partOf[] (QIDs)}}
//   arrays deduped; numbers parsed.
// normalise(grouped, fixes) -> {rows, conflicts}
//   row = {qid, id:'peak:QID', name, height (int), prominence (int|null), lat, lon (5 dp),
//          countries (sorted iso3), continents (sorted names, e.g. 'Asia'), range (string|null),
//          classes, partOf, source}
//   rounded height values differ -> fixes.peaks[qid].height if set, else max + conflicts entry {qid, field:'height', values}.
// applyFixes(rows, fixes) -> rows with fixes.peaks[qid] fields (height, name, countries, ...) overriding.
// selectRows(rows, fixes, alwaysIn[] of QIDs) -> rows kept:
//   (prominence >= 600 | alwaysIn | fixes.include | (MYS && height >= 1000)), minus fixes.exclude,
//   minus class in fixes.excludeClasses unless alwaysIn.
// dropDoubtfulSubPeaks(rows, alwaysIn[]) -> rows without those whose partOf names a kept row that is higher.
// resolveHighPoints(isos[], candidates {iso3:[QID...]}, fixes) -> {iso3: QID}; fixes.highPoints wins;
//   throws if an iso has no candidate or >1 candidates and no fix.
// rankRows(rows) -> NEW array sorted (height desc, prominence desc null last, name codepoint, id), each row
//   with rank {world:int, continent:{name:int}, country:{iso3:int}}; rank = 1 + count strictly higher (whole m).
// challengeMembership(rows, highPoints {iso3:QID}, fixes) -> {challenges, rows}
//   challenges = {hp:{iso3:id}, seven:{bass:[id], messner:[id]}, '8000':[id], my10:[id]};
//   seven lists from fixes.challenges.seven.{bass,messner} (QIDs); 8000 = height >= 8000; my10 = top 10 MYS by rank order.
//   rows get challenges (sorted keys of lists they are in: 'hp','seven','8000','my10') and highPointOf (sorted iso3).
// checkMy(rows, myChecks) -> string[] of problems ([] = ok); every MYS row with height >= 1000 needs
//   myChecks[qid] with the same height.
// missingIds(prevIds[], rows) -> sorted ids in prevIds not in rows.
// serialise(asset) -> string; one peak per line, fixed key order, trailing '\n'.
// buildAsset({bindings, isos, hpCandidates, fixes, prevIds, fetched}) -> {json, asset, conflicts};
//   throws on missingIds / checkMy problems / unresolved high points.
import { test } from 'node:test'
import assert from 'node:assert/strict'
import {
  groupBindings, normalise, applyFixes, selectRows, dropDoubtfulSubPeaks, resolveHighPoints,
  rankRows, challengeMembership, checkMy, missingIds, serialise, buildAsset,
} from './peaks.mjs'

const E = 'http://www.wikidata.org/entity/'
const v = (x) => (x === undefined ? undefined : { value: String(x) })
// b('Q1', 'Name', {height, prom, lon, lat, iso3, continent, range, cls, partOf})
const b = (qid, name, o = {}) => Object.fromEntries(Object.entries({
  item: v(E + qid), itemLabel: v(name), height: v(o.height), prom: v(o.prom),
  coord: o.lon === undefined ? undefined : v(`Point(${o.lon} ${o.lat})`),
  iso3: v(o.iso3), continent: o.continent && v(E + o.continent), rangeLabel: v(o.range),
  class: o.cls && v(E + o.cls), partOf: o.partOf && v(E + o.partOf),
}).filter(([, x]) => x !== undefined))

const fx = (over = {}) => ({
  countryIso: {}, highPoints: {}, include: [], exclude: [], excludeClasses: [], peaks: {},
  challenges: { seven: { bass: [], messner: [] } }, myChecks: {}, ...over,
})
// Ready row for the later-stage functions.
const r = (qid, height, o = {}) => ({
  qid, id: `peak:${qid}`, name: o.name ?? qid, height, prominence: o.prom ?? null,
  lat: o.lat ?? 0, lon: o.lon ?? 0, countries: o.countries ?? [], continents: o.continents ?? [],
  range: o.range ?? null, classes: o.classes ?? [], partOf: o.partOf ?? [], source: 'wikidata',
})
const norm = (bindings, fixes = fx()) => normalise(groupBindings(bindings), fixes)
const byQid = (rows) => Object.fromEntries(rows.map((x) => [x.qid, x]))

test('groupBindings merges rows of one item, dedupes multi values', () => {
  const g = groupBindings([
    b('Q1', 'Twin', { height: 2000, iso3: 'MYS', continent: 'Q48' }),
    b('Q1', 'Twin', { height: 2000, iso3: 'THA', continent: 'Q48' }),
    b('Q2', 'Solo', { height: 900 }),
  ])
  assert.deepEqual(Object.keys(g).sort(), ['Q1', 'Q2'])
  assert.equal(g.Q1.name, 'Twin')
  assert.deepEqual(g.Q1.heights, [2000])
  assert.deepEqual([...g.Q1.countries].sort(), ['MYS', 'THA'])
  assert.deepEqual(g.Q1.continents, ['Q48'])
})

test('normalise rounds height/prominence to whole m and coords to 5 dp', () => {
  const { rows } = norm([b('Q1', 'Kin', { height: 4095.4, prom: 4094.6, lon: 116.5583333333, lat: 6.0752777777, iso3: 'MYS', continent: 'Q48', range: 'Crocker' })])
  const x = rows[0]
  assert.equal(x.id, 'peak:Q1')
  assert.equal(x.height, 4095)
  assert.equal(x.prominence, 4095)
  assert.equal(x.lon, 116.55833)
  assert.equal(x.lat, 6.07528)
  assert.deepEqual(x.countries, ['MYS'])
  assert.deepEqual(x.continents, ['Asia'])
  assert.equal(x.range, 'Crocker')
  assert.equal(typeof x.source, 'string')
})

test('normalise: .5 rounds up (Math.round); missing prominence is null', () => {
  const { rows } = norm([b('Q1', 'A', { height: 999.5 })])
  assert.equal(rows[0].height, 1000)
  assert.equal(rows[0].prominence, null)
})

test('normalise: same height after rounding is no conflict', () => {
  const { rows, conflicts } = norm([b('Q1', 'A', { height: 2187.2 }), b('Q1', 'A', { height: 2186.8 })])
  assert.equal(rows[0].height, 2187)
  assert.deepEqual(conflicts, [])
})

test('normalise: multi-value height conflict -> max and a conflict entry', () => {
  const { rows, conflicts } = norm([b('Q1', 'A', { height: 2183 }), b('Q1', 'A', { height: 2190 })])
  assert.equal(rows[0].height, 2190)
  assert.equal(conflicts.length, 1)
  assert.equal(conflicts[0].qid, 'Q1')
  assert.equal(conflicts[0].field, 'height')
  assert.deepEqual([...conflicts[0].values].sort(), [2183, 2190])
})

test('normalise: multi-value height conflict -> fix wins, no conflict reported', () => {
  const { rows, conflicts } = norm(
    [b('Q1', 'A', { height: 2183 }), b('Q1', 'A', { height: 2190 })],
    fx({ peaks: { Q1: { height: 2183 } } }),
  )
  assert.equal(rows[0].height, 2183)
  assert.deepEqual(conflicts, [])
})

test('applyFixes overrides fields from fixes.peaks', () => {
  const [x] = applyFixes([r('Q1', 2190, { name: 'Wrong' })], fx({ peaks: { Q1: { height: 2187, name: 'Gunung Tahan' } } }))
  assert.equal(x.height, 2187)
  assert.equal(x.name, 'Gunung Tahan')
})

test('selectRows: prominence threshold, MY >= 1000 kept, include, exclude', () => {
  const rows = [
    r('Qp', 1200, { prom: 600 }),
    r('Qlow', 1200, { prom: 599 }),
    r('Qmy', 1000, { prom: 50, countries: ['MYS'] }),
    r('Qmy9', 999, { prom: 50, countries: ['MYS'] }),
    r('Qinc', 300, { prom: 10 }),
    r('Qexc', 5000, { prom: 3000 }),
  ]
  const kept = selectRows(rows, fx({ include: ['Qinc'], exclude: ['Qexc'] }), []).map((x) => x.qid).sort()
  assert.deepEqual(kept, ['Qinc', 'Qmy', 'Qp'])
})

test('selectRows: excluded class drops a row, but always-in survives', () => {
  const rows = [
    r('Qrange', 3000, { prom: 2000, classes: ['Q46831'] }),
    r('Qhp', 300, { prom: 5, classes: ['Q46831'] }),
    r('Qok', 3000, { prom: 2000, classes: ['Q8502'] }),
  ]
  const kept = selectRows(rows, fx({ excludeClasses: ['Q46831'] }), ['Qhp']).map((x) => x.qid).sort()
  assert.deepEqual(kept, ['Qhp', 'Qok'])
})

test('dropDoubtfulSubPeaks: drops P361 sub-peak of a higher kept parent only', () => {
  const rows = [
    r('Qparent', 3100),
    r('Qsub', 3000, { partOf: ['Qparent'] }),
    r('Qlowparent', 1000),
    r('Qhigher', 1500, { partOf: ['Qlowparent'] }), // parent lower -> keep
    r('Qorphan', 1200, { partOf: ['Qnotkept'] }), // parent not a kept row -> keep
  ]
  const kept = dropDoubtfulSubPeaks(rows, []).map((x) => x.qid).sort()
  assert.deepEqual(kept, ['Qhigher', 'Qlowparent', 'Qorphan', 'Qparent'])
})

test('dropDoubtfulSubPeaks: always-in sub-peak survives', () => {
  const kept = dropDoubtfulSubPeaks([r('Qp', 3100), r('Qs', 3000, { partOf: ['Qp'] })], ['Qs']).map((x) => x.qid).sort()
  assert.deepEqual(kept, ['Qp', 'Qs'])
})

test('resolveHighPoints: single candidate, fix wins over many, fails on missing or ambiguous', () => {
  assert.deepEqual(
    resolveHighPoints(['MYS', 'NLD'], { MYS: ['Q1'], NLD: ['Q7', 'Q8'] }, fx({ highPoints: { NLD: 'Q8' } })),
    { MYS: 'Q1', NLD: 'Q8' },
  )
  assert.throws(() => resolveHighPoints(['MYS', 'GMB'], { MYS: ['Q1'] }, fx()), /GMB/)
  assert.throws(() => resolveHighPoints(['NLD'], { NLD: ['Q7', 'Q8'] }, fx()), /NLD/)
})

test('rankRows: shared rank on whole m (2000/2000 both #5, next #7), tie order prominence then name', () => {
  const rows = [
    r('Qa', 3000), r('Qb', 2900), r('Qc', 2800), r('Qd', 2500),
    r('Qz', 2000, { name: 'Zeta', prom: 900 }),
    r('Qy', 2000, { name: 'Alpha', prom: 100 }),
    r('Qn', 1900),
  ]
  const out = rankRows(rows)
  assert.deepEqual(out.map((x) => x.qid), ['Qa', 'Qb', 'Qc', 'Qd', 'Qz', 'Qy', 'Qn'])
  const k = byQid(out)
  assert.equal(k.Qz.rank.world, 5)
  assert.equal(k.Qy.rank.world, 5)
  assert.equal(k.Qn.rank.world, 7)
})

test('rankRows: equal height and prominence -> name codepoint order; null prominence last', () => {
  const out = rankRows([
    r('Q3', 1000, { name: 'b', prom: 10 }),
    r('Q2', 1000, { name: 'B', prom: 10 }),
    r('Q1', 1000, { name: 'A', prom: null }),
  ])
  assert.deepEqual(out.map((x) => x.qid), ['Q2', 'Q3', 'Q1'])
})

test('rankRows: border peak ranked in both countries; no-country peak has no country rank', () => {
  const out = byQid(rankRows([
    r('Qev', 8849, { countries: ['CHN', 'NPL'], continents: ['Asia'] }),
    r('Qk2', 8611, { countries: ['CHN', 'PAK'], continents: ['Asia'] }),
    r('Qvin', 4892, { countries: [], continents: ['Antarctica'] }),
  ]))
  assert.deepEqual(out.Qev.rank.country, { CHN: 1, NPL: 1 })
  assert.deepEqual(out.Qk2.rank.country, { CHN: 2, PAK: 1 })
  assert.deepEqual(out.Qk2.rank.continent, { Asia: 2 })
  assert.deepEqual(out.Qvin.rank.country, {})
  assert.deepEqual(out.Qvin.rank.continent, { Antarctica: 1 })
  assert.equal(out.Qvin.rank.world, 3)
})

test('challengeMembership: hp, seven (bass+messner), 8000, my10', () => {
  const my = Array.from({ length: 11 }, (_, i) => r(`Qm${i}`, 4000 - i * 100, { countries: ['MYS'] }))
  const rows = rankRows([
    r('Qev', 8849, { countries: ['NPL'] }), r('Qman', 8163, { countries: ['NPL'] }), r('Qlow', 7999, { countries: ['NPL'] }),
    r('Qkos', 2228, { countries: ['AUS'] }), r('Qcar', 4884, { countries: ['IDN'] }),
    ...my,
  ])
  const fixes = fx({ challenges: { seven: { bass: ['Qev', 'Qkos'], messner: ['Qev', 'Qcar'] } } })
  const { challenges, rows: out } = challengeMembership(rows, { NPL: 'Qev', AUS: 'Qkos', MYS: 'Qm0' }, fixes)
  assert.deepEqual(challenges.hp, { AUS: 'peak:Qkos', MYS: 'peak:Qm0', NPL: 'peak:Qev' })
  assert.deepEqual([...challenges.seven.bass].sort(), ['peak:Qev', 'peak:Qkos'])
  assert.deepEqual([...challenges.seven.messner].sort(), ['peak:Qcar', 'peak:Qev'])
  assert.deepEqual(challenges['8000'], ['peak:Qev', 'peak:Qman'])
  assert.deepEqual(challenges.my10, my.slice(0, 10).map((x) => x.id))
  const k = byQid(out)
  assert.deepEqual(k.Qev.highPointOf, ['NPL'])
  assert.ok(k.Qev.challenges.includes('hp') && k.Qev.challenges.includes('seven') && k.Qev.challenges.includes('8000'))
  assert.ok(k.Qm9.challenges.includes('my10'))
  assert.ok(!k.Qm10.challenges.includes('my10'))
  assert.deepEqual(k.Qlow.challenges, [])
  assert.deepEqual(k.Qlow.highPointOf, [])
})

test('checkMy: ok when every MY >= 1000 row matches; fails on missing or different height', () => {
  const rows = [r('Q1', 4095, { countries: ['MYS'] }), r('Q2', 2187, { countries: ['MYS'] }), r('Q3', 900, { countries: ['MYS'] }), r('Q4', 3000, { countries: ['IDN'] })]
  const ok = { Q1: { name: 'Kinabalu', height: 4095, source: 'x', checked: '2026-12-05' }, Q2: { name: 'Tahan', height: 2187, source: 'x', checked: '2026-12-05' } }
  assert.deepEqual(checkMy(rows, ok), [])
  const missing = checkMy(rows, { Q1: ok.Q1 })
  assert.equal(missing.length, 1)
  assert.match(missing[0], /Q2/)
  const diff = checkMy(rows, { ...ok, Q2: { ...ok.Q2, height: 2190 } })
  assert.equal(diff.length, 1)
  assert.match(diff[0], /Q2/)
})

test('missingIds reports previous ids no longer present, sorted', () => {
  assert.deepEqual(missingIds(['peak:Q9', 'peak:Q1', 'peak:Q5'], [r('Q1', 1000)]), ['peak:Q5', 'peak:Q9'])
  assert.deepEqual(missingIds([], [r('Q1', 1000)]), [])
})

const PEAK_KEYS = ['id', 'name', 'height', 'prominence', 'lat', 'lon', 'countries', 'continents', 'range', 'source', 'rank', 'challenges', 'highPointOf']

const input = () => ({
  bindings: [
    b('Q2', 'Second', { height: 2000.4, prom: 700, lon: 101, lat: 4, iso3: 'MYS', continent: 'Q48' }),
    b('Q1', 'First', { height: 4095.2, prom: 4095, lon: 116.55833, lat: 6.07528, iso3: 'MYS', continent: 'Q48', range: 'Crocker' }),
    b('Q3', 'Border', { height: 3000, prom: 1000, lon: 100, lat: 5, iso3: 'THA', continent: 'Q48' }),
    b('Q3', 'Border', { height: 3000, prom: 1000, lon: 100, lat: 5, iso3: 'MYS', continent: 'Q48' }),
    b('Q4', 'Ice', { height: 4892, prom: 4892, lon: -85.6, lat: -78.5, continent: 'Q51' }),
    b('Q5', 'Range', { height: 5000, prom: 3000, lon: 1, lat: 1, iso3: 'THA', continent: 'Q48', cls: 'Q46831' }),
  ],
  isos: ['MYS', 'THA'],
  hpCandidates: { MYS: ['Q1'], THA: ['Q3'] },
  fixes: fx({
    excludeClasses: ['Q46831'],
    myChecks: {
      Q1: { name: 'First', height: 4095, source: 'test', checked: '2026-12-05' },
      Q2: { name: 'Second', height: 2000, source: 'test', checked: '2026-12-05' },
      Q3: { name: 'Border', height: 3000, source: 'test', checked: '2026-12-05' },
    },
  }),
  prevIds: ['peak:Q1'],
  fetched: '2026-12-05',
})

test('buildAsset: full pipeline shape, credit, order, excluded class', () => {
  const { asset, json } = buildAsset(input())
  assert.equal(asset.credit, 'Mountain data: Wikidata (wikidata.org), CC0')
  assert.equal(asset.wikidataFetched, '2026-12-05')
  assert.deepEqual(asset.peaks.map((x) => x.id), ['peak:Q4', 'peak:Q1', 'peak:Q3', 'peak:Q2'])
  for (const p of asset.peaks) assert.deepEqual(Object.keys(p), PEAK_KEYS)
  assert.deepEqual(asset.challenges.hp, { MYS: 'peak:Q1', THA: 'peak:Q3' })
  assert.deepEqual(JSON.parse(json), asset)
})

test('serialise: one peak per line, trailing newline', () => {
  const { asset } = buildAsset(input())
  const s = serialise(asset)
  assert.ok(s.endsWith('\n'))
  const peakLines = s.split('\n').filter((l) => l.includes('"id":"peak:'))
  assert.equal(peakLines.length, asset.peaks.length)
  assert.deepEqual(JSON.parse(s), asset)
})

test('buildAsset twice is byte-equal, also with shuffled binding order', () => {
  const a = buildAsset(input()).json
  const i2 = input()
  i2.bindings.reverse()
  assert.equal(buildAsset(input()).json, a)
  assert.equal(buildAsset(i2).json, a)
})

test('buildAsset fails when a previous id is missing', () => {
  assert.throws(() => buildAsset({ ...input(), prevIds: ['peak:Q1', 'peak:Q999'] }), /Q999/)
})

test('buildAsset fails when a MY check is missing', () => {
  const i = input()
  delete i.fixes.myChecks.Q2
  assert.throws(() => buildAsset(i), /Q2/)
})
