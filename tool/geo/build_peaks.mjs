// Builds assets/geo/peaks.v1.json from Wikidata (T-032). Run: node tool/geo/build_peaks.mjs [--refresh]
// Raw SPARQL responses are cached in tool/geo/raw/wikidata/ (git-ignored); --refresh fetches again.
// Without --refresh a rerun reads only the cache, so the output is byte-equal.
// Pure logic: peaks.mjs. Hand fixes: peaks_fixes.json (applied every run).
import { existsSync, mkdirSync, readFileSync, readdirSync, writeFileSync } from 'node:fs'
import { join } from 'node:path'
import { ASSETS, RAW, ROOT, die, recordSource, sha256, today } from './common.mjs'
import { CREDIT, buildAsset } from './peaks.mjs'

const ENDPOINT = 'https://query.wikidata.org/sparql'
const UA = 'JathraPeakBuild/1.0 (offline data build script; Node fetch)'
const CACHE = join(RAW, 'wikidata')
const OUT = 'peaks.v1.json'
const refresh = process.argv.includes('--refresh')
const sleep = (ms) => new Promise((r) => setTimeout(r, ms))
const QID = /^Q\d+$/

let lastCall = 0
const fetchDates = new Set()

/** Runs [query] on WDQS, or reads the cached answer. Returns the bindings array. */
async function sparql(name, query) {
  const file = join(CACHE, `${name}-${sha256(query).slice(0, 12)}.json`)
  if (!refresh && existsSync(file)) {
    fetchDates.add(JSON.parse(readFileSync(`${file.slice(0, -5)}.meta.json`, 'utf8')).fetchDate)
    return bindingsOf(readFileSync(file), name)
  }
  for (let attempt = 0; ; attempt++) {
    await sleep(Math.max(0, lastCall + 1000 - Date.now())) // sequential, 1 s gap
    lastCall = Date.now()
    let res
    try {
      res = await fetch(ENDPOINT, {
        method: 'POST',
        headers: { 'User-Agent': UA, Accept: 'application/sparql-results+json', 'Content-Type': 'application/x-www-form-urlencoded' },
        body: new URLSearchParams({ query }),
        signal: AbortSignal.timeout(120_000),
      })
    } catch (e) {
      if (attempt >= 3) die(`${name}: ${e.message}`)
      await sleep(5000 * (attempt + 1))
      continue
    }
    if (res.ok) {
      const buf = Buffer.from(await res.arrayBuffer())
      const bindings = bindingsOf(buf, name)
      mkdirSync(CACHE, { recursive: true })
      writeFileSync(file, buf)
      const fetchDate = today()
      writeFileSync(`${file.slice(0, -5)}.meta.json`, JSON.stringify({ fetchDate, endpoint: ENDPOINT, querySha256: sha256(query) }, null, 2) + '\n')
      fetchDates.add(fetchDate)
      return bindings
    }
    if (attempt >= 3 || ![429, 500, 502, 503, 504].includes(res.status)) die(`${name}: HTTP ${res.status}`)
    const ra = Number(res.headers.get('retry-after'))
    await sleep(Number.isFinite(ra) && ra > 0 ? Math.min(ra, 300) * 1000 : 5000 * (attempt + 1))
  }
}

function bindingsOf(buf, name) {
  let j
  try { j = JSON.parse(buf.toString('utf8')) } catch (e) { die(`${name}: not JSON: ${e.message}`) }
  if (!Array.isArray(j?.results?.bindings)) die(`${name}: no results.bindings`)
  return j.results.bindings
}

const qidOf = (b) => /Q\d+$/.exec(b?.value ?? '')?.[0]
const values = (qids) => qids.map((q) => `wd:${q}`).join(' ')

