// D-011 mountain page proto. Static frames + a draggable stylised terrain (canvas). Not product code.
const I = {
  back:'<path d="M15 5l-7 7 7 7"/>',
  check:'<path d="M5 12.5l4.5 4.5L19 7"/>',
  dots:'<circle cx="5" cy="12" r="1"/><circle cx="12" cy="12" r="1"/><circle cx="19" cy="12" r="1"/>',
  lock:'<rect x="5" y="11" width="14" height="10" rx="2"/><path d="M8 11V8a4 4 0 0 1 8 0v3"/>',
  info:'<circle cx="12" cy="12" r="9"/><path d="M12 11v6M12 7.5v.5"/>',
  star:'<path d="M12 3.5l2.6 5.4 5.9.8-4.3 4.1 1 5.9L12 16.9 6.8 19.7l1-5.9L3.5 9.7l5.9-.8z"/>',
  plus:'<path d="M12 5v14M5 12h14"/>',
  rotate:'<path d="M4 12a8 8 0 0 1 14-5.3M20 12a8 8 0 0 1-14 5.3"/><path d="M18 3v4h-4M6 21v-4h4"/>',
  x:'<path d="M6 6l12 12M18 6 6 18"/>',
  ur:'<path d="M7 17 17 7M9 7h8v8"/>',
  cloud:'<path d="M7 18h10a4 4 0 0 0 .8-7.9A6 6 0 0 0 7.3 8.1 5 5 0 0 0 7 18zM3 3l18 18"/>',
  flag:'<path d="M5 21V4h11l-2 4 2 4H5"/>',
  trophy:'<path d="M7 4h10v5a5 5 0 0 1-10 0zM5 5H3a3 3 0 0 0 4 4M19 5h2a3 3 0 0 1-4 4M12 14v4M8 21h8"/>',
  caret:'<path d="m6 9 6 6 6-6"/>',
};
const ic = (n, s='') => `<svg class="ico ${s}" viewBox="0 0 24 24" aria-hidden="true">${I[n]}</svg>`;

