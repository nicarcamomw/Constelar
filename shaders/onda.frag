// The wave between Tsuki and Sunny, as a liquid: the old screen seen through
// a thick, living swell that runs over it and leaves the new one behind.
//
// Drawn only in a band around the front (LiquidWave), never over the whole
// screen: past it the old screen is a plain picture, within it there's
// nothing over the new one.
#version 460 core
precision highp float;

#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;     // the screen, in logical pixels
uniform vec2 uOrigin;   // where it was touched
uniform float uThick;   // half the swell's width
uniform float uGrown;   // 0..1: how much it wavers
uniform float uHeld;    // 0..1: how much of its light is left
uniform float uClock;   // for what moves in it
uniform float uSunny;   // 1 toward Sunny (plasma), 0 toward Tsuki (water)
uniform float uOut;     // how far past the front itself the band reaches
uniform float uFlip;    // 1 where a picture is read upside down
uniform float uBall;    // the drop it's born as: its size (then the front's)
uniform float uFall;    // how far it hangs below the touch
uniform float uBead;    // what of it stays there, or none under -uNeck
uniform float uNeck;    // how readily the two run together
uniform sampler2D uShot; // the old screen
uniform sampler2D uGrain; // chance, 64 by 64 and its first line again

out vec4 fragColor;

float hash(vec2 p) {
  vec3 q = fract(vec3(p.xyx) * 0.1031);
  q += dot(q, q.yzx + 33.33);
  return fract((q.x + q.y) * q.z);
}

// Drawn beforehand (LiquidWave): one look at it is four chances and the way
// between them, that would otherwise be worked out at every point.
float noise(vec2 p) {
  vec2 i = floor(p), f = fract(p);
  f = f * f * (3.0 - 2.0 * f);
  return texture(uGrain, (mod(i, 64.0) + f + 0.5) / 65.0).r;
}

vec3 shot(vec2 p) {
  vec2 at = clamp(p / uSize, 0.001, 0.999);
  at.y = mix(at.y, 1.0 - at.y, uFlip);
  return texture(uShot, at).rgb;
}

// How far the front runs past (or lags) its circle on the way [dir], and how
// that changes round it: four swells crossing. Never over 34 (LiquidWave).
vec2 waver(vec2 dir, vec2 side) {
  float wide = 0.8 + uBall * 0.003;
  vec4 reach = mix(vec4(16.0, 9.0, 5.5, 3.0), vec4(12.0, 9.5, 7.5, 5.0), uSunny);
  vec4 often = vec4(2.1, 3.7, 6.1, 9.7) * wide;
  // Four ways across the screen, one a column.
  const vec4 ax = vec4(0.82, -0.64, 0.97, 0.31), ay = vec4(0.57, 0.77, -0.24, 0.95);
  vec4 at = dir.x * ax + dir.y * ay, turn = side.x * ax + side.y * ay;
  vec4 phase = at * often + vec4(0.6, 2.4, 4.1, 1.3) + uClock * vec4(2.6, -3.4, 4.6, -6.2);
  return vec2(dot(reach, sin(phase)), dot(reach * often * turn, cos(phase))) * uGrown;
}

