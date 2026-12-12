// Pure peak-asset logic (T-032). No I/O, no clock. API contract: header of peaks.test.mjs.
// Input is untrusted SPARQL JSON: only strings and numbers are read, never run.

export const CREDIT = 'Mountain data: Wikidata (wikidata.org), CC0'
const E = 'http://www.wikidata.org/entity/'
// P30 values -> app continent names (assets/geo/countries.v1.json). Other values (Eurasia, Americas) are dropped.
const CONTINENTS = {
  Q15: 'Africa', Q18: 'South America', Q46: 'Europe', Q48: 'Asia', Q49: 'North America',
  Q51: 'Antarctica', Q538: 'Oceania', Q3960: 'Oceania', Q55643: 'Oceania',
}

const qidOf = (b) => (b?.value?.startsWith(E) ? b.value.slice(E.length) : null)
const num = (b) => {
  const n = Number(b?.value)
  return b && Number.isFinite(n) ? n : null
}
const add = (arr, x) => { if (x !== null && x !== undefined && !arr.includes(x)) arr.push(x) }
const cmpStr = (a, b) => (a < b ? -1 : a > b ? 1 : 0)
const sortStr = (a) => [...a].sort(cmpStr)
const r5 = (x) => Math.round(x * 1e5) / 1e5

export function groupBindings(bindings) {
  const g = {}
  for (const b of bindings) {
    const qid = qidOf(b.item)
    if (!qid) continue
    const x = (g[qid] ??= {
      qid, name: null, heights: [], prominences: [], coords: [], countries: [],
      continents: [], ranges: [], classes: [], partOf: [],
    })
    // Label service returns the bare QID when no label exists; a real label wins.
    const label = b.itemLabel?.value
    if (label && (x.name === null || (x.name === qid && label !== qid) || (label !== qid && cmpStr(label, x.name) < 0))) x.name = label
    add(x.heights, num(b.height))
    add(x.prominences, num(b.prom))
    const m = /^Point\(\s*(-?[\d.eE+-]+)\s+(-?[\d.eE+-]+)\s*\)$/.exec(b.coord?.value ?? '')
    if (m && !x.coords.some(([lo, la]) => lo === Number(m[1]) && la === Number(m[2]))) x.coords.push([Number(m[1]), Number(m[2])])
    add(x.countries, b.iso3?.value ?? null)
    add(x.continents, qidOf(b.continent))
    add(x.ranges, b.rangeLabel?.value ?? null)
    add(x.classes, qidOf(b.class))
    add(x.partOf, qidOf(b.partOf))
  }
  return g
}

// fixes.countryContinent (optional, set by the build script, not stored in the fixes file):
// iso3 -> continent name, used when no P30 value maps.
export function normalise(grouped, fixes) {
  const rows = []
  const conflicts = []
  for (const qid of sortStr(Object.keys(grouped))) {
    const x = grouped[qid]
    const hs = [...new Set(x.heights.map(Math.round))].sort((a, b) => a - b)
    let height = hs.length ? hs[hs.length - 1] : null
    if (hs.length > 1) {
      const fix = fixes.peaks?.[qid]?.height
      if (Number.isInteger(fix)) height = fix
      else conflicts.push({ qid, name: x.name ?? qid, field: 'height', values: hs })
    }
    const ps = x.prominences.map(Math.round)
    const [lon, lat] = [...x.coords].sort((a, b) => a[0] - b[0] || a[1] - b[1])[0] ?? [null, null]
    const countries = sortStr(x.countries)
    let continents = [...new Set(x.continents.map((c) => CONTINENTS[c]).filter(Boolean))]
    if (!continents.length) continents = [...new Set(countries.map((c) => fixes.countryContinent?.[c]).filter(Boolean))]
    rows.push({
      qid, id: `peak:${qid}`, name: x.name ?? qid, height,
      prominence: ps.length ? Math.max(...ps) : null,
      lat: lat === null ? null : r5(lat), lon: lon === null ? null : r5(lon),
      countries, continents: sortStr(continents),
      range: x.ranges.length ? sortStr(x.ranges)[0] : null,
      classes: sortStr(x.classes), partOf: sortStr(x.partOf), source: 'wikidata',
    })
  }
  return { rows, conflicts }
}

