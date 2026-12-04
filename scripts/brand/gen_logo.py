# Builds the Jathra logo SVGs: the Bengali letter ya (U+09AF) as thick round strokes.
# Style (draft 4): every stroke one unit (W px) thick, round ends, round fillets at inner joins.
# Skeleton from Nirmala UI: matra, right stem, and the slanted zigzag (down-right, back left,
# then one long diagonal into the stem foot).
# Usage: python scripts/brand/gen_logo.py assets/brand
#        node scripts/brand/render.mjs assets/brand/jathra_logo.svg assets/brand/jathra_logo 1024 512 192 48
import sys, math, os
OUT = sys.argv[1] if len(sys.argv) > 1 else 'assets/brand'

W = 100          # stroke thickness
H = W / 2
FR = 48          # inner fillet radius

# Centerlines (tile px).
MATRA = ((210, 215), (814, 215))
STEM = ((690, 215), (690, 815))
TIP, LEFT = (522, 432), (318, 566)
A = ((300, 215), TIP)        # from under the matra down-right to the tip
R = (TIP, LEFT)              # back down-left to the left vertex
D = (LEFT, STEM[1])          # long diagonal into the stem foot

def f(q): return f'{q[0]:.1f},{q[1]:.1f}'
def sub(a, b): return (a[0]-b[0], a[1]-b[1])
def unit(v): L = math.hypot(*v); return (v[0]/L, v[1]/L)
def area(pts): return sum(pts[i][0]*pts[(i+1)%len(pts)][1]-pts[(i+1)%len(pts)][0]*pts[i][1] for i in range(len(pts)))/2

def edge(seg, side):
    """One long edge of a stroke as a line (point, dir); side = +1 or -1."""
    p, q = seg; u = unit(sub(q, p)); n = (u[1], -u[0])
    return ((p[0]+n[0]*H*side, p[1]+n[1]*H*side), u)

def ix(l1, l2):
    (p, d), (q, e) = l1, l2
    t = ((q[0]-p[0])*e[1]-(q[1]-p[1])*e[0])/(d[0]*e[1]-d[1]*e[0])
    return (p[0]+d[0]*t, p[1]+d[1]*t)

def capsule(seg):
    """Clockwise stroke with round caps."""
    p, q = seg; u = unit(sub(q, p)); n = (u[1], -u[0])
    a, b = (p[0]+n[0]*H, p[1]+n[1]*H), (q[0]+n[0]*H, q[1]+n[1]*H)
    c, d = (q[0]-n[0]*H, q[1]-n[1]*H), (p[0]-n[0]*H, p[1]-n[1]*H)
    if area([a, b, c, d]) < 0: a, b, c, d = d, c, b, a
    return f'M{f(a)} L{f(b)} A{H},{H} 0 0 1 {f(c)} L{f(d)} A{H},{H} 0 0 1 {f(a)}Z'

def fillet(l1, l2, hint):
    """Round fillet in the empty wedge between two edge lines; hint is a point inside that wedge."""
    P = ix(l1, l2); h = sub(hint, P)
    for s1 in (1, -1):
        for s2 in (1, -1):
            u1, u2 = (l1[1][0]*s1, l1[1][1]*s1), (l2[1][0]*s2, l2[1][1]*s2)
            det = u1[0]*u2[1]-u1[1]*u2[0]
            a = (h[0]*u2[1]-h[1]*u2[0])/det; b = (u1[0]*h[1]-u1[1]*h[0])/det
            if a > 0 and b > 0: break
        else: continue
        break
    th = math.acos(max(-1, min(1, u1[0]*u2[0]+u1[1]*u2[1])))
    t = FR/math.tan(th/2)
    T1, T2 = (P[0]+u1[0]*t, P[1]+u1[1]*t), (P[0]+u2[0]*t, P[1]+u2[1]*t)
    if area([P, T1, T2]) < 0: T1, T2 = T2, T1
    bis = unit((u1[0]+u2[0], u1[1]+u2[1])); dc = FR/math.sin(th/2)
    C = (P[0]+bis[0]*dc, P[1]+bis[1]*dc)
    ang = lambda q: math.atan2(q[1]-C[1], q[0]-C[0])
    sweep = 1 if (ang(T2)-ang(T1)) % (2*math.pi) < math.pi else 0
    # push the straight sides a few px into the strokes so no hairline seam shows
    k = lambda q: (q[0]-bis[0]*6, q[1]-bis[1]*6)
    return f'M{f(k(P))} L{f(k(T1))} L{f(T1)} A{FR},{FR} 0 0 {sweep} {f(T2)} L{f(k(T2))}Z'

def near_edge(seg, hint):
    """The long edge of a stroke on the same side as the hint point."""
    p, q = seg; u = unit(sub(q, p)); n = (u[1], -u[0]); h = sub(hint, p)
    return edge(seg, 1 if h[0]*n[0]+h[1]*n[1] > 0 else -1)

def join(s1, s2, hint): return fillet(near_edge(s1, hint), near_edge(s2, hint), hint)

parts = [capsule(s) for s in (MATRA, STEM, A, R, D)]
parts += [
    join(MATRA, A, (250, 300)), join(MATRA, A, (470, 290)),
    join(MATRA, STEM, (600, 300)), join(MATRA, STEM, (790, 300)),
    join(A, R, (380, 432)),        # inside the counter at the tip
    join(R, D, (470, 566)),        # inside the counter at the left vertex
    join(D, STEM, (610, 660)),     # diagonal meets the stem
]
D_PATH = ''.join(parts)
D = D_PATH

glyph = f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024" width="1024" height="1024">
  <title>Jathra glyph: Bengali letter ya</title>
  <path d="{D}" fill="#FFFFFF"/>
