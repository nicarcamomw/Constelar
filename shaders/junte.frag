// The flash of Sunny and Tsuki becoming one, drawn by the GPU in one pass and
// added over the login.
//
// A glow where they stand, a blade of light along the line between them
// (a lens's streak), shafts escaping past the rim from behind, and the rim
// itself lit; then it cools. Gold on Sunny's side, blue on Tsuki's.
#version 460 core
precision highp float;

#include <flutter/runtime_effect.glsl>

uniform vec2 uCenter;  // the body's middle, in logical pixels
uniform float uRadius; // the body's radius
uniform float uTime;   // 0..1: from the blow to its last light
uniform vec2 uAlong;   // the line's direction, unit
uniform float uHalf;   // the weld: half its length, in radii
uniform float uHeat;   // 0..1: how hot it burns (0: no weld, the flash)
uniform float uClock;  // seconds, for what flickers in it

out vec4 fragColor;

const vec3 GOLD = vec3(1.0, 0.66, 0.24);
const vec3 BLUE = vec3(0.30, 0.68, 1.0);

float hash(vec2 p) {
  vec3 q = fract(vec3(p.xyx) * 0.1031);
  q += dot(q, q.yzx + 33.33);
  return fract((q.x + q.y) * q.z);
}

float noise(vec2 p) {
  vec2 i = floor(p), f = fract(p);
  f = f * f * (3.0 - 2.0 * f);
  return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x),
             mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

// The weld while the two sink into each other: a thread of white plasma
// where their surfaces meet, tongues of it licking out to both sides, its
// light spilling over both faces, and a lens's star at each end, where the
// rims are going through each other. Light falls off as light does, with the
// distance, never as a blurred edge.
vec3 weld(vec2 p, vec3 tint) {
  float beyond = max(abs(p.x) - uHalf, 0.0);
  float far = length(vec2(beyond, p.y));
  if (far > 0.88) return vec3(0.0);
  float across = abs(p.y);
  const vec3 white = vec3(1.0, 0.985, 0.96);

  // Thinner and unsteady, as an arc is.
  float waver = 0.75 + 0.5 * noise(vec2(p.x * 7.0, uClock * 9.0));
  vec3 light = white * 0.016 * waver / (far + 0.005) * exp(-far * 7.0);
  light += tint * 0.075 / (far + 0.07) * exp(-far * 2.6);

  // The tongues, streaming away from the line.
  if (beyond <= 0.0 && across < 0.7) {
    float lick = noise(vec2(p.x * 16.0 + uClock, across * 7.0 - uClock * 5.0)) *
                 noise(vec2(p.x * 37.0, across * 12.0 - uClock * 8.0));
    float ends = 1.0 - smoothstep(0.75, 1.0, abs(p.x) / max(uHalf, 0.001));
    light += mix(tint, white, exp(-across * 14.0)) * lick * lick * 5.0 *
             exp(-across * 8.5) * ends;
  }

  // The stars at its ends.
  vec2 e = vec2(abs(p.x) - uHalf, p.y);
  float le = length(e);
  float star = 0.022 / (le + 0.008) * exp(-le * 5.0);
  float streak = exp(-abs(e.y) * 75.0) * exp(-abs(e.x) * 2.6) * 0.8 +
                 exp(-abs(e.x) * 110.0) * exp(-abs(e.y) * 6.5) * 0.55;
  light += (white * star + mix(tint, white, 0.5) * streak) *
           (0.8 + 0.4 * noise(vec2(uClock * 13.0, sign(p.x) * 5.0)));
  // Gone before the edge of what's drawn.
  return light * uHeat * (1.0 - smoothstep(0.35, 0.88, far));
}

void main() {
  vec2 d = (FlutterFragCoord().xy - uCenter) / uRadius;
  // x along the line, y out of it toward Sunny.
  vec2 p = vec2(dot(d, uAlong), dot(d, vec2(uAlong.y, -uAlong.x)));
  float t = uTime, left = 1.0 - t;
  float l = length(p);
  vec3 tint = mix(BLUE, GOLD, smoothstep(-0.12, 0.12, p.y));
  vec3 light = vec3(0.0);

  if (uHeat > 0.0) {
    light = 1.0 - exp(-weld(p, tint) * 1.25);
    light = max(light + (hash(FlutterFragCoord().xy) - 0.5) / 255.0 * step(0.004, light.g), 0.0);
    fragColor = vec4(light, max(light.r, max(light.g, light.b)));
    return;
  }

  float out1 = 1.0 - pow(left, 3.2);

  // The blade along the line, long and hair-thin, and its soft halo.
  float flash = pow(left, 3.4);
  float reach = 0.7 + 3.6 * (1.0 - pow(left, 5.0));
  float run = exp(-abs(p.x) / reach) ;
  light += vec3(1.0, 0.98, 0.95) * 0.014 / (abs(p.y) + 0.006) *
           exp(-abs(p.y) * 9.0) * run * flash;
  light += tint * exp(-abs(p.y) * (9.0 + 14.0 * t)) * run * flash * 0.75;

  // The heart of the blow.
  float burst = pow(left, 6.0);
  vec3 white = mix(tint, vec3(1.0, 0.98, 0.95), 0.7);
  light += white * burst * 0.75 * exp(-l * 2.6);

  // Shafts of light past the rim, from behind the body.
  if (l > 0.98) {
    vec2 way = p / l;
    float shafts = noise(way * 9.0 + vec2(t * 0.6)) * noise(way * 21.0 - vec2(t * 0.9));
    float far2 = exp(-(l - 1.0) / (0.12 + 0.75 * out1));
    light += tint * smoothstep(0.98, 1.03, l) * far2 *
             (0.14 + 3.4 * shafts * shafts) * pow(left, 2.2) * 1.25;
  }

  // The rim, lit for a moment.
  light += tint * exp(-abs(l - 1.0) * 26.0) * pow(left, 3.0) * 0.6;

  // Gone before the edge of what's drawn.
  light *= 1.0 - smoothstep(1.9, 2.5, abs(d.y));

  // Soft shoulder, and grain against banding.
  light = 1.0 - exp(-light * 1.25);
  light += (hash(FlutterFragCoord().xy) - 0.5) / 255.0 * step(0.004, light.g);
  light = max(light, 0.0);
  fragColor = vec4(light, max(light.r, max(light.g, light.b)));
}
