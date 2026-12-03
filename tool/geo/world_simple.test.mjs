// Run: node --test tool/geo/   (T-021: scripts/build_world_simple.mjs is deterministic and in size)
import { test } from 'node:test'
import assert from 'node:assert/strict'
import { execFileSync } from 'node:child_process'
import { readFileSync } from 'node:fs'
import { createHash } from 'node:crypto'

const OUT = 'assets/geo/world_simple.v1.json'
const run = () => {
  execFileSync(process.execPath, ['scripts/build_world_simple.mjs'], { stdio: 'pipe' })
  const buf = readFileSync(OUT)
  return { sha: createHash('sha256').update(buf).digest('hex'), kb: buf.length / 1024 }
}

test('two runs give the same sha256; size 80-250 KB', () => {
  const a = run()
  const b = run()
  assert.equal(a.sha, b.sha)
  assert.ok(a.kb >= 80 && a.kb <= 250, `size ${a.kb} KB`)
})
