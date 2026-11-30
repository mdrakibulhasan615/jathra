// Overlap guard for clip_adm2.mjs: intersection area of every pair of shapes.
import pc from 'polygon-clipping'
import { ringArea } from './common.mjs'

const polyArea = (p) => Math.abs(ringArea(p[0])) - p.slice(1).reduce((s, h) => s + Math.abs(ringArea(h)), 0)
const bbox = (m) => {
  const b = [Infinity, Infinity, -Infinity, -Infinity]
  for (const [x, y] of m.flat(2)) { b[0] = Math.min(b[0], x); b[1] = Math.min(b[1], y); b[2] = Math.max(b[2], x); b[3] = Math.max(b[3], y) }
  return b
}

/** Pairs [i, j, area] of MultiPolygons that overlap by more than [max] deg2. */
export function overlapPairs(shapes, max = 1e-9) {
  const boxes = shapes.map((m) => (m.length ? bbox(m) : null))
  const bad = []
  for (let i = 0; i < shapes.length; i++) {
    for (let j = i + 1; j < shapes.length; j++) {
      const a = boxes[i], b = boxes[j]
      if (!a || !b || a[0] >= b[2] || b[0] >= a[2] || a[1] >= b[3] || b[1] >= a[3]) continue
      const area = pc.intersection(shapes[i], shapes[j]).reduce((s, p) => s + polyArea(p), 0)
      if (area > max) bad.push([i, j, area])
    }
  }
  return bad
}
