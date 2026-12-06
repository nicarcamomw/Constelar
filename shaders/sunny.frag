// Sunny, drawn by the GPU.
//
// uStyle 1: the real Sun as NASA's Solar Dynamics Observatory sees it
// (courtesy of NASA/SDO and the AIA science team): a real time-lapse, its
// frames blended one into the next (uFace to uFaceNext by uMix) so the loops
// of plasma really move; its plasma carried along by slow swirling currents
// (flow-map advection) and boiling in cells that brighten and fade; and a
// heat shimmer.
// uStyle 0: the Sun in visible light, made from noise: fine granulation,
// faculae near the edge, small sunspots and limb darkening like the real one.
//
// Both wear a corona of flickering rays, a few prominences off the rim, and
// the flare a touch sets off.
#version 460 core
precision highp float;

#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;    // the box, in logical pixels
uniform float uTime;   // seconds (stands still with reduced motion)
uniform float uRadius; // the sun's radius
uniform float uFlow;   // 0..1: how strong the stream of light is
uniform float uPulse;  // 0 = none; 0..1 = a touch's flare, on its way out
uniform vec2 uRot;     // cos and sin of how far it has turned
uniform float uStyle;  // 0 = visible light (noise); 1 = the SDO photo
uniform float uMix;    // 0..1: how far from uFace to uFaceNext
uniform sampler2D uFace;     // an SDO frame: disc radius = 1/1.15 of the half side
uniform sampler2D uFaceNext; // the frame after it

out vec4 fragColor;

const vec3 CORAZON = vec3(1.0, 0.957, 0.863);
const vec3 SOL = vec3(1.0, 0.71, 0.278);
const vec3 SOL_DEEP = vec3(1.0, 0.478, 0.184);
const vec3 EMBER = vec3(0.62, 0.20, 0.08);

float hash13(vec3 p3) {
  p3 = fract(p3 * 0.1031);
  p3 += dot(p3, p3.zyx + 31.32);
  return fract((p3.x + p3.y) * p3.z);
}

float noise3(vec3 p) {
  vec3 i = floor(p);
  vec3 f = fract(p);
  f = f * f * (3.0 - 2.0 * f);
  return mix(
    mix(mix(hash13(i), hash13(i + vec3(1, 0, 0)), f.x),
        mix(hash13(i + vec3(0, 1, 0)), hash13(i + vec3(1, 1, 0)), f.x), f.y),
    mix(mix(hash13(i + vec3(0, 0, 1)), hash13(i + vec3(1, 0, 1)), f.x),
        mix(hash13(i + vec3(0, 1, 1)), hash13(i + vec3(1, 1, 1)), f.x), f.y),
    f.z);
}

vec3 toSun(vec3 v) {
  return vec3(uRot.x * v.x + uRot.y * v.z, v.y, -uRot.y * v.x + uRot.x * v.z);
}

vec3 face(vec2 uv) {
  return mix(texture(uFace, uv).rgb, texture(uFaceNext, uv).rgb, uMix);
}

// The plasma's currents at [q]: a slow swirl that drifts.
vec2 current(vec2 q, float t) {
  vec3 at = vec3(q * 2.3, t * 0.06);
  return vec2(noise3(at), noise3(at + vec3(17.0, 9.0, 3.0))) - 0.5;
}

// The photo at [q] (in solar radii from the center), turned in the plane,
// its plasma carried along by the currents. Flow-map advection: two copies
// slide along the currents half a cycle apart and take turns, so it streams
// on forever without stretching. The limb holds still.
vec3 photo(vec2 q, float t) {
  vec2 r = vec2(uRot.x * q.x - uRot.y * q.y, uRot.y * q.x + uRot.x * q.y);
  float hold = 1.0 - smoothstep(0.72, 1.0, length(q));
  vec2 flow = current(q, t) * 0.15 * hold;
  vec2 shimmer = vec2(noise3(vec3(q * 6.0, t * 0.5)),
                      noise3(vec3(q * 6.0 + 9.0, t * 0.5))) - 0.5;
  r += shimmer * 0.008 * hold;
  float cycle = t * 0.16;
  float p0 = fract(cycle), p1 = fract(cycle + 0.5);
  float w = abs(1.0 - 2.0 * p0);
  const float k = 0.5 / 1.15;
  vec3 a = face(0.5 + (r - flow * p0) * k);
  vec3 b = face(0.5 + (r - flow * p1) * k);
  return mix(a, b, w);
}

