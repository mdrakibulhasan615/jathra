// D-012 prototype renderer. URL: ?dem=cop|srtm. mount(el, mode 'A'|'B', w, h). Needs data.js (window.KIN) loaded first.
// Fixed tilt, yaw only (mirrors planned Flutter Canvas.drawVertices). URL: ?yaw=deg&ex=1.0
// Classic script (works from file://): call KIN_MOUNT(THREE) from an inline module.
window.KIN_MOUNT = function (THREE) {

const q = new URLSearchParams(location.search);
const EX = parseFloat(q.get('ex') || '1.0');       // vertical exaggeration (1.0 = true scale)
const DEM = q.get('dem') === 'srtm' ? 'srtm' : 'cop';   // cop = Copernicus GLO-30 (default), srtm = AWS Terrain Tiles
const YAW0 = parseFloat(q.get('yaw') || '0') * Math.PI / 180;
const BG = new THREE.Color('#0b0d0c');
const SIZE_KM = 7, TILT = 30 * Math.PI / 180;     // camera elevation angle, fixed

function loadImg(src) {
  return new Promise((ok, err) => { const i = new Image(); i.onload = () => ok(i); i.onerror = err; i.src = src; });
}

const DEM_CREDIT = {
  cop: 'Produced using Copernicus WorldDEM-30 © DLR e.V. 2010-2014 and © Airbus Defence and Space GmbH 2014-2018 provided under COPERNICUS by the European Union and ESA; all rights reserved',
  srtm: 'SRTM and GMTED2010 terrain data courtesy of the U.S. Geological Survey (AWS Terrain Tiles)',
};
window.KIN_CREDIT = mode => (mode === 'B' ? `Contains modified Copernicus Sentinel data ${KIN.meta.date.slice(0, 4)} · ` : '') + DEM_CREDIT[DEM];
let demCache;
async function dem() {
  if (demCache) return demCache;
  const img = await loadImg(KIN.dem[DEM]);
  const c = document.createElement('canvas'); c.width = img.width; c.height = img.height;
  const g = c.getContext('2d'); g.drawImage(img, 0, 0);
  const d = g.getImageData(0, 0, c.width, c.height).data, n = c.width;
  const h = new Float32Array(n * n);
  for (let i = 0; i < n * n; i++) h[i] = d[i * 4] * 256 + d[i * 4 + 1] + d[i * 4 + 2] / 256 - 32768;
  return (demCache = { h, n });
}

const RAMP = [[1200, '#10200f'], [2400, '#1a3319'], [3200, '#2a4226'], [3550, '#4b5045'], [3800, '#6e6c66'], [4050, '#a9a69f']]
  .map(([e, c]) => [e, new THREE.Color(c)]);
function ramp(e) {
  if (e <= RAMP[0][0]) return RAMP[0][1].clone();
  for (let i = 1; i < RAMP.length; i++) if (e <= RAMP[i][0]) {
    const [e0, c0] = RAMP[i - 1], [e1, c1] = RAMP[i];
    return c0.clone().lerp(c1, (e - e0) / (e1 - e0));
  }
  return RAMP[RAMP.length - 1][1].clone();
}

return async function mount(el, mode, w, h) {
  const { h: H, n } = await dem();
  const geo = new THREE.PlaneGeometry(SIZE_KM, SIZE_KM, n - 1, n - 1);
  geo.rotateX(-Math.PI / 2);                         // row 0 = north (-z), as in the baked grid
  const pos = geo.attributes.position, col = new Float32Array(n * n * 4);
  const cell = SIZE_KM * 1000 / (n - 1), base = 1500;
  const sun = new THREE.Vector3(-1, 1.1, -1).normalize();   // fixed sun from NW, ~38 deg up
  const nrm = new THREE.Vector3(), c = new THREE.Color();
  for (let r = 0; r < n; r++) for (let k = 0; k < n; k++) {
    const i = r * n + k, e = H[i];
    pos.setY(i, (e - base) / 1000 * EX);
    const dx = (H[r * n + Math.min(k + 1, n - 1)] - H[r * n + Math.max(k - 1, 0)]) / (2 * cell) * EX;
    const dz = (H[Math.min(r + 1, n - 1) * n + k] - H[Math.max(r - 1, 0) * n + k]) / (2 * cell) * EX;
    nrm.set(-dx, 1, -dz).normalize();
    const lit = Math.max(0, nrm.dot(sun));
    // edge fade: radial, so the square tile reads as a floating island
    const u = k / (n - 1) * 2 - 1, v = r / (n - 1) * 2 - 1, rr = Math.hypot(u, v);
    const fade = 1 - THREE.MathUtils.smoothstep(rr, 0.62, 0.98);
    if (mode === 'A') c.copy(ramp(e)).multiplyScalar(0.12 + 1.15 * lit * lit).lerp(BG, 1 - fade);
    else c.setScalar(1);                             // B: texture, faded by vertex alpha below
    col.set([c.r, c.g, c.b, mode === 'A' ? 1 : fade], i * 4);
  }
  geo.setAttribute('color', new THREE.BufferAttribute(col, 4));
  let mat;
  if (mode === 'A') mat = new THREE.MeshBasicMaterial({ vertexColors: true });
  else {
    const tex = new THREE.Texture(await loadImg(KIN.tex));
    tex.colorSpace = THREE.SRGBColorSpace; tex.anisotropy = 8; tex.needsUpdate = true;
    mat = new THREE.MeshBasicMaterial({ map: tex, vertexColors: true, transparent: true });
  }
  const mesh = new THREE.Mesh(geo, mat);
  const peakY = (4095 - base) / 1000 * EX;
  mesh.rotation.y = YAW0;

  const scene = new THREE.Scene(); scene.background = BG; scene.add(mesh);
  const cam = new THREE.PerspectiveCamera(30, w / h, 0.1, 100);
  const dist = 11.5 * Math.max(1, 0.9 * h / w);
  const look = new THREE.Vector3(0, peakY * 0.45, 0);
  cam.position.set(0, look.y + dist * Math.sin(TILT), dist * Math.cos(TILT));
  cam.lookAt(look);
  const ren = new THREE.WebGLRenderer({ antialias: true, preserveDrawingBuffer: true });
  ren.setPixelRatio(Math.min(2, devicePixelRatio)); ren.setSize(w, h);
  el.appendChild(ren.domElement);

  let drag = null;
  el.addEventListener('pointerdown', e => { drag = e.clientX; el.setPointerCapture(e.pointerId); });
  el.addEventListener('pointermove', e => { if (drag === null) return; mesh.rotation.y += (e.clientX - drag) * 0.008; drag = e.clientX; draw(); });
  el.addEventListener('pointerup', () => drag = null);
  const draw = () => ren.render(scene, cam);
  draw();
}
};
