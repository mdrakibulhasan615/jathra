import { test } from 'node:test'
import assert from 'node:assert/strict'
import { gunzipSync, gzipSync } from 'node:zlib'
import { existsSync, mkdtempSync, readFileSync, writeFileSync } from 'node:fs'
import { execFileSync, spawnSync } from 'node:child_process'
import { createHash } from 'node:crypto'
import { fileURLToPath } from 'node:url'
import { tmpdir } from 'node:os'
import { join } from 'node:path'
import { buildLegacy, previousAssetAreas, previousFor } from './legacy_report.mjs'

// Square of side 2 around (cx, cy), flat open ring.
const sq = (cx, cy) => [[cx - 1, cy - 1, cx + 1, cy - 1, cx + 1, cy + 1, cx - 1, cy + 1]]
const asset = (dir, file, areas, legacy_ids = {}) =>
  writeFileSync(join(dir, file), gzipSync(JSON.stringify({ version: 1, legacy_ids, areas })))
const area = (id, name, cx, cy) => ({ id, name, polygons: [[sq(cx, cy)[0]]] })
const as = (id, name, cx, cy) => ({ id, name, centroid: [cx, cy] })

test('previous asset: newest other version, centroid and legacy_ids read', () => {
  const dir = mkdtempSync(join(tmpdir(), 'leg-'))
  asset(dir, 'X_adm2.v1.json.gz', [area('a', 'A', 10, 20)])
  asset(dir, 'X_adm2.v2.json.gz', [area('b', 'B', 30, 40)], { a: 'b' })
  asset(dir, 'X_adm2.v3.json.gz', [])
  asset(dir, 'Y_adm2.v9.json.gz', [])
  const p = previousAssetAreas(dir, 'X_adm2', 'X_adm2.v3.json.gz')
  assert.equal(p.file, 'X_adm2.v2.json.gz')
  assert.deepEqual(p.legacy, { a: 'b' })
  assert.deepEqual(p.areas[0].centroid.map(Math.round), [30, 40])
})

test('no previous asset gives null', () => {
  const dir = mkdtempSync(join(tmpdir(), 'leg-'))
  asset(dir, 'X_adm2.v1.json.gz', [])
  assert.equal(previousAssetAreas(dir, 'X_adm2', 'X_adm2.v1.json.gz'), null)
})

test('buildLegacy composes the chain and reports the lists', () => {
  const prev = [as('b', 'B', 1, 1), as('c', 'C', 5, 5), as('gone', 'G', 9, 9)]
  const next = [as('b2', 'B', 1.001, 1), as('c', 'C', 5, 5), as('new', 'N', 7, 7)]
  const { legacy_ids, report } = buildLegacy(prev, { a: 'b' }, next)
  assert.deepEqual(legacy_ids, { a: 'b2', b: 'b2' })
  assert.deepEqual(report, { paired: 1, unmatchedOld: ['gone'], unmatchedNew: ['new'], ambiguous: [] })
})

test('dead targets are dropped from the composed map', () => {
  // release 1 -> 2 mapped a->b; release 3 deletes b (and c, mapped from d).
  const prev = [as('b', 'B', 1, 1), as('c', 'C', 5, 5)]
  const { legacy_ids } = buildLegacy(prev, { a: 'b', d: 'c' }, [as('z', 'Z', 9, 9)])
  assert.deepEqual(legacy_ids, {})
})

test('same id is the same area: a moved centroid is not reported or remapped', () => {
  const prev = [as('a', 'A', 1, 1), as('b', 'B', 5, 5)]
  const next = [as('a', 'A', 2, 2), as('b', 'B', 5, 5), as('c', 'B', 5.001, 5)]
  const { legacy_ids, report } = buildLegacy(prev, {}, next)
  assert.deepEqual(legacy_ids, {})
  assert.deepEqual(report, { paired: 0, unmatchedOld: [], unmatchedNew: ['c'], ambiguous: [] })
})