// --- inputs ---
const countries = JSON.parse(readFileSync(join(ASSETS, 'countries.v1.json'), 'utf8'))
const isos = countries.filter((c) => c.counts_by_default).map((c) => c.iso3).sort()
if (isos.length !== 197) die(`expected 197 default countries, got ${isos.length}`)
const known = new Set(countries.map((c) => c.iso3))
const fixes = JSON.parse(readFileSync(join(ROOT, 'tool', 'geo', 'peaks_fixes.json'), 'utf8'))
const fixQids = [
  ...(fixes.include ?? []), ...(fixes.challenges?.seven?.bass ?? []), ...(fixes.challenges?.seven?.messner ?? []),
  ...(fixes.challenges?.['8000'] ?? []),
  ...Object.values(fixes.highPoints ?? {}).map((h) => (typeof h === 'string' ? h : h.qid)),
]
for (const q of fixQids) if (!QID.test(q)) die(`bad QID in fixes: ${q}`)
const toApp = fixes.countryIso ?? {} // Wikidata P298 -> app iso3 (Kosovo XKS -> KOS)
const toWd = Object.fromEntries(Object.entries(toApp).map(([w, a]) => [a, w]))

// --- queries ---
const promIds = []
for (const [lo, hi] of [[599.5, 1500], [1500, 3000], [3000, null]]) {
  const b = await sparql(`prom-${lo}`, `SELECT DISTINCT ?item WHERE {
  ?item p:P2660 ?s . ?s a wikibase:BestRank ; psn:P2660/wikibase:quantityAmount ?p .
  FILTER(?p >= ${lo}${hi === null ? '' : ` && ?p < ${hi}`})
}`)
  promIds.push(...b.map((x) => qidOf(x.item)).filter(Boolean))
}

const hpBindings = await sparql('highpoints', `SELECT DISTINCT ?iso ?hp WHERE {
  VALUES ?iso { ${isos.map((i) => `"${toWd[i] ?? i}"`).join(' ')} }
  ?c wdt:P298 ?iso ; wdt:P610 ?hp .
  FILTER NOT EXISTS { ?c wdt:P576 ?end }
}`)
const hpCandidates = {}
for (const x of hpBindings) {
  const iso = toApp[x.iso.value] ?? x.iso.value
  const q = qidOf(x.hp)
  if (q) (hpCandidates[iso] ??= []).push(q)
}

const myIds = (await sparql('my1000', `SELECT DISTINCT ?item WHERE {
  ?item wdt:P17 wd:Q833 ; p:P2044 ?s . ?s a wikibase:BestRank ; psn:P2044/wikibase:quantityAmount ?h .
  FILTER(?h >= 999.5)
}`)).map((x) => qidOf(x.item)).filter(Boolean)

// Fix QIDs get their own batches, so editing the fixes file does not refetch the main batches.
const mainIds = [...new Set([...promIds, ...myIds, ...Object.values(hpCandidates).flat()])].sort()
const fixOnly = [...new Set(fixQids)].filter((q) => !mainIds.includes(q)).sort()
const batches = []
for (const [tag, list] of [['details', mainIds], ['details-fix', fixOnly]]) {
  for (let i = 0; i < list.length; i += 250) batches.push([`${tag}-${String(i / 250).padStart(3, '0')}`, list.slice(i, i + 250)])
}
// Three small queries per batch: one query with all OPTIONALs and labels times out (504).
const label = (v, s) => `OPTIONAL { ${s} rdfs:label ?${v}En FILTER(LANG(?${v}En) = "en") }
  OPTIONAL { ${s} rdfs:label ?${v}Mul FILTER(LANG(?${v}Mul) = "mul") }
  BIND(COALESCE(?${v}En, ?${v}Mul) AS ?${v})`
