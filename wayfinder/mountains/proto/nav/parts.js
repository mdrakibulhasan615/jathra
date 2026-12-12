// D-006 rough nav proto: shared screen builders. Static HTML strings, no app logic.
const P = {
  map:'<path d="M9 4 3 6v14l6-2 6 2 6-2V4l-6 2-6-2zM9 4v14M15 6v14"/>',
  mtn:'<path d="M2 20 9 7l4 7 2-3 7 9z"/>',
  stats:'<path d="M4 20V10M10 20V4M16 20v-7M22 20H2"/>',
  gear:'<circle cx="12" cy="12" r="3"/><path d="M12 2v3M12 19v3M2 12h3M19 12h3M5 5l2 2M17 17l2 2M5 19l2-2M17 7l2-2"/>',
  search:'<circle cx="11" cy="11" r="7"/><path d="m20 20-4-4"/>',
  layers:'<path d="m12 3 9 5-9 5-9-5zM3 13l9 5 9-5"/>',
  locate:'<path d="M3 11 21 3l-8 18-2-8z"/>',
  filter:'<path d="M4 6h16M7 12h10M10 18h4"/>',
  trophy:'<path d="M7 4h10v5a5 5 0 0 1-10 0zM5 5H3a3 3 0 0 0 4 4M19 5h2a3 3 0 0 1-4 4M12 14v4M8 21h8"/>',
};
const ic = (n, s='') => `<svg class="ico ${s}" viewBox="0 0 24 24">${P[n]}</svg>`;

const PEAKS_WORLD = [
  ['Mount Everest','Nepal, China · Mahalangur Himal','8,849'],
  ['K2','Pakistan, China · Karakoram','8,611'],
  ['Kangchenjunga','Nepal, India · Kangchenjunga Himal','8,586'],
  ['Lhotse','Nepal, China · Mahalangur Himal','8,516'],
  ['Makalu','Nepal, China · Mahalangur Himal','8,485'],
  ['Cho Oyu','Nepal, China · Mahalangur Himal','8,188'],
];
const PEAKS_MY = [
  ['Mount Kinabalu','Sabah · Crocker Range','4,095',true],
  ['Mount Trus Madi','Sabah · Trus Madi Range','2,642'],
  ['Mount Murud','Sarawak · Kelabit Highlands','2,423'],
  ['Mount Mulu','Sarawak · Mulu Range','2,376',true],
  ['Mount Tahan','Pahang · Tahan Range','2,187'],
  ['Mount Korbu','Perak · Titiwangsa','2,183'],
];

function rows(peaks){
  return peaks.map(([n,s,h,done],i)=>`<div class="lrow"><div class="rank">${i+1}</div>
    <div class="lmain"><div class="lt">${n} ${done?'<span class="tick">✓</span>':''}</div><div class="ls">${s}</div></div>
    <div class="h">${h}<small> m</small></div></div>`).join('');
}

const pill = (four, on) => {
  const tabs = four ? [['map','Map'],['mtn','Mountains'],['stats','Stats'],['gear','Settings']]
                    : [['map','Map'],['stats','Stats'],['gear','Settings']];
  return `<div class="pill glass ${four?'four':''}">${tabs.map(([i,l])=>
    `<div class="tab ${l===on?'on':''} ${l==='Mountains'&&on!=='Mountains'?'hot':''}">${ic(i)}<span>${l}</span></div>`).join('')}</div>`;
};

const mapBase = (layerBtn, layerOn) => `<div class="map"></div>
  <div class="statcard glass"><div class="label">Countries visited</div>
    <div class="num">12<span class="t"> of 197</span></div><div class="cap2">6.1% of the world · 3 peaks climbed</div></div>
  <div class="rcol">
    <div class="rbtn glass">${ic('search')}</div>
    ${layerBtn?`<div class="rbtn glass ${layerOn?'on':''} hot">${ic('mtn')}</div>`:''}
    <div class="rbtn glass">${ic('layers')}</div>
    <div class="rbtn glass">${ic('locate')}</div>
    <div class="zoom glass"><span>+</span><span>−</span></div></div>`;

