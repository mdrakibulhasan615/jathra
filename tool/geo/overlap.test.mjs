// Run: node --test tool/geo/
import { test } from 'node:test'
import assert from 'node:assert/strict'
import { overlapPairs } from './overlap.mjs'

const sq = (x, y, s = 1) => [[[[x, y], [x + s, y], [x + s, y + s], [x, y + s], [x, y]]]]

test('overlapping squares fail the guard', () => {
  const bad = overlapPairs([sq(0, 0), sq(0.5, 0)])
  assert.equal(bad.length, 1)
  assert.ok(Math.abs(bad[0][2] - 0.5) < 1e-12)
})

test('touching and apart squares pass the guard', () => {
  assert.deepEqual(overlapPairs([sq(0, 0), sq(1, 0), sq(0, 1), sq(5, 5), []]), [])
})