/* ---------- terrain: heightmap -> rotated, hillshaded quads (painter's order) ---------- */
const RAMP = [[0,'#1d2a22'],[.25,'#2e4434'],[.45,'#4f5d3f'],[.62,'#6e6352'],[.78,'#8d8a85'],[.9,'#c9cdd1'],[1,'#f1f3f5']];
const hex = h => [1,3,5].map(i=>parseInt(h.slice(i,i+2),16));
const RAMPC = RAMP.map(([t,c])=>[t,hex(c)]);
function ramp(t){
  t = Math.max(0, Math.min(1, t));
  for (let i=1;i<RAMPC.length;i++) if (t<=RAMPC[i][0]) {
    const [t0,a]=RAMPC[i-1],[t1,b]=RAMPC[i], k=(t-t0)/(t1-t0);
    return a.map((v,j)=>v+(b[j]-v)*k);
  }
  return RAMPC.at(-1)[1];
}
function noise(seed){ // value noise, 3 octaves
  const h=(x,y)=>{const s=Math.sin(x*127.1+y*311.7+seed*74.7)*43758.5453;return s-Math.floor(s)};
  const v=(x,y)=>{const xi=Math.floor(x),yi=Math.floor(y),xf=x-xi,yf=y-yi,u=xf*xf*(3-2*xf),w=yf*yf*(3-2*yf);
    return (h(xi,yi)*(1-u)+h(xi+1,yi)*u)*(1-w)+(h(xi,yi+1)*(1-u)+h(xi+1,yi+1)*u)*w};
  return (x,y)=>{let a=0,f=3,amp=.5;for(let o=0;o<4;o++){a+=amp*(1-Math.abs(v(x*f,y*f)*2-1));f*=2.1;amp*=.5}return a};
}
function terrain(canvas, peaks, seed){
  const N=84, W=390, H=360, dpr=2, ctx=canvas.getContext('2d');
  canvas.width=W*dpr; canvas.height=H*dpr; ctx.scale(dpr,dpr);
  const nz=noise(seed), hgt=[];
  for (let j=0;j<=N;j++) for (let i=0;i<=N;i++){
    const x=i/N*2-1, y=j/N*2-1, r=Math.hypot(x,y);
    let h=peaks.reduce((s,[px,py,ph,pr])=>s+ph*Math.exp(-((x-px)**2+(y-py)**2)/(pr*pr)),0);
    h += .22*nz(x+3,y+3)*(.4+h);
    h *= Math.max(0, Math.min(1,(1-r)/.3)); // round footprint, edges fall to base
    hgt.push(h);
  }
  const max=Math.max(...hgt), at=(i,j)=>hgt[j*(N+1)+i]/max;
  const cells=[];
  for (let j=0;j<N;j++) for (let i=0;i<N;i++){
    const cx=(i+.5)/N*2-1, cy=(j+.5)/N*2-1; if (Math.hypot(cx,cy)>.98) continue;
    const a=at(i,j),b=at(i+1,j),c=at(i+1,j+1),d=at(i,j+1);
    cells.push({i,j,cx,cy,h:(a+b+c+d)/4,gx:((b+c)-(a+d))/2*N,gy:((c+d)-(a+b))/2*N});
  }
  let th=-.5;
  function draw(){
    const S=160,T=.48,HS=175,ox=W/2,oy=H/2+62,cs=Math.cos(th),sn=Math.sin(th);
    const P=(i,j)=>{const x=i/N*2-1,y=j/N*2-1;return [ox+(x*cs-y*sn)*S, oy+(x*sn+y*cs)*S*T-at(i,j)*HS]};
    ctx.clearRect(0,0,W,H);
    // plinth shadow
    ctx.fillStyle='rgba(0,0,0,.35)'; ctx.beginPath(); ctx.ellipse(ox,oy+6,S*1.02,S*T*1.02,0,0,7); ctx.fill();
    cells.sort((p,q)=>(p.cx*sn+p.cy*cs)-(q.cx*sn+q.cy*cs));
    for (const c of cells){
      const gx=c.gx*cs-c.gy*sn, gy=c.gx*sn+c.gy*cs; // gradient in view space
      const n=[-gx*.18,-gy*.18,1], l=Math.hypot(...n);
      const shade=Math.max(0,(n[0]*-.6+n[1]*-.35+n[2]*.72)/l); // light from upper left (camera-fixed)
      const k=.35+.85*shade, col=ramp(c.h).map(v=>Math.min(255,v*k|0));
      const q=[P(c.i,c.j),P(c.i+1,c.j),P(c.i+1,c.j+1),P(c.i,c.j+1)];
      ctx.fillStyle=ctx.strokeStyle=`rgb(${col})`;
      ctx.beginPath(); ctx.moveTo(...q[0]); q.slice(1).forEach(p=>ctx.lineTo(...p)); ctx.closePath(); ctx.fill(); ctx.stroke();
    }
  }
  draw();
  // drag left/right = rotate around the vertical axis; arrow keys for keyboard users
  let x0=null;
  canvas.addEventListener('pointerdown',e=>{x0=e.clientX;canvas.setPointerCapture(e.pointerId)});
  canvas.addEventListener('pointermove',e=>{if(x0===null)return;th+=(e.clientX-x0)*.012;x0=e.clientX;requestAnimationFrame(draw)});
  canvas.addEventListener('pointerup',()=>x0=null);
  canvas.addEventListener('keydown',e=>{if(e.key==='ArrowLeft'||e.key==='ArrowRight'){th+=e.key==='ArrowLeft'?-.2:.2;draw();e.preventDefault()}});
}
const SHAPES = {
  kinabalu:[[[0,0,.5,.75],[.02,-.05,.55,.26],[.16,0,.35,.07],[-.12,.06,.3,.06],[.05,-.16,.28,.06],[-.3,.3,.15,.2]],7],
  kangch:[[[0,0,.35,.8],[-.05,-.1,.9,.16],[.25,.15,.45,.14],[-.3,.2,.4,.15],[.1,.35,.25,.2]],3],
};
let heroN=0;
const hero3d = (shape, name) => { const id='t'+(heroN++); queueMicrotask(()=>terrain(document.getElementById(id),...SHAPES[shape]));
  return `<div class="mp-hero"><canvas id="${id}" tabindex="0" role="img" aria-label="3D terrain model of ${name}. Drag or use the arrow keys to rotate."></canvas>
  <div class="heroline"><span>${ic('rotate','s')} Drag to rotate</span><a href="#">Terrain data ${ic('ur','s')}</a></div></div>`; };
const heroPhoto = () => `<div class="mp-hero"><div class="mp-photo" role="img" aria-label="Your climb photo"></div>
  <div class="heroline"><span>Your photo · 3D view needs internet once</span></div></div>`;
const heroEmpty = () => `<div class="mp-hero"><div class="mp-empty glass">${ic('cloud')}
  <div class="lt">3D view needs internet once</div><div class="ls">Connect once to load the terrain model. It then works offline.</div></div></div>`;

