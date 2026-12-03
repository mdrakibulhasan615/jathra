#version 460 core
// Recipe B: dark liquid glass as a backdrop ImageFilter (D-001 prototype).
// Method after Liquid-Glass-Android (MIT): rounded-rect SDF, refraction ring at the edge,
// per-channel bend (colour fringe), light blur, rim highlight, dark tint.
// T-022: uRect is snapped to physical pixels in Dart and the shape edge is anti-aliased here
// (coverage), so the rim does not flicker while the glass scrolls.
#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;       // set by the engine: backdrop size in physical px
uniform vec4 uRect;       // x, y, w, h of the glass shape in physical px (screen space)
uniform vec4 uParams;     // radius, ring width, bend strength, blur radius (all physical px)
uniform vec4 uTint;       // premultiplied-free tint rgb + tint amount
uniform float uFringe;    // colour fringe: red bends (1 + f), blue (1 - f); 0 = none
uniform float uAppear;    // 0 = no glass (plain backdrop), 1 = full glass; GlassEntrance fades with it
uniform sampler2D uTexture;

out vec4 fragColor;

float sdRoundRect(vec2 p, vec2 b, float r) {
  vec2 q = abs(p) - b + r;
  return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

vec3 tap(vec2 px) {
  vec2 uv = clamp(px, vec2(0.5), uSize - 0.5) / uSize;
#ifdef IMPELLER_TARGET_OPENGLES
  uv.y = 1.0 - uv.y;
#endif
  return texture(uTexture, uv).rgb;
}

// 9-tap blur on a small disc. Cheap; the tint hides the rest.
vec3 blur(vec2 px, float r) {
  vec3 c = tap(px) * 0.2;
  c += tap(px + vec2( r, 0.0)) * 0.1;
  c += tap(px + vec2(-r, 0.0)) * 0.1;
  c += tap(px + vec2(0.0,  r)) * 0.1;
  c += tap(px + vec2(0.0, -r)) * 0.1;
  float d = r * 0.7071;
  c += tap(px + vec2( d,  d)) * 0.1;
  c += tap(px + vec2(-d,  d)) * 0.1;
  c += tap(px + vec2( d, -d)) * 0.1;
  c += tap(px + vec2(-d, -d)) * 0.1;
  return c;
}

void main() {
  vec2 frag = FlutterFragCoord().xy;
  vec2 half_ = uRect.zw * 0.5;
  vec2 p = frag - (uRect.xy + half_);
  float radius = min(uParams.x, min(half_.x, half_.y));
  float ring = uParams.y;
  float bend = uParams.z;
  float blurR = uParams.w;

  float d = sdRoundRect(p, half_, radius);

  // SDF normal by central differences (points outward).
  vec2 e = vec2(1.0, 0.0);
  vec2 n = normalize(vec2(
    sdRoundRect(p + e.xy, half_, radius) - sdRoundRect(p - e.xy, half_, radius),
    sdRoundRect(p + e.yx, half_, radius) - sdRoundRect(p - e.yx, half_, radius)) + 1e-5);

  // 0 in the flat middle, 1 at the edge: a lens ring.
  float t = clamp(1.0 + d / ring, 0.0, 1.0);
  float k = t * t * bend;
  // Pull the sample inward (convex edge). Each channel bends a little different: a static
  // colour fringe on the bent edge. It shows where the backdrop has edges, so it reads as motion.
  vec3 col;
  col.r = blur(frag - n * k * (1.0 + uFringe), blurR).r;
  col.g = blur(frag - n * k,                   blurR).g;
  col.b = blur(frag - n * k * (1.0 - uFringe), blurR).b;

  // Dark frosted body; the ring is a little clearer so the refraction reads.
  float tintAmt = uTint.a * (1.0 - 0.35 * t);
  col = mix(col, uTint.rgb, tintAmt);

  // Rim: thin light line, stronger where the edge faces the light (top-left).
  float rimLine = smoothstep(2.2, 0.0, -d);
  float facing = clamp(dot(n, normalize(vec2(-0.6, -1.0))), 0.0, 1.0);
  col += vec3(rimLine * (0.18 + 0.42 * facing));
  // Soft inner glow along the lit edge.
  col += vec3(t * t * 0.06 * facing);

  // Single exit (some shader compilers need it). Outside the shape: plain backdrop.
  // Coverage blend (1 px) instead of a hard d > 0 cut: a hard cut lit or unlit the whole
  // edge row as the rect moved by sub-pixels (the scroll flicker).
  float cover = clamp(0.5 - d, 0.0, 1.0);
  fragColor = vec4(mix(tap(frag), col, cover * uAppear), 1.0);
}