void main() {
  vec2 p = FlutterFragCoord().xy;
  vec2 o = p - uOrigin, d = o - vec2(0.0, uFall);
  float l = max(length(d), 0.001);
  vec2 dir = d / l, side = vec2(-dir.y, dir.x);

  vec2 w = waver(dir, side);
  float slope = w.y / max(uBall, 40.0);
  // How far from the front itself, not from its circle.
  float far = l - uBall - w.x;
  float s = far * inversesqrt(1.0 + slope * slope);
  vec2 n = normalize(dir - side * slope);
  if (uBead > -uNeck) {
    // Still hanging from the button, by a neck that thins until it parts.
    float up = length(o), bead = up - uBead;
    float h = clamp(0.5 + 0.5 * (bead - s) / uNeck, 0.0, 1.0);
    // What the band, and the mesh past it, go by.
    far = min(far, bead);
    s = mix(bead, s, h) - uNeck * h * (1.0 - h);
    vec2 both = mix(o / max(up, 0.001), n, h);
    n = both / max(length(both), 0.001);
  }
  // All of it is over before the band is.
  float ending = 1.0 - smoothstep(uOut - mix(42.0, 26.0, uSunny), uOut - 8.0, far);

  // The swell: a thick, smooth roll along the front, its crest just past it.
  // Its slope is what bends the light, none at its feet.
  float x = clamp(s / uThick - 0.22, -1.0, 1.0);
  float rest = 1.0 - x * x;
  float tilt = x * rest * 2.6; // -1..1
  float high = rest * rest;

  // Small ripples running ahead.
  float ripple = sin(s * 0.2 - uClock * 9.0) * exp(-max(s - uThick * 0.6, 0.0) / 40.0) *
                 smoothstep(uThick * 0.3, uThick * 1.2, s) * uHeld * ending *
                 (1.0 - uSunny * 0.6);

  vec3 cool = vec3(0.36, 0.80, 1.0), gold = vec3(1.0, 0.70, 0.26);
  vec3 tint = mix(cool, gold, uSunny);
  float uneven = high > 0.0 ? noise(p * 0.026 + vec2(uClock, uClock * 0.7)) - 0.5 : 0.0;
  vec2 slip = side * uneven * 7.0 * high * uHeld;

  vec3 past = vec3(0.0), turned = vec3(0.0);
  float mirror = 0.0;
  if (s > -0.8) {
    // The old screen through it, each color bent by its own much.
    float off = (-tilt * uThick * 0.16 + ripple * 3.4) * uHeld;
    float part = off * 0.24 + 1.4 * high * uHeld;
    past = shot(p + n * off + slip);
    // Ahead of the swell they run together: one look at it is enough.
    if (high > 0.0) {
      past.r = shot(p + n * (off + part) + slip).r;
      past.b = shot(p + n * (off - part) + slip).b;
    }
    // Night falling ahead of the water. LiquidWave goes on with it past the
    // band: the same there.
    past *= 1.0 - (1.0 - uSunny) * 0.58 * uHeld * exp(-max(far - 25.0, 0.0) / 130.0);
  }
  float deep = uThick * 0.78;
  if (s < 0.8 && s > -deep) {
    // Within, the lip still holds the old world, turned over as in a drop,
    // thinning into the new one.
    float left = 1.0 + min(s, 0.0) / deep;
    mirror = left * left * 0.3 * uHeld;
    turned = shot(p - n * s * 2.0 + slip) * mix(vec3(0.5, 0.8, 1.15), vec3(1.12, 0.96, 0.78), uSunny);
  }

  // Its light: the new world shining into it from behind, and a lamp above.
  vec3 light = vec3(0.0);
  if (high > 0.0) {
    vec3 normal = normalize(vec3(n * (tilt * 1.25 + ripple * 0.12) + side * uneven * high * 0.8, 0.85));
    float feet = smoothstep(0.03, 0.35, high);
    float gleam = pow(max(dot(normal, vec3(-n * 0.6, 0.8)), 0.0), 700.0) * feet;
    float glint = pow(max(dot(normal, vec3(-0.35, -0.7, 0.622)), 0.0), 320.0) * feet;
    // A film's colors, faint, where it's seen edge on.
    vec3 film = 0.5 + 0.5 * cos(6.2832 * (vec3(0.0, 0.33, 0.67) + tilt * 0.7 + dot(dir, vec2(0.3, 0.5)) + uneven));
    light += mix(tint, vec3(1.0), 0.55) * gleam * 0.5 + vec3(glint * 0.8);
    light += mix(tint, film, 0.55) * tilt * tilt * high * 0.55;
    light += tint * high * high * 0.12;
    // Water has a color of its own where it's thick.
    light += (1.0 - uSunny) * vec3(0.04, 0.30, 0.58) * high * 0.5;
  }
  // The hair of light where the two worlds meet.
  float near = abs(s);
  light += mix(tint, vec3(1.0), 0.7) * exp(-near) * 0.85 + tint * exp(-near / 10.0) * 0.28;

  if (uSunny > 0.5) {
    // Plasma licking out ahead of it.
    float up = max(s, 0.0) / 74.0;
    if (up < 1.1 && s > -26.0) {
      vec2 q = dir * (2.0 + uBall * 0.013);
      float least = 0.28 + up * 0.55;
      float lick = noise(q * 1.8 - dir * uClock * 2.2 + side * up * 0.8) * 0.6;
      // Where the finer one couldn't light it, it isn't worked out.
      if (lick + 0.4 > least) {
        lick += noise(q * 4.2 - dir * uClock * 4.2 + side * up * 1.5) * 0.4;
        float flame = smoothstep(0.0, 0.48, lick - least) *
                      smoothstep(-26.0, 6.0, s) * exp(-up * 1.1);
        light += mix(vec3(1.0, 0.27, 0.10), gold, smoothstep(0.1, 0.75, flame)) * flame * 0.6 *
                 min(1.0, uBall / 110.0);
      }
    }
  } else if (near < 60.0) {
    // Cold sparks caught in the water.
    vec2 g = p / 5.0, mid = fract(g) - 0.5;
    float spark = step(0.955, hash(floor(g) + floor(uClock * 7.0))) * exp(-dot(mid, mid) * 26.0);
    light += vec3(0.85, 0.95, 1.0) * spark * exp(-near / 16.0) * 1.1;
  }
  light = 1.0 - exp(-light * uHeld * ending * 1.15);

  vec4 c = mix(vec4(past, 1.0), vec4(turned * mirror, mirror), 1.0 - smoothstep(-0.7, 0.7, s));
  c.rgb += light * (1.0 - c.rgb * 0.45);
  c.a = max(c.a, max(light.r, max(light.g, light.b)));
  fragColor = vec4(min(c.rgb, vec3(c.a)), c.a);
}