const pins = () => `
  <div class="pin" style="left:68%;top:27%"><i></i><span>Everest 8,849</span></div>
  <div class="pin" style="left:58%;top:33%"><i></i><span>K2</span></div>
  <div class="cluster glass" style="left:76%;top:36%">24</div>
  <div class="pin done" style="left:31%;top:76%"><i></i><span>Kinabalu ✓</span></div>
  <div class="cluster glass" style="left:22%;top:52%">9</div>
  <div class="pin" style="left:62%;top:62%"><i></i><span>Puncak Jaya</span></div>`;

const mountainsTab = (seg) => `<div class="map"></div><div class="dim"></div>
  <div class="page">
    <div class="ptitle">Mountains</div>
    <div class="seg glass"><div class="${seg==='peaks'?'on':''}">Peaks</div><div class="${seg==='chal'?'on':''}">Challenges · 4</div></div>
    ${seg==='peaks'?peaksBody():chalBody()}
  </div>`;

const peaksBody = () => `
  <div class="search glass">${ic('search')} Search 3,412 peaks</div>
  <div class="chips"><div class="chip">World</div><div class="chip">Asia</div><div class="chip on">Malaysia</div><div class="chip">${ic('filter','s')} Height, range</div></div>
  <div class="secth"><span class="label">Ranked by height · 2 of 61 climbed</span></div>
  <div class="list glass">${rows(PEAKS_MY)}</div>`;

const chal = (name, sub, done, total) => `<div class="chal glass">
  <div class="ring" style="--p:${Math.round(done/total*100)}"><b>${done}/${total}</b></div>
  <div class="lmain"><div class="lt">${name}</div><div class="ls">${sub}</div></div><div class="arrowc">↗</div></div>`;

const chalBody = () => `
  ${chal('Seven Summits','Highest peak on each continent',1,7)}
  ${chal('The 8,000ers','All 14 peaks above 8,000 m',0,14)}
  ${chal('Malaysia top 10','Ten highest peaks in Malaysia',2,10)}
  ${chal('Volcanoes of Southeast Asia','Twelve active volcanoes',1,12)}
  <div class="secth"><span class="label">Seven Summits · ticked list</span></div>
  <div class="list glass">
    <div class="lrow"><div class="lmain"><div class="lt">Mount Kosciuszko <span class="tick">✓</span></div><div class="ls">Australia · 2,228 m · 3 Jan 2025</div></div></div>
    <div class="lrow"><div class="lmain"><div class="lt">Kilimanjaro</div><div class="ls">Tanzania · 5,895 m</div></div></div>
  </div>`;

const mountainPage = () => `<div class="hero"></div><div class="back glass">‹</div>
  <div class="mbody">
    <div><div class="mname">Mount Kinabalu</div><div class="cap2">Sabah, Malaysia · Crocker Range</div></div>
    <div class="mh">4,095<small> m</small></div>
    <div class="duo"><div class="glass"><div class="bigrank">#1</div><div class="cap2">in Malaysia</div></div>
      <div class="glass"><div class="bigrank">#412</div><div class="cap2">in the world</div></div></div>
    <div class="glass" style="border-radius:24px;padding:16px"><div class="lt"><span class="tick">✓</span> Climbed</div>
      <div class="cap2">14 Mar 2026 · Timpohon Trail</div></div>
    <div class="cap2">Part of: Malaysia top 10 · Volcanoes… (2)</div>
    <div class="btns"><div class="btn s">☆ Wishlist</div><div class="btn p">Log a climb</div></div>
  </div>`;

const mapPreview = () => `<div class="preview raised glass hot">
  <div class="lmain"><div class="lt">Mount Everest</div><div class="ls">Nepal, China · #1 in the world</div></div>
  <div class="h">8,849<small> m</small></div><div class="arrowc">↗</div></div>`;

