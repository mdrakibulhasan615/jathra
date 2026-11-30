// Run: node --test tool/geo/
// Assumed API (tool/geo/legacy_ids.mjs):
//   matchAreas(oldAreas, newAreas, {maxDistDeg = 0.05}) -> {legacy, unmatchedOld, unmatchedNew, ambiguous}
//     area = {id, name, centroid: [lon, lat]}
//     legacy = {oldId: newId} only where id differs; unmatchedOld/unmatchedNew = sorted arrays of ids;
//     ambiguous = sorted array of old ids (not in legacy).
//   composeLegacy(oldMap, newMap) -> {oldOldId: newId}
//     oldMap = legacy_ids of the previous asset (oldOld->old); newMap = pairs of this import (old->new).
import { test } from 'node:test'
import assert from 'node:assert/strict'
import { matchAreas, composeLegacy } from './legacy_ids.mjs'

const a = (id, name, lon, lat) => ({ id, name, centroid: [lon, lat] })

test('moved centroid pairs and lists the id change', () => {
  const r = matchAreas([a('o1', 'Kuching', 110, 1)], [a('n1', 'Kuching', 110.001, 1.001)])
  assert.deepEqual(r.legacy, { o1: 'n1' })
  assert.deepEqual([r.unmatchedOld, r.unmatchedNew, r.ambiguous], [[], [], []])
})

test('same id is not written to legacy', () => {
  const r = matchAreas([a('s', 'Miri', 114, 4)], [a('s', 'Miri', 114, 4)])
  assert.deepEqual(r.legacy, {})
  assert.deepEqual([r.unmatchedOld, r.unmatchedNew, r.ambiguous], [[], [], []])
})

test('renamed area is unmatched on both sides, not guessed', () => {
  const r = matchAreas([a('o1', 'Old Name', 110, 1)], [a('n1', 'New Name', 110, 1)])
  assert.deepEqual(r.legacy, {})
  assert.deepEqual(r.unmatchedOld, ['o1'])
  assert.deepEqual(r.unmatchedNew, ['n1'])
})

test('removed area is unmatched old; new area is unmatched new', () => {
  const r = matchAreas(
    [a('o1', 'Keep', 1, 1), a('o2', 'Gone', 2, 2)],
    [a('n1', 'Keep', 1, 1.001), a('n3', 'Fresh', 3, 3)],
  )
  assert.deepEqual(r.legacy, { o1: 'n1' })
  assert.deepEqual(r.unmatchedOld, ['o2'])
  assert.deepEqual(r.unmatchedNew, ['n3'])
})

test('same name but beyond the distance limit is not paired', () => {
  const r = matchAreas([a('o1', 'Kota', 100, 1)], [a('n1', 'Kota', 100.2, 1)])
  assert.deepEqual(r.legacy, {})
  assert.deepEqual(r.unmatchedOld, ['o1'])
  assert.deepEqual(r.unmatchedNew, ['n1'])
  const wide = matchAreas([a('o1', 'Kota', 100, 1)], [a('n1', 'Kota', 100.2, 1)], { maxDistDeg: 0.5 })
  assert.deepEqual(wide.legacy, { o1: 'n1' })
})

test('duplicate names pair one-to-one by distance', () => {
  const r = matchAreas(
    [a('o1', 'Kota', 100, 1), a('o2', 'Kota', 101, 1)],
    [a('n2', 'Kota', 101.001, 1), a('n1', 'Kota', 100.001, 1)],
  )
  assert.deepEqual(r.legacy, { o1: 'n1', o2: 'n2' })
  assert.deepEqual(r.ambiguous, [])
})

test('ambiguous: second best within 1.25x of best is listed, not guessed', () => {
  const r = matchAreas(
    [a('o1', 'Kota', 100, 1)],
    [a('n1', 'Kota', 100.010, 1), a('n2', 'Kota', 99.9885, 1)],
  )
  assert.deepEqual(r.legacy, {})
  assert.deepEqual(r.ambiguous, ['o1'])
})

test('not ambiguous when second best is clearly farther', () => {
  const r = matchAreas(
    [a('o1', 'Kota', 100, 1)],
    [a('n1', 'Kota', 100.010, 1), a('n2', 'Kota', 100.040, 1)],
  )
  assert.deepEqual(r.legacy, { o1: 'n1' })
  assert.deepEqual(r.ambiguous, [])
})

test('empty old: all new are unmatched new', () => {
  const r = matchAreas([], [a('n1', 'X', 0, 0)])
  assert.deepEqual(r, { legacy: {}, unmatchedOld: [], unmatchedNew: ['n1'], ambiguous: [] })
})

test('empty new: all old are unmatched old', () => {
  const r = matchAreas([a('o1', 'X', 0, 0)], [])
  assert.deepEqual(r, { legacy: {}, unmatchedOld: ['o1'], unmatchedNew: [], ambiguous: [] })
})

test('chain composition carries old-old ids forward', () => {
  assert.deepEqual(composeLegacy({ oo: 'o1', keep: 'k' }, { o1: 'n1', z: 'zz' }), {
    oo: 'n1',
    keep: 'k',
    o1: 'n1',
    z: 'zz',
  })
  assert.deepEqual(composeLegacy({}, {}), {})
  assert.deepEqual(composeLegacy({ a: 'b' }, {}), { a: 'b' })
})

test('chain composition drops identity pairs', () => {
  assert.deepEqual(composeLegacy({ a: 'b' }, { b: 'a' }), { b: 'a' })
})

test('deterministic with shuffled input', () => {
  const o = [a('o1', 'Kota', 100, 1), a('o2', 'Kota', 101, 1), a('o3', 'Bau', 5, 5), a('o4', 'Gone', 9, 9)]
  const n = [a('n1', 'Kota', 100.001, 1), a('n2', 'Kota', 101.001, 1), a('n3', 'Bau', 5.001, 5), a('n4', 'New', 8, 8)]
  const base = matchAreas(o, n)
  assert.deepEqual(matchAreas([...o].reverse(), [...n].reverse()), base)
  assert.deepEqual(matchAreas([o[2], o[0], o[3], o[1]], [n[3], n[1], n[0], n[2]]), base)
  assert.equal(JSON.stringify(Object.keys(base.legacy)), JSON.stringify(Object.keys(base.legacy).sort()))
})

test('merge: one new area, two close old areas: both ambiguous, new unmatched', () => {
  const r = matchAreas(
    [a('o1', 'Kota', 100.001, 1), a('o2', 'Kota', 99.9989, 1)],
    [a('n', 'Kota', 100, 1)],
  )
  assert.deepEqual(r.legacy, {})
  assert.deepEqual(r.ambiguous, ['o1', 'o2'])
  assert.deepEqual(r.unmatchedNew, ['n'])
  assert.deepEqual(r.unmatchedOld, [])
})