export function applyFixes(rows, fixes) {
  return rows.map((row) => {
    const f = fixes.peaks?.[row.qid]
    if (!f) return row
    const { note, ...fields } = f // note: human comment only
    return { ...row, ...fields, source: 'wikidata+fix' }
  })
}

export function selectRows(rows, fixes, alwaysIn) {
  const always = new Set(alwaysIn)
  const include = new Set(fixes.include ?? [])
  const exclude = new Set(fixes.exclude ?? [])
  const badClass = new Set(fixes.excludeClasses ?? [])
  return rows.filter((x) => {
    if (always.has(x.qid)) return true
    if (exclude.has(x.qid)) return false
    if (x.classes.some((c) => badClass.has(c))) return false
    return (x.prominence ?? -1) >= 600 || include.has(x.qid) || (x.countries.includes('MYS') && x.height >= 1000)
  })
}

export function dropDoubtfulSubPeaks(rows, alwaysIn) {
  const always = new Set(alwaysIn)
  const h = new Map(rows.map((x) => [x.qid, x.height]))
  return rows.filter((x) => always.has(x.qid) || !x.partOf.some((p) => h.has(p) && h.get(p) > x.height))
}

export function resolveHighPoints(isos, candidates, fixes) {
  const out = {}
  for (const iso of sortStr(isos)) {
    const fix = fixes.highPoints?.[iso]
    const qid = typeof fix === 'string' ? fix : fix?.qid
    if (qid) { out[iso] = qid; continue }
    const c = [...new Set(candidates[iso] ?? [])]
    if (c.length !== 1) throw new Error(`high point ${iso}: ${c.length ? `ambiguous ${sortStr(c).join(',')}` : 'missing'}; add fixes.highPoints.${iso}`)
    out[iso] = c[0]
  }
  return out
}

const order = (a, b) => b.height - a.height
  || (a.prominence === null) - (b.prominence === null)
  || (b.prominence ?? 0) - (a.prominence ?? 0)
  || cmpStr(a.name, b.name)
  || cmpStr(a.id, b.id)

export function rankRows(rows) {
  const sorted = [...rows].sort(order)
  // rank = 1 + count strictly higher; sorted by height desc, so first index of that height + 1.
  const first = new Map()
  const out = []
  const rankIn = (scope, h, i) => {
    const k = `${scope}|${h}`
    if (!first.has(k)) first.set(k, i)
    return first.get(k)
  }
  const counts = new Map()
  for (const x of sorted) {
    const rank = { world: rankIn('w', x.height, out.length) + 1, continent: {}, country: {} }
    for (const [key, list] of [['continent', x.continents], ['country', x.countries]]) {
      for (const s of sortStr(list)) {
        const scope = `${key}:${s}`
        const n = counts.get(scope) ?? 0
        counts.set(scope, n + 1)
        rank[key][s] = rankIn(scope, x.height, n) + 1
      }
    }
    out.push({ ...x, rank })
  }
  return out
}

export function challengeMembership(rows, highPoints, fixes) {
  const hp = {}
  const hpOf = new Map()
  for (const iso of sortStr(Object.keys(highPoints))) {
    hp[iso] = `peak:${highPoints[iso]}`
    hpOf.set(highPoints[iso], [...(hpOf.get(highPoints[iso]) ?? []), iso])
  }
  const ids = (qids) => sortStr(new Set((qids ?? []).map((q) => `peak:${q}`)))
  const challenges = {
    hp,
    seven: { bass: ids(fixes.challenges?.seven?.bass), messner: ids(fixes.challenges?.seven?.messner) },
    '8000': rows.filter((x) => x.height >= 8000).map((x) => x.id),
    my10: rows.filter((x) => x.countries.includes('MYS')).slice(0, 10).map((x) => x.id),
  }
  const seven = new Set([...challenges.seven.bass, ...challenges.seven.messner])
  const e8 = new Set(challenges['8000'])
  const my10 = new Set(challenges.my10)
  const out = rows.map((x) => {
    const highPointOf = sortStr(hpOf.get(x.qid) ?? [])
    const c = []
    if (e8.has(x.id)) c.push('8000')
    if (highPointOf.length) c.push('hp')
    if (my10.has(x.id)) c.push('my10')
    if (seven.has(x.id)) c.push('seven')
    return { ...x, challenges: c, highPointOf }
  })
  return { challenges, rows: out }
}

