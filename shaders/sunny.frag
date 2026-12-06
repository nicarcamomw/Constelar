// Sunny, the solar planet, drawn by the GPU: a turning sphere of plasma that
// boils (domain-warped noise), slow granules, a few sunspots, limb darkening
// like a real sun, a corona of flickering rays, prominences licking off the
// rim, and the flare a touch sets off.
//
// Cheap on purpose: no textures; three octaves at most, and the corona reads
// noise on a circle so it never shows a seam.
#version 460 core
precision highp float;

#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;    // the box, in logical pixels
uniform float uTime;   // seconds (stands still with reduced motion)
uniform float uRadius; // the sun's radius
uniform float uFlow;   // 0..1: how strong the stream of light is
uniform float uPulse;  // 0 = none; 0..1 = a touch's flare, on its way out
uniform vec2 uRot;     // cos and sin of how far it has turned

out vec4 fragColor;

const vec3 CORAZON = vec3(1.0, 0.957, 0.863);
const vec3 SOL = vec3(1.0, 0.71, 0.278);
const vec3 SOL_DEEP = vec3(1.0, 0.478, 0.184);
const vec3 EMBER = vec3(0.70, 0.22, 0.10);
const vec3 ALBA = vec3(1.0, 0.494, 0.616);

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

float fbm(vec3 p) {
  return 0.55 * noise3(p) + 0.30 * noise3(p * 2.03 + 1.7) +
         0.15 * noise3(p * 4.01 + 3.1);
}

vec3 toSun(vec3 v) {
  const float ct = 0.98, st = 0.2;
  v = vec3(v.x, ct * v.y - st * v.z, st * v.y + ct * v.z);
  return vec3(uRot.x * v.x + uRot.y * v.z, v.y, -uRot.y * v.x + uRot.x * v.z);
}

void main() {
  vec2 p = FlutterFragCoord().xy - uSize * 0.5;
  float d = length(p);
  float R = uRadius;
  float edge = uSize.x * 0.5;
  float t = uTime;
  float flare = uPulse > 0.0 ? pow(1.0 - uPulse, 1.5) : 0.0;

  // ── Around it: corona, glow, prominences, a touch's flare ──
  float beyond = max(d - R, 0.0) / R;
  vec2 dir = d > 0.0 ? p / d : vec2(1.0, 0.0);
  float rays = 0.6 * noise3(vec3(dir * 3.0, t * 0.22)) +
               0.4 * noise3(vec3(dir * 7.5, t * 0.37 + 4.0));
  float reach = 0.16 + 0.48 * rays * rays + 0.25 * flare;
  float corona = exp(-beyond / reach) * (0.55 + 0.25 * uFlow) *
                 (1.0 + 1.3 * flare);
  float glow = exp(-beyond / 0.6) * (0.30 + 0.15 * uFlow);
  float prom = 0.0;
  if (beyond < 0.3) {
    // Only a few, thin: high frequency around the rim, slow along the ray.
    float pn = noise3(vec3(dir * 11.0, beyond * 4.0 - t * 0.35));
    float few = smoothstep(0.55, 0.75, noise3(vec3(dir * 1.8, t * 0.05 + 2.0)));
    prom = smoothstep(0.72, 0.86, pn) * few * exp(-beyond / 0.085) * 0.95;
  }
  float ring = 0.0;
  if (uPulse > 0.0) {
    float k = (beyond - uPulse * 1.1) / 0.06;
    ring = exp(-k * k) * flare * 0.8;
  }
  float fade = 1.0 - smoothstep(edge * 0.74, edge, d);
  vec3 coronaRgb = mix(SOL, CORAZON, exp(-beyond / 0.08));
  vec3 glowRgb = (coronaRgb * corona + mix(SOL_DEEP, ALBA, 0.25) * glow +
                  SOL_DEEP * prom + CORAZON * ring) * fade;
  float glowA = clamp((corona + glow + prom + ring) * fade, 0.0, 1.0);

  if (d > R + 1.5) {
    fragColor = vec4(glowRgb, glowA);
    return;
  }

  // ── Its face ──
  vec2 q = p / R;
  float mu = sqrt(max(0.0, 1.0 - dot(q, q)));
  vec3 n = toSun(vec3(q, mu));

  vec3 warp = vec3(fbm(n * 2.2 + vec3(0.0, t * 0.06, t * 0.04)));
  float heat = fbm(n * 4.5 + warp * 1.8 + vec3(t * 0.05, 0.0, 0.0));
  heat = 0.85 * heat + 0.15 * noise3(n * 16.0 + t * 0.3);
  // Sunspots: small and rare, a dark umbra in a softer penumbra.
  float s = noise3(n * 3.4 + 7.0) * noise3(n * 1.3 + 2.0);
  float spots = smoothstep(0.46, 0.53, s);
  heat = heat * (1.0 - 0.55 * spots) + 0.12;

  vec3 col = mix(EMBER, SOL_DEEP, smoothstep(0.1, 0.42, heat));
  col = mix(col, SOL, smoothstep(0.32, 0.6, heat));
  col = mix(col, CORAZON, smoothstep(0.55, 0.85, heat));

  // Limb darkening: dimmer and redder toward the edge.
  col *= 0.42 + 0.58 * pow(mu, 0.45);
  col = mix(col * vec3(1.0, 0.68, 0.48), col, smoothstep(0.0, 0.55, mu));
  col += CORAZON * flare * 0.25;
  col *= 1.08;

  float a = 1.0 - smoothstep(R - 1.0, R + 1.0, d);
  fragColor = vec4(col * a + glowRgb * (1.0 - a), a + glowA * (1.0 - a));
}
