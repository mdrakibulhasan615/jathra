// Builds assets/geo/countries.v1.json from Natural Earth 50m (T-009, D19).
// Run: node scripts/build_countries.mjs   (offline, no packages, deterministic)
import { readFileSync, writeFileSync } from 'node:fs';
import { createHash } from 'node:crypto';

const SRC = 'assets/m0/ne_50m_admin_0_countries.geojson';
const OUT = 'assets/geo/countries.v1.json';
const CENTERS_OUT = 'assets/geo/country_centers.v1.json'; // {iso3: [lon, lat, zoom]} for search (T-020)

// 193 UN member states (ISO3). Typed by hand: NE has no UN flag.
const UN = `AFG ALB DZA AND AGO ATG ARG ARM AUS AUT AZE BHS BHR BGD BRB BLR BEL BLZ BEN BTN BOL BIH BWA BRA BRN BGR BFA BDI
CPV KHM CMR CAN CAF TCD CHL CHN COL COM COG COD CRI CIV HRV CUB CYP CZE DNK DJI DMA DOM ECU EGY SLV GNQ ERI EST SWZ ETH
FJI FIN FRA GAB GMB GEO DEU GHA GRC GRD GTM GIN GNB GUY HTI HND HUN ISL IND IDN IRN IRQ IRL ISR ITA JAM JPN JOR KAZ KEN
KIR PRK KOR KWT KGZ LAO LVA LBN LSO LBR LBY LIE LTU LUX MDG MWI MYS MDV MLI MLT MHL MRT MUS MEX FSM MDA MCO MNG MNE MAR
MOZ MMR NAM NRU NPL NLD NZL NIC NER NGA MKD NOR OMN PAK PLW PAN PNG PRY PER PHL POL PRT QAT ROU RUS RWA KNA LCA VCT WSM
SMR STP SAU SEN SRB SYC SLE SGP SVK SVN SLB SOM ZAF SSD ESP LKA SDN SUR SWE CHE SYR TJK TZA THA TLS TGO TON TTO TUN TUR
TKM TUV UGA UKR ARE GBR USA URY UZB VUT VEN VNM YEM ZMB ZWE`.split(/\s+/);
const OBSERVER = ['VAT', 'PSE'];
const EXTRA_COUNTED = ['TWN', 'KOS']; // developer decision D19
// NE puts MDV, MUS, SYC in "Seven seas (open ocean)", not a continent. CYP is set to Europe (EU member).
const CONTINENT_FIX = {
  MDV: 'Asia', MUS: 'Africa', SYC: 'Africa', CYP: 'Europe',
  ATF: 'Africa', HMD: 'Oceania', IOT: 'Asia', SGS: 'South America', SHN: 'Africa', // territories
};

function fail(msg) {
  console.error(`build_countries: ${msg}`);
  process.exit(1);
}

// Same rule as iso3Of in lib/app/map/country_layer.dart.
function iso3Of(p) {
  for (const k of ['ISO_A3', 'ADM0_A3']) {
    const v = p[k];
    if (typeof v === 'string' && v.length === 3 && v !== '-99') return v;
  }
  return null;
}

const ne = JSON.parse(readFileSync(SRC, 'utf8'));
const byId = new Map();
for (const f of ne.features) {
  const id = iso3Of(f.properties);
  if (!id) continue;
  if (byId.has(id)) fail(`duplicate id ${id}`);
  byId.set(id, f.properties);
}

const un = new Set(UN);
if (un.size !== UN.length) fail('duplicate code in the UN list');
if (UN.length !== 193) fail(`UN list has ${UN.length} codes, need 193`);
const missing = [...UN, ...OBSERVER, ...EXTRA_COUNTED].filter((c) => !byId.has(c));
if (missing.length) fail(`not found in the NE file: ${missing.join(' ')}`);

const rows = [...byId.keys()].sort().map((iso3) => {
  const p = byId.get(iso3);
  const un_member = un.has(iso3);
  const observer = OBSERVER.includes(iso3);
  const counts_by_default = un_member || observer || EXTRA_COUNTED.includes(iso3);
  return {
    iso3,
    name: p.NAME ?? iso3,
    continent: CONTINENT_FIX[iso3] ?? p.CONTINENT,
    un_member,
    observer,
    territory: !counts_by_default ? iso3 !== 'ATA' : EXTRA_COUNTED.includes(iso3),
    counts_by_default,
  };
});

const bad = rows.filter((r) => /seven seas/i.test(r.continent)).map((r) => r.iso3);
if (bad.length) fail(`rows keep the continent "Seven seas": ${bad.join(' ')}; add them to CONTINENT_FIX`);

const n = rows.filter((r) => r.counts_by_default).length;
if (n !== 197) fail(`counts_by_default is ${n}, need 197`);

const centers = rows.map(({ iso3 }) => {
  const p = byId.get(iso3);
  // NE label point: inside the main land, so no overseas-bbox or 180° problems.
  if (![p.LABEL_X, p.LABEL_Y, p.MIN_LABEL].every(Number.isFinite)) fail(`no label point for ${iso3}`);
  const zoom = Math.min(7, Math.max(2, p.MIN_LABEL + 0.5));
  return `"${iso3}":[${+p.LABEL_X.toFixed(4)},${+p.LABEL_Y.toFixed(4)},${+zoom.toFixed(1)}]`;
});
const centersText = '{\n' + centers.join(',\n') + '\n}\n'; // rows are sorted, so the keys are sorted
writeFileSync(CENTERS_OUT, centersText);

const text = '[\n' + rows.map((r) => ' ' + JSON.stringify(r)).join(',\n') + '\n]\n';
writeFileSync(OUT, text);
console.log(`${rows.length} rows, ${n} counted, sha256 ${createHash('sha256').update(text).digest('hex')}`);
console.log(`${centers.length} centers, sha256 ${createHash('sha256').update(centersText).digest('hex')}`);