const script = fileURLToPath(new URL('./add_legacy_ids.mjs', import.meta.url))
const repoSrc = fileURLToPath(new URL('../../assets/geo/SOURCES.json', import.meta.url))
const hash = () => createHash('sha256').update(readFileSync(repoSrc)).digest('hex')

test('add_legacy_ids writes SOURCES.json next to the asset, not the repo file', () => {
  const before = hash()
  const dir = mkdtempSync(join(tmpdir(), 'leg-'))
  asset(dir, 'X_vor.v1.json.gz', [area('a', 'A', 10, 20)])
  asset(dir, 'X_vor.v2.json.gz', [area('b', 'A', 10.001, 20)])
  writeFileSync(join(dir, 'SOURCES.json'), '{}')
  execFileSync('node', [script, join(dir, 'X_vor.v2.json.gz')])
  const src = JSON.parse(readFileSync(join(dir, 'SOURCES.json'), 'utf8'))
  assert.equal(src['X_vor.v2.json.gz'].legacyIdReport.paired, 1)
  assert.equal(hash(), before)
})

test('corrupt gzip: one-line error, exit 1, nothing written', () => {
  const dir = mkdtempSync(join(tmpdir(), 'leg-'))
  asset(dir, 'X_vor.v1.json.gz', [area('a', 'A', 10, 20)])
  writeFileSync(join(dir, 'X_vor.v2.json.gz'), 'junk')
  const r = spawnSync('node', [script, join(dir, 'X_vor.v2.json.gz')], { encoding: 'utf8' })
  assert.equal(r.status, 1)
  assert.match(r.stderr, /^error: X_vor\.v2\.json\.gz: not a valid gzip asset\n$/)
  assert.equal(existsSync(join(dir, 'SOURCES.json')), false)
  assert.equal(readFileSync(join(dir, 'X_vor.v2.json.gz'), 'utf8'), 'junk')
})

test('previousFor: same-name asset is the previous one and its chain is kept', () => {
  const dir = mkdtempSync(join(tmpdir(), 'leg-'))
  asset(dir, 'X_adm2.v1.json.gz', [area('z', 'Z', 1, 1)])
  asset(dir, 'X_adm2.v2.json.gz', [area('b', 'B', 10, 20)], { a: 'b' })
  const p = previousFor(dir, 'X_adm2', 'X_adm2.v2.json.gz')
  assert.equal(p.file, 'X_adm2.v2.json.gz')
  const { legacy_ids } = buildLegacy(p.areas, p.legacy, [as('b', 'B', 10, 20)])
  assert.deepEqual(legacy_ids, { a: 'b' }) // unchanged data: chain kept
  const moved = buildLegacy(p.areas, p.legacy, [as('c', 'B', 10.001, 20)])
  assert.deepEqual(moved.legacy_ids, { a: 'c', b: 'c' })
  assert.equal(previousFor(dir, 'X_adm2', 'X_adm2.v3.json.gz').file, 'X_adm2.v2.json.gz')
})

test('add_legacy_ids with an explicit previous copy keeps the chain of a rerun', () => {
  const dir = mkdtempSync(join(tmpdir(), 'leg-'))
  asset(dir, 'X_vor.v2.json.gz', [area('b2', 'A', 10.001, 20)])
  asset(dir, 'X_vor.v2.json.gz.prev', [area('b', 'A', 10, 20)], { a: 'b' })
  writeFileSync(join(dir, 'SOURCES.json'), '{}')
  execFileSync('node', [script, join(dir, 'X_vor.v2.json.gz'), join(dir, 'X_vor.v2.json.gz.prev')])
  const out = JSON.parse(gunzipSync(readFileSync(join(dir, 'X_vor.v2.json.gz'))).toString())
  assert.deepEqual(out.legacy_ids, { a: 'b2', b: 'b2' })
})