const bindings = []
for (const [name, batch] of batches) {
  bindings.push(...await sparql(`${name}-a`, `SELECT ?item ?itemLabel ?height ?prom ?coord WHERE {
  VALUES ?item { ${values(batch)} }
  OPTIONAL { ?item p:P2044 ?hs . ?hs a wikibase:BestRank ; psn:P2044/wikibase:quantityAmount ?height }
  OPTIONAL { ?item p:P2660 ?ps . ?ps a wikibase:BestRank ; psn:P2660/wikibase:quantityAmount ?prom }
  OPTIONAL { ?item wdt:P625 ?coord }
  ${label('itemLabel', '?item')}
}`))
  // optimizer "None": the default plan for the P17 join times out on some batches.
  bindings.push(...await sparql(`${name}-b`, `SELECT ?item ?iso3 ?continent ?class ?partOf WHERE {
  VALUES ?item { ${values(batch)} }
  hint:Query hint:optimizer "None" .
  OPTIONAL {
    ?item p:P17 ?cs . ?cs ps:P17 ?c . ?c wdt:P298 ?iso3 .
    FILTER NOT EXISTS { ?cs wikibase:rank wikibase:DeprecatedRank }
    FILTER NOT EXISTS { ?cs pq:P582 ?until }
    FILTER NOT EXISTS { ?c wdt:P576 ?end }
  }
  OPTIONAL { ?item wdt:P30 ?continent }
  OPTIONAL { ?item wdt:P31 ?class }
  OPTIONAL { ?item wdt:P361 ?partOf }
}`))
  bindings.push(...await sparql(`${name}-c`, `SELECT ?item ?rangeLabel WHERE {
  VALUES ?item { ${values(batch)} }
  ?item wdt:P4552 ?range .
  ${label('rangeLabel', '?range')}
}`))
  // Fallback name for items with no en/mul label: lowest label in any language (deterministic).
  const named = new Set(bindings.filter((x) => x.itemLabel).map((x) => x.item.value))
  for (const x of await sparql(`${name}-d`, `SELECT ?item (MIN(STR(?l)) AS ?anyLabel) WHERE {
  VALUES ?item { ${values(batch)} }
  ?item rdfs:label ?l .
} GROUP BY ?item`)) {
    if (x.anyLabel && !named.has(x.item.value)) bindings.push({ item: x.item, itemLabel: x.anyLabel })
  }
}
// Map Wikidata country codes to app ids; drop codes the app does not know.
for (const x of bindings) {
  if (!x.iso3) continue
  const iso = toApp[x.iso3.value] ?? x.iso3.value
  if (known.has(iso)) x.iso3 = { value: iso }
  else delete x.iso3
}

// Ids are never removed: every id in any earlier peaks.v*.json must still be there.
const prevIds = readdirSync(ASSETS).filter((f) => /^peaks\.v\d+\.json$/.test(f))
  .flatMap((f) => JSON.parse(readFileSync(join(ASSETS, f), 'utf8')).peaks.map((p) => p.id))

const fetched = [...fetchDates].sort()[0]
let result
try {
  result = buildAsset({
    bindings, isos, hpCandidates, prevIds, fetched,
    fixes: { ...fixes, countryContinent: Object.fromEntries(countries.map((c) => [c.iso3, c.continent])) },
  })
} catch (e) { die(e.message) }
const { json, asset, conflicts } = result

writeFileSync(join(ASSETS, OUT), json)
writeFileSync(join(CACHE, 'conflicts.txt'), conflicts.map((c) => `${c.qid}\t${c.name}\t${c.field}\t${c.values.join(' | ')}`).join('\n') + '\n')
recordSource(OUT, {
  url: ENDPOINT,
  licence: 'CC0 1.0 (Wikidata)',
  fetchDate: fetched,
  peakCount: asset.peaks.length,
  heightConflicts: conflicts.length,
  fixes: 'tool/geo/peaks_fixes.json',
  assetSha256: sha256(Buffer.from(json)),
  credit: CREDIT,
})
console.log(`${OUT}: ${asset.peaks.length} peaks, ${conflicts.length} height conflicts (raw/wikidata/conflicts.txt), fetched ${fetched}`)