const sheetPeek = () => `<div class="sheet glass raised hot"><div class="handle"></div>
  <div class="sheet-h"><div><div class="title">Peaks in view · 34</div><div class="cap2">3 climbed · 2 of 4 challenges started</div></div><div class="close">×</div></div>
  <div class="chips"><div class="chip on">Ranked list</div><div class="chip">${ic('trophy','s')} Challenges</div></div></div>`;

const sheetFull = (seg) => `<div class="map"></div><div class="dim"></div>
  <div class="sheet glass raised" style="top:52px;overflow:hidden"><div class="handle"></div>
  <div class="sheet-h"><div class="title">Mountains</div><div class="close">×</div></div>
  <div class="page" style="position:static;padding:0">
    <div class="seg glass"><div class="${seg==='peaks'?'on':''}">Peaks</div><div class="${seg==='chal'?'on':''}">Challenges · 4</div></div>
    ${seg==='peaks'?peaksBody():chalBody()}</div></div>`;

const scr = (cap, note, inner) => `<div class="step"><div class="cap">${cap}</div><div class="note">${note}</div><div class="phone">${inner}</div></div>`;

const OPTIONS = {
  A: { title:'A · 4-item pill: Map, Mountains, Stats, Settings',
    lede:'Mountains is a full tab. The list, the scope chips, and the challenges live there. The map does not show peaks.',
    screens:[
      scr('1 · Map tab','<b>Tap "Mountains"</b> in the pill (4 tabs x 80 dp).', mapBase(false)+pill(true,'Map')),
      scr('2 · Mountains tab · Peaks','Ranked list. Scope chips World / Continent / Country + filter chip. <b>Tap a row</b> → 4.', mountainsTab('peaks')+pill(true,'Mountains')),
      scr('3 · Mountains tab · Challenges','Segment switch. Ring + count per challenge, ticked list below.', mountainsTab('chal')+pill(true,'Mountains')),
      scr('4 · Mountain page','Pushed page over the tab, back = ‹. Pill hidden.', mountainPage()),
    ]},
  B: { title:'B · No new tab: peaks are a map layer',
    lede:'A round map button turns peak pins on. A glass sheet on the map holds the ranked list and the challenges.',
    screens:[
      scr('1 · Map, layer on','<b>Mountain button</b> in the right column toggles pins (clusters at low zoom). A peek sheet opens.', mapBase(true,true)+pins()+sheetPeek()),
      scr('2 · Sheet expanded · Peaks','Drag the sheet up. Same list + scope chips, but inside a sheet. Covers the pill.', sheetFull('peaks')),
      scr('3 · Sheet · Challenges','Challenges are a segment in the sheet. Hard to find with the layer off.', sheetFull('chal')),
      scr('4 · Mountain page','From a pin tap or a list row.', mountainPage()),
    ]},
  C: { title:'C · Both: Mountains tab + peak layer on the map',
    lede:'Tab as in A for list and challenges. The map also has the peak-pin toggle. A pin tap shows a preview card, then the mountain page.',
    screens:[
      scr('1 · Map, layer on, pin tapped','<b>Mountain button</b> toggles pins. <b>Tap a pin</b> → preview card → ↗ opens 4.', mapBase(true,true)+pins()+mapPreview()+pill(true,'Map')),
      scr('2 · Mountains tab · Peaks','Same as A·2. "Show on map" can turn the layer on.', mountainsTab('peaks')+pill(true,'Mountains')),
      scr('3 · Mountains tab · Challenges','Same as A·3.', mountainsTab('chal')+pill(true,'Mountains')),
      scr('4 · Mountain page','One page, two ways in (pin or row).', mountainPage()),
    ]},
};

function show(keys){
  document.getElementById('root').innerHTML = keys.map(k=>{const o=OPTIONS[k];
    return `<section><h1>${o.title}</h1><p class="lede">${o.lede}</p><div class="row">${o.screens.join('')}</div></section>`;}).join('');
}