void main() {
  vec2 p = FlutterFragCoord().xy - uSize * 0.5;
  float d = length(p);
  float R = uRadius;
  float edge = uSize.x * 0.5;
  float t = uTime;
  float real = clamp(uStyle, 0.0, 1.0);
  float flare = uPulse > 0.0 ? pow(1.0 - uPulse, 1.5) : 0.0;
  vec2 q = p / R;

  // ── Around it: corona, glow, prominences, a touch's flare ──
  float beyond = max(d - R, 0.0) / R;
  vec2 dir = d > 0.0 ? p / d : vec2(1.0, 0.0);
  float rays = 0.6 * noise3(vec3(dir * 3.0, t * 0.18)) +
               0.4 * noise3(vec3(dir * 8.0, t * 0.31 + 4.0));
  float reach = 0.14 + 0.42 * rays * rays + 0.25 * flare;
  float corona = exp(-beyond / reach) * (0.45 + 0.2 * uFlow) *
                 (1.0 + 1.3 * flare) * (1.0 - 0.35 * real);
  float glow = exp(-beyond / 0.55) * (0.26 + 0.12 * uFlow);
  float prom = 0.0;
  if (beyond < 0.3) {
    float pn = noise3(vec3(dir * 11.0, beyond * 4.0 - t * 0.3));
    float few = smoothstep(0.55, 0.75, noise3(vec3(dir * 1.8, t * 0.04 + 2.0)));
    prom = smoothstep(0.72, 0.86, pn) * few * exp(-beyond / 0.085) * 0.9;
  }
  float ring = 0.0;
  if (uPulse > 0.0) {
    float k = (beyond - uPulse * 1.1) / 0.06;
    ring = exp(-k * k) * flare * 0.75;
  }
  float fade = 1.0 - smoothstep(edge * 0.74, edge, d);
  vec3 coronaRgb = mix(SOL, CORAZON, exp(-beyond / 0.08) * (1.0 - 0.7 * real));
  vec3 glowRgb = coronaRgb * corona + SOL_DEEP * glow + SOL_DEEP * prom +
                 CORAZON * ring;
  float glowA = corona + glow + prom + ring;
  // The photo's own glow just past the limb (the real corona's base).
  if (real > 0.0 && beyond < 0.15) {
    vec3 limb = photo(q, t) * 0.6 * real;
    glowRgb += limb;
    glowA += max(limb.r, max(limb.g, limb.b));
  }
  glowRgb *= fade;
  glowA = clamp(glowA * fade, 0.0, 1.0);

  if (d > R + 1.5) {
    fragColor = vec4(glowRgb, glowA);
    return;
  }

  // ── Its face ──
  float mu = sqrt(max(0.0, 1.0 - dot(q, q)));
  vec3 col;
  if (real > 0.5) {
    col = photo(q, t);
    // It boils: cells of plasma brighten and fade as they churn.
    vec3 at = vec3(q * 6.0, t * 0.45);
    float boil = 0.78 + 0.26 * noise3(at) + 0.16 * noise3(at * 2.7 + vec3(0.0, 0.0, t * 0.5));
    col *= boil;
    col = pow(col, vec3(0.92)) * 1.16;
  } else {
    vec3 n = toSun(vec3(q, mu));
    // Granulation: cells that boil slowly, finer ones on top.
    vec3 drift = vec3(noise3(n * 4.0 + t * 0.08), noise3(n * 4.0 - t * 0.07), 0.0) - 0.5;
    float g = noise3(n * 34.0 + drift * 3.0 + vec3(0.0, t * 0.35, t * 0.25));
    float g2 = noise3(n * 70.0 + drift * 5.0 - vec3(t * 0.6, 0.0, 0.0));
    float gran = 0.84 + 0.13 * smoothstep(0.2, 0.8, g) + 0.06 * g2;
    // Faculae: bright patches that show near the edge.
    float fac = smoothstep(0.6, 0.78, noise3(n * 6.0 + 3.0)) * pow(1.0 - mu, 1.4);
    // Sunspots: small, few, only in the active belts.
    float belt = smoothstep(0.58, 0.78, noise3(n * 1.7 + 2.0)) *
                   (1.0 - smoothstep(0.35, 0.6, abs(n.y)));
    float sp = noise3(n * 11.0 + 7.0) * belt;
    float penumbra = smoothstep(0.5, 0.56, sp);
    float umbra = smoothstep(0.62, 0.66, sp);
    float intensity = gran * (1.0 - 0.4 * penumbra - 0.45 * umbra) + 0.3 * fac;
    // Limb darkening (Eddington), and the edge turns redder.
    float limb = 0.45 + 0.55 * pow(mu, 0.6);
    vec3 center = mix(SOL, CORAZON, 0.55);
    vec3 face = mix(EMBER, mix(SOL_DEEP, center, smoothstep(0.25, 0.95, mu)),
                    smoothstep(0.0, 0.3, mu));
    col = face * intensity * limb * 1.08;
  }
  col += CORAZON * flare * 0.22;

  float a = 1.0 - smoothstep(R - 1.0, R + 1.0, d);
  fragColor = vec4(col * a + glowRgb * (1.0 - a), a + glowA * (1.0 - a));
}