/* ---------- page parts ---------- */
const head = (name, region, h) => `<div><div class="mp-name">${name}</div><div class="cap2">${region}</div></div>
  <div class="mp-h" aria-label="${h} metres">${h}<small> m</small></div>`;
const tiles = (country, jathra) => `<div class="tiles">
  <div class="tile glass">${country.length===1
    ? `<div class="num">#${country[0][0]}</div><div class="cap2">in ${country[0][1]}</div>`
    : country.map(([n,c])=>`<div class="rk"><span class="num">#${n}</span><span class="cap2">in ${c}</span></div>`).join('')}</div>
  <div class="tile glass"><button class="ibtn focusable" aria-label="How ranks work">${ic('info')}</button>
    <div class="num">#${jathra}</div><div class="cap2">of 3,412 peaks in Jathra</div></div></div>`;
const partOf = lists => `<div class="partof"><span class="label">Part of</span>${lists.map(l=>`<div class="chip">${ic('trophy','s')} ${l}</div>`).join('')}</div>`;
const climb = (date, route, partners, notes) => `<div class="climb glass">
  <div class="ch"><span class="ok">${ic('check')} Climbed</span><span class="grow"></span><span class="srep">Self-reported</span>
    <button class="menu focusable" aria-label="Climb options: edit, delete">${ic('dots')}</button></div>
  <div class="lt">${date} · ${route}</div><div class="ls">${partners}</div>${notes?`<div class="notes">${notes}</div>`:''}</div>`;
const THUMBS = ['linear-gradient(160deg,#5d6b74,#24302a 60%,#121a15)','linear-gradient(170deg,#c2a67c,#6a5847 45%,#1c2420)',
  'linear-gradient(150deg,#7f8c95,#3a4740 50%,#1a221d)','linear-gradient(165deg,#2f3d4a,#1e2a22 60%,#0e1410)','linear-gradient(155deg,#9aa4a9,#55615a 55%,#222b25)'];
const photos = n => `<div class="sec"><span class="label">Photos <b>· ${n}</b></span><span class="lock">${ic('lock','s')} Private by default</span></div>
  <div class="photos"><button class="ph add focusable" aria-label="Add photos">${ic('plus')}</button>${THUMBS.slice(0,n).map(g=>`<div class="ph" style="background:${g}"></div>`).join('')}</div>`;
const photosGuest = () => `<div class="sec"><span class="label">Photos</span><span class="lock">${ic('lock','s')} Private by default</span></div>
  <div class="signin glass"><div class="lmain"><div class="lt">Add photos of your climbs</div><div class="ls">Sign in to add photos. Only you see them.</div></div><div class="tbtn">Sign in</div></div>`;
const report = () => `<a class="report" href="#">${ic('flag','s')} Report an error</a>`;
const bar = (wish, label) => `<div class="abar">${wish===null?'':`<button class="btn s wish ${wish?'on':''}" aria-pressed="${wish}">${ic('star','s')} ${wish?'On Wishlist':'Wishlist'}</button>`}<button class="btn p">${label}</button></div>`;
const page = (heroHtml, body, barHtml) => `<div class="scroller"><div class="mp-back glass">${ic('back')}</div>${heroHtml}<div class="mp-body">${body}</div></div><div class="statusfade"></div>${barHtml}`;

/* ---------- states ---------- */
const kinClimbed = () => page(hero3d('kinabalu','Mount Kinabalu'), `
  ${head('Mount Kinabalu','Sabah, Malaysia · Crocker Range','4,095')}
  ${tiles([[1,'Malaysia']],'412')}
  ${partOf(['Country high points',"Malaysia's 10 highest"])}
  <div class="sec"><span class="label">Your climbs <b>· 2</b></span></div>
  ${climb('14 March 2026','Timpohon Trail','With Aina and Daniel','Started 2 a.m. from Laban Rata. Clear sky at Low\'s Peak and sunrise over the Crocker Range. Cold wind on the summit plateau.')}
  ${climb('March 2019','Mesilau Trail','Solo','First climb. Rain the whole way down from Sayat-Sayat.')}
  ${photos(5)}
  ${report()}`, bar(null,'Log another climb'));

const kangWish = () => page(hero3d('kangch','Kangchenjunga'), `
  ${head('Kangchenjunga','Nepal, India · Kangchenjunga Himal','8,586')}
  ${tiles([[1,'India'],[3,'Nepal']],'3')}
  ${partOf(['14 eight-thousanders','Country high points'])}
  <div class="sec"><span class="label">Your climbs</span></div>
  <div class="empty glass">No climbs yet. Log a climb when you reach the top.</div>
  ${photos(0)}
  ${report()}`, bar(true,'Log a climb'));