export function checkMy(rows, myChecks) {
  const problems = []
  for (const x of rows) {
    if (!x.countries.includes('MYS') || x.height < 1000) continue
    const c = myChecks?.[x.qid]
    if (!c) problems.push(`${x.qid} ${x.name} ${x.height} m: no myChecks entry`)
    else if (c.height !== x.height) problems.push(`${x.qid} ${x.name}: data ${x.height} m, myChecks ${c.height} m`)
    else if (!c.source) problems.push(`${x.qid} ${x.name}: myChecks has no source`)
  }
  return problems
}

export function missingIds(prevIds, rows) {
  const have = new Set(rows.map((x) => x.id))
  return sortStr(new Set(prevIds.filter((id) => !have.has(id))))
}

const sortKeys = (o) => Object.fromEntries(sortStr(Object.keys(o)).map((k) => [k, o[k]]))
const peakOut = (x) => ({
  id: x.id, name: x.name, height: x.height, prominence: x.prominence, lat: x.lat, lon: x.lon,
  countries: x.countries, continents: x.continents, range: x.range, source: x.source,
  rank: { world: x.rank.world, continent: sortKeys(x.rank.continent), country: sortKeys(x.rank.country) },
  challenges: x.challenges, highPointOf: x.highPointOf,
})

export function serialise(asset) {
  const { peaks, ...head } = asset
  const h = JSON.stringify(head)
  const body = peaks.map((p) => JSON.stringify(p)).join(',\n')
  return `${h.slice(0, -1)},"peaks":[\n${body}\n]}\n`
}

export function buildAsset({ bindings, isos, hpCandidates, fixes, prevIds, fetched }) {
  const { rows: norm, conflicts } = normalise(groupBindings(bindings), fixes)
  const fixed = applyFixes(norm, fixes)
  const highPoints = resolveHighPoints(isos, hpCandidates, fixes)
  const alwaysIn = [...new Set([
    ...Object.values(highPoints),
    ...(fixes.challenges?.seven?.bass ?? []), ...(fixes.challenges?.seven?.messner ?? []),
    ...(fixes.challenges?.['8000'] ?? []),
  ])]
  const complete = fixed.filter((x) => Number.isInteger(x.height) && x.lat !== null && x.lon !== null)
  const kept = dropDoubtfulSubPeaks(selectRows(complete, fixes, alwaysIn), alwaysIn)
  const keptIds = new Set(kept.map((x) => x.qid))
  const lost = alwaysIn.filter((q) => !keptIds.has(q))
  if (lost.length) throw new Error(`always-in peaks missing or lack height/coords: ${sortStr(lost).join(', ')}`)
  const { challenges, rows } = challengeMembership(rankRows(kept), highPoints, fixes)
  const e8 = fixes.challenges?.['8000']
  if (e8 && sortStr(challenges['8000']).join() !== sortStr(e8.map((q) => `peak:${q}`)).join()) {
    throw new Error(`8000 list differs from fixes.challenges.8000: ${challenges['8000'].join(', ')}`)
  }
  const missing = missingIds(prevIds, rows)
  if (missing.length) throw new Error(`ids from a previous version missing: ${missing.join(', ')}`)
  const problems = checkMy(rows, fixes.myChecks)
  if (problems.length) throw new Error(`MY checks:\n${problems.join('\n')}`)
  const asset = {
    version: 1, credit: CREDIT, wikidataFetched: fetched,
    totals: { peaks: rows.length },
    challenges: {
      hp: challenges.hp, seven: challenges.seven, '8000': challenges['8000'], my10: challenges.my10,
    },
    peaks: rows.map(peakOut),
  }
  return { json: serialise(asset), asset, conflicts: conflicts.filter((c) => keptIds.has(c.qid)) }
}
