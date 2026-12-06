// Tsuki, the bright moon, drawn by the GPU: a real sphere that turns, lit
// from the upper left, with craters whose walls catch the light, darker
// seas, and veins of Seron that glow on her night side. Around her, an aura
// that grows with the flow, and the wave a touch sends out.
//
// Cheap on purpose: no textures, 12 craters as plain distance checks, two
// octaves of noise for the seas and one for the veins.
#version 460 core
precision highp float;

#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;    // the box, in logical pixels
uniform float uTime;   // seconds (stands still with reduced motion)
uniform float uRadius; // the moon's radius
uniform float uFlow;   // 0..1: how strong the Seron stream is
uniform float uPulse;  // 0 = none; 0..1 = a touch's wave, on its way out
uniform vec2 uRot;     // cos and sin of how far she has turned

out vec4 fragColor;

const vec3 SERON = vec3(0.357, 0.761, 1.0);
const vec3 ASTRAL = vec3(0.549, 0.486, 1.0);
const vec3 LIGHT = vec3(-0.66, -0.48, 0.58); // view space, y down: from the upper left, a little from the side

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

// Moon space: tilted a little, then turned around its axis.
vec3 toMoon(vec3 v) {
  const float ct = 0.94, st = 0.34; // ~0.35 rad of tilt
  v = vec3(v.x, ct * v.y - st * v.z, st * v.y + ct * v.z);
  return vec3(uRot.x * v.x + uRot.y * v.z, v.y, -uRot.y * v.x + uRot.x * v.z);
}

// One crater at [c] (moon space) of angular size [r]: a darker floor, a
// lighter rim, and walls lit on the side away from the light.
void crater(vec3 n, vec3 lm, vec3 c, float r, inout float albedo,
            inout float shade) {
  c = normalize(c);
  vec3 off = n - c;
  float d = length(off) / r;
  if (d > 1.35) return;
  float side = dot(normalize(off + 1e-5), lm);
  float wall = smoothstep(0.45, 0.95, d) * (1.0 - smoothstep(0.95, 1.3, d));
  shade += 0.42 * side * wall;
  albedo -= 0.13 * (1.0 - smoothstep(0.0, 0.9, d));
  albedo += 0.09 * smoothstep(0.88, 1.0, d) * (1.0 - smoothstep(1.0, 1.3, d));
}

void main() {
  vec2 p = FlutterFragCoord().xy - uSize * 0.5;
  float d = length(p);
  float R = uRadius;
  float edge = uSize.x * 0.5;
  float wave = uPulse > 0.0 ? pow(1.0 - uPulse, 1.6) : 0.0;

  // ── Around her: aura, a wider astral haze, the wave of a touch ──
  float beyond = max(d - R, 0.0);
  float aura = exp(-beyond / (R * 0.30)) * (0.26 + 0.24 * uFlow + 0.35 * wave);
  float haze = exp(-beyond / (R * 0.95)) * 0.07;
  float ring = 0.0;
  if (uPulse > 0.0) {
    float pr = R * (1.0 + uPulse * 1.15);
    float k = (d - pr) / (R * 0.07);
    ring = exp(-k * k) * wave * 0.85;
  }
  float fade = 1.0 - smoothstep(edge * 0.72, edge, d);
  vec3 glowRgb = (SERON * (aura + ring) + ASTRAL * haze) * fade;
  float glowA = clamp((aura + haze + ring) * fade, 0.0, 1.0);

  if (d > R + 1.5) {
    fragColor = vec4(glowRgb, glowA);
    return;
  }

  // ── Her body ──
  vec2 q = p / R;
  float z = sqrt(max(0.0, 1.0 - dot(q, q)));
  vec3 nv = vec3(q, z);
  vec3 nm = toMoon(nv);
  vec3 lv = normalize(LIGHT);
  vec3 lm = toMoon(lv);

  float albedo = 1.0;
  float shade = 0.0;
  crater(nm, lm, vec3(0.30, -0.25, 0.92), 0.30, albedo, shade);
  crater(nm, lm, vec3(-0.45, 0.30, 0.84), 0.22, albedo, shade);
  crater(nm, lm, vec3(0.55, 0.45, 0.70), 0.16, albedo, shade);
  crater(nm, lm, vec3(-0.15, -0.70, 0.70), 0.13, albedo, shade);
  crater(nm, lm, vec3(0.85, -0.10, 0.50), 0.20, albedo, shade);
  crater(nm, lm, vec3(-0.80, -0.35, 0.48), 0.17, albedo, shade);
  crater(nm, lm, vec3(0.20, 0.80, 0.56), 0.11, albedo, shade);
  crater(nm, lm, vec3(-0.30, 0.10, -0.95), 0.28, albedo, shade);
  crater(nm, lm, vec3(0.60, -0.50, -0.62), 0.18, albedo, shade);
  crater(nm, lm, vec3(-0.70, 0.55, -0.45), 0.15, albedo, shade);
  crater(nm, lm, vec3(0.10, -0.95, -0.30), 0.12, albedo, shade);
  crater(nm, lm, vec3(0.95, 0.25, -0.20), 0.10, albedo, shade);

  // Seas: soft darker blue-grey patches. Then a grain of fine dust.
  float sea = smoothstep(0.46, 0.74,
      0.65 * noise3(nm * 1.8 + 3.0) + 0.35 * noise3(nm * 3.7 + 9.0));
  albedo -= 0.30 * sea;
  albedo += (noise3(nm * 11.0) - 0.5) * 0.08;

  float lambert = dot(nv, lv);
  float lit = smoothstep(-0.18, 0.95, lambert + shade * 0.45);
  vec3 ground = mix(vec3(0.50, 0.58, 0.80), vec3(0.94, 0.96, 1.0),
                    clamp(albedo, 0.0, 1.0));
  vec3 night = vec3(0.045, 0.08, 0.20);
  // Daylight dims a little toward the terminator, like real dust does.
  vec3 col = mix(night, ground * (0.82 + 0.18 * lit), lit);

  // Veins of Seron: thin ridges that breathe, brightest where it's night.
  // Thin threads: only the very crest of the ridge, and mostly on the dark
  // side, where nothing else lights them.
  float v = noise3(nm * 3.4 + vec3(0.0, uTime * 0.04, 0.0));
  float vein = smoothstep(0.965, 0.995, 1.0 - abs(v * 2.0 - 1.0));
  float breathe = 0.6 + 0.4 * sin(uTime * 1.3 + nm.y * 5.0);
  col += SERON * vein * breathe * (0.35 + 0.65 * uFlow) *
         (0.03 + 0.97 * (1.0 - lit));

  // Rim light and the Seron stored inside, glowing at the edge.
  float rim = pow(1.0 - z, 3.0);
  col += SERON * rim * (0.55 + 0.25 * sin(uTime * 1.3));
  col += SERON * wave * 0.22;

  float a = 1.0 - smoothstep(R - 1.0, R + 1.0, d);
  fragColor = vec4(col * a + glowRgb * (1.0 - a), a + glowA * (1.0 - a));
}
