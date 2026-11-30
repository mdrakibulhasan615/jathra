// Old-to-new area id pairs for a data update (T-018, CITY-08).
// Area = { id, name, centroid: [lon, lat] }. Pure functions, no IO.
// Limit: matching by name + nearest centroid cannot follow a split or a merge.
// Those areas go to unmatchedOld / unmatchedNew / ambiguous for a human decision.

const AMBIGUOUS_RATIO = 1.25

const byId = (a, b) => (a.id < b.id ? -1 : a.id > b.id ? 1 : 0)
const dist = (a, b) => Math.hypot(a.centroid[0] - b.centroid[0], a.centroid[1] - b.centroid[1])
const ambiguousPair = (d) => d.length > 1 && d[1] <= d[0] * AMBIGUOUS_RATIO

export function matchAreas(oldAreas, newAreas, { maxDistDeg = 0.05 } = {}) {
  const olds = [...oldAreas].sort(byId)
  const news = [...newAreas].sort(byId)
  // Candidate pairs: equal name, within the distance limit.
  const cand = []
  for (const o of olds) for (const n of news) {
    if (o.name === n.name) {
      const d = dist(o, n)
      if (d <= maxDistDeg) cand.push({ o: o.id, n: n.id, d })
    }
  }
  const ranked = (key) => {
    const m = new Map()
    for (const c of cand) (m.get(c[key]) ?? m.set(c[key], []).get(c[key])).push(c)
    for (const l of m.values()) l.sort((a, b) => a.d - b.d || (a.o < b.o ? -1 : a.o > b.o ? 1 : a.n < b.n ? -1 : 1))
    return m
  }
  const byOld = ranked('o'), byNew = ranked('n')
  // An old area is ambiguous when its own candidates, or the candidates of its best new area, are close.
  const ambiguous = new Set()
  for (const [o, l] of byOld) if (ambiguousPair(l.map((c) => c.d))) ambiguous.add(o)
  for (const l of byNew.values()) if (ambiguousPair(l.map((c) => c.d))) for (const c of l) if (c.d <= l[0].d * AMBIGUOUS_RATIO) ambiguous.add(c.o) // merge: all close olds
  const usedOld = new Set(), usedNew = new Set(), legacy = {}
  const pairs = [...cand].sort((a, b) => a.d - b.d || (a.o < b.o ? -1 : a.o > b.o ? 1 : a.n < b.n ? -1 : 1))
  for (const c of pairs) {
    if (ambiguous.has(c.o) || usedOld.has(c.o) || usedNew.has(c.n)) continue
    usedOld.add(c.o); usedNew.add(c.n)
    if (c.o !== c.n) legacy[c.o] = c.n
  }
  const sortedLegacy = Object.fromEntries(Object.entries(legacy).sort(([a], [b]) => (a < b ? -1 : 1)))
  return {
    legacy: sortedLegacy,
    unmatchedOld: olds.filter((o) => !usedOld.has(o.id) && !ambiguous.has(o.id)).map((o) => o.id),
    unmatchedNew: news.filter((n) => !usedNew.has(n.id)).map((n) => n.id),
    ambiguous: [...ambiguous].sort(),
  }
}

/** oldMap: oldOld->old (previous asset). newMap: old->new (this import). Returns oldOld->new. */
export function composeLegacy(oldMap, newMap) {
  const out = {}
  for (const [k, v] of Object.entries(oldMap)) out[k] = Object.hasOwn(newMap, v) ? newMap[v] : v
  Object.assign(out, newMap)
  return Object.fromEntries(Object.entries(out).filter(([k, v]) => k !== v).sort(([a], [b]) => (a < b ? -1 : 1)))
}