const tahanGuest = () => page(heroEmpty(), `
  ${head('Mount Tahan','Pahang, Malaysia · Tahan Range','2,187')}
  ${tiles([[5,'Malaysia']],'1,206')}
  ${partOf(["Malaysia's 10 highest"])}
  <div class="sec"><span class="label">Your climbs</span></div>
  <div class="empty glass">No climbs yet. Log a climb when you reach the top.</div>
  ${photosGuest()}
  ${report()}`, bar(false,'Log a climb'));

const kinBefore = () => page(hero3d('kinabalu','Mount Kinabalu'), `
  ${head('Mount Kinabalu','Sabah, Malaysia · Crocker Range','4,095')}
  ${tiles([[1,'Malaysia']],'412')}`, bar(false,'Log a climb'));

const logSheet = () => kinBefore() + `<div class="scrim"></div>
  <div class="lsheet glass raised" role="dialog" aria-labelledby="ls-t"><div class="handle"></div>
  <div class="sheet-h"><div><div class="title" id="ls-t">Log a climb</div><div class="cap2">Mount Kinabalu · 4,095 m</div></div><button class="close focusable" aria-label="Close">${ic('x','s')}</button></div>
  <div class="field"><span class="label">When</span>
    <div class="trio"><div class="inp">2026 ${ic('caret','s')}</div><div class="inp">March ${ic('caret','s')}</div><div class="inp ph0">Day ${ic('caret','s')}</div></div>
    <span class="help">Year is required. Month and day are optional.</span></div>
  <div class="field"><span class="label">Route <span class="req">· optional</span></span><div class="inp f">Timpohon Trail</div></div>
  <div class="field"><span class="label">Partners <span class="req">· optional</span></span><div class="inp">Aina and Daniel</div></div>
  <div class="field"><span class="label">Notes <span class="req">· optional</span></span><div class="inp ta">Started 2 a.m. from Laban Rata. Clear sky at Low's Peak.</div><span class="count">58 / 2000</span></div>
  <div class="sheet-btns"><button class="btn s">Cancel</button><button class="btn p">Save climb</button></div></div>`;

const askBeen = () => kinBefore() + `<div class="scrim"></div>
  <div class="lsheet glass raised" style="top:auto" role="dialog" aria-labelledby="ab-t"><div class="handle"></div>
  <div class="saved" role="status">${ic('check')} Climb saved</div>
  <div class="ask"><div class="title" id="ab-t">Mark Malaysia as Been?</div>
    <div class="cap2" style="font-size:16px;line-height:1.45">You climbed Mount Kinabalu in March 2026. Malaysia is not on your map yet.</div></div>
  <div class="stack"><button class="btn p">Mark Malaysia as Been</button><button class="btn s">Not now</button></div></div>`;

const scr = (cap, note, inner, scrollEnd) => `<div class="step"><div class="cap">${cap}</div><div class="note">${note}</div><div class="phone ${scrollEnd?'end':''}">${inner}</div></div>`;

document.getElementById('root').innerHTML = `<section><h1>D-011 · Mountain page</h1>
<p class="lede">Hero = stylised 3D terrain (elevation ramp + hillshade). Drag the relief to rotate it (left and right). Buttons stay at the screen bottom while the page scrolls.</p>
<div class="row">
${scr('1a · Climbed, 2 climbs','Top of the page. Wishlist is <b>hidden</b> once climbed. One primary button.', kinClimbed())}
${scr('1b · Same, scrolled to the end','Newest climb first. Partial date "March 2019". Card menu (⋯) = Edit, Delete. Photos from all climbs.', kinClimbed(), true)}
${scr('2 · Not climbed, on Wishlist','Border peak: one country rank per country. Wishlist toggle on (orange star + word).', kangWish())}
${scr('3 · Guest, no 3D model offline','No model and no climb photo: plain glass area. Photos need sign-in.', tahanGuest())}
${scr('4 · Log a climb sheet','Year required; month and day optional. Notes max 2000. Focus on Route.', logSheet())}
${scr('4b · After save','Country not marked yet: offer "Mark Malaysia as Been?". Not asked when already Been or Lived.', askBeen())}
</div></section>`;
const toEnd=()=>document.querySelectorAll(".phone.end .scroller").forEach(s=>s.scrollTop=s.scrollHeight);toEnd();addEventListener("load",toEnd);