</svg>
'''

logo = f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024" width="1024" height="1024">
  <title>Jathra</title>
  <defs>
    <path id="g" d="{D}"/>
    <clipPath id="tile"><rect width="1024" height="1024" rx="228"/></clipPath>
    <clipPath id="inG"><use href="#g"/></clipPath>
    <linearGradient id="bg" x1="0" y1="0" x2="1" y2="1">
      <stop offset="0" stop-color="#1E2125"/><stop offset="1" stop-color="#111315"/>
    </linearGradient>
    <radialGradient id="blobA" cx="0.5" cy="0.5" r="0.5">
      <stop offset="0" stop-color="#4A515B" stop-opacity="0.55"/><stop offset="1" stop-color="#4A515B" stop-opacity="0"/>
    </radialGradient>
    <radialGradient id="blobB" cx="0.5" cy="0.5" r="0.5">
      <stop offset="0" stop-color="#2C3138" stop-opacity="0.8"/><stop offset="1" stop-color="#2C3138" stop-opacity="0"/>
    </radialGradient>
    <linearGradient id="fill" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0" stop-color="#FFFFFF" stop-opacity="0.13"/><stop offset="1" stop-color="#FFFFFF" stop-opacity="0.04"/>
    </linearGradient>
    <filter id="soft" x="-50%" y="-50%" width="200%" height="200%"><feGaussianBlur stdDeviation="40"/></filter>
    <filter id="drop" x="-20%" y="-20%" width="140%" height="140%">
      <feGaussianBlur in="SourceAlpha" stdDeviation="22"/><feOffset dy="24" result="b"/>
      <feFlood flood-color="#000" flood-opacity="0.30"/><feComposite in2="b" operator="in"/>
    </filter>
    <filter id="rim" x="-5%" y="-5%" width="110%" height="110%">
      <!-- thin bright rim all around -->
      <feMorphology in="SourceAlpha" operator="erode" radius="3" result="er"/>
      <feComposite in="SourceAlpha" in2="er" operator="out" result="ring"/>
      <feFlood flood-color="#FFFFFF" flood-opacity="0.85"/><feComposite in2="ring" operator="in" result="rimC"/>
      <!-- brighter highlight on top-facing edges -->
      <feOffset in="SourceAlpha" dy="12" result="o1"/>
      <feComposite in="SourceAlpha" in2="o1" operator="out" result="e1"/>
      <feGaussianBlur in="e1" stdDeviation="2.5" result="e1b"/>
      <feComposite in="e1b" in2="SourceAlpha" operator="in" result="e1c"/>
      <feFlood flood-color="#FFFFFF" flood-opacity="0.9"/><feComposite in2="e1c" operator="in" result="hi"/>
      <!-- soft inner glow, then a soft inner shade on lower edges for depth -->
      <feMorphology in="SourceAlpha" operator="erode" radius="10" result="er2"/>
      <feGaussianBlur in="er2" stdDeviation="10" result="er2b"/>
      <feComposite in="SourceAlpha" in2="er2b" operator="out" result="glowE"/>
      <feFlood flood-color="#FFFFFF" flood-opacity="0.12"/><feComposite in2="glowE" operator="in" result="glow"/>
      <feOffset in="SourceAlpha" dy="-12" result="o2"/>
      <feComposite in="SourceAlpha" in2="o2" operator="out" result="e2"/>
      <feGaussianBlur in="e2" stdDeviation="8" result="e2b"/>
      <feComposite in="e2b" in2="SourceAlpha" operator="in" result="e2c"/>
      <feFlood flood-color="#0B0C0E" flood-opacity="0.18"/><feComposite in2="e2c" operator="in" result="sh"/>
      <!-- fine grain for the frosted feel -->
      <feTurbulence type="fractalNoise" baseFrequency="0.9" numOctaves="2" seed="7" result="n"/>
      <feColorMatrix in="n" type="matrix" values="0 0 0 0 1  0 0 0 0 1  0 0 0 0 1  0 0 0 0.09 0" result="n2"/>
      <feComposite in="n2" in2="SourceAlpha" operator="in" result="grain"/>
      <feMerge><feMergeNode in="glow"/><feMergeNode in="sh"/><feMergeNode in="grain"/><feMergeNode in="rimC"/><feMergeNode in="hi"/></feMerge>
    </filter>
  </defs>
  <g clip-path="url(#tile)">
    <rect width="1024" height="1024" fill="url(#bg)"/>
    <!-- soft backdrop shapes, seen through the glass -->
    <ellipse cx="760" cy="300" rx="330" ry="260" fill="url(#blobA)"/>
    <ellipse cx="260" cy="820" rx="360" ry="260" fill="url(#blobB)"/>
    <use href="#g" filter="url(#drop)"/>
    <!-- frosted view of the backdrop inside the letter -->
    <g clip-path="url(#inG)">
      <g filter="url(#soft)" opacity="0.30">
        <ellipse cx="760" cy="300" rx="300" ry="230" fill="#6A727D"/>
        <ellipse cx="260" cy="820" rx="320" ry="230" fill="#3C424A"/>
      </g>
    </g>
    <use href="#g" fill="url(#fill)"/>
    <use href="#g" fill="#FFFFFF" filter="url(#rim)"/>
  </g>
</svg>
'''
os.makedirs(OUT, exist_ok=True)
open(os.path.join(OUT, 'jathra_glyph.svg'), 'w', encoding='utf-8').write(glyph)
open(os.path.join(OUT, 'jathra_logo.svg'), 'w', encoding='utf-8').write(logo)
print('wrote', OUT)
