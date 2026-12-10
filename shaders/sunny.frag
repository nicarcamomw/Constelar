// Sunny, drawn by the GPU.
//
// uStyle 1: the real Sun as NASA's Solar Dynamics Observatory sees it
// (courtesy of NASA/SDO and the AIA science team): a real time-lapse, its
// frames blended one into the next (uFace to uFaceNext by uMix) so the loops
// of plasma really move; its plasma carried along by slow swirling currents
// (flow-map advection) and boiling in cells that brighten and fade; and a
// heat shimmer.
// uStyle 0: the Sun in visible light: granules (bright cells parted by dark
// lanes, each breathing on its own),
// faculae near the edge and limb darkening like the real one. No other spots:
// La Mancha is the only dark place on Sunny.
//
// Both carry La Mancha (黒点), Sunny's dead zone, at uZone: a hole where its
// light went out, a near-black core where an ember breathes, a penumbra of
// filaments that slide inward, and the plasma around it drawn in. It turns
// with the Sun: the app works out where it shows (uZone.xy) and hides it
// (uZone.z = 0) while it's behind.
//
// Both wear a corona of flickering rays and a few prominences off the rim.
// A touch at uTouch sets off a flare: a ripple of light across the face from
// where it landed, a flash there, and rings of fire leaving the rim (a ragged
// front, a thin echo, a soft shock), the corona and prominences flaring.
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
uniform vec2 uTouch;   // where the last touch landed, in solar radii
uniform float uMix;    // 0..1: how far from uFace to uFaceNext
uniform vec3 uZone;    // La Mancha: center (x, y) and radius, in solar radii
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

vec3 hash33(vec3 p3) {
  p3 = fract(p3 * vec3(0.1031, 0.1030, 0.0973));
  p3 += dot(p3, p3.yxz + 33.33);
  return fract((p3.xxy + p3.yxx) * p3.zyx);
}

// Granules, the Sun's real texture: cells of rising plasma parted by dark
// lanes. Each cell's heart wanders a little and its light breathes on its
// own clock. Returns the lane's width at [p] (0 on a lane, growing toward a
// cell's heart) and, in [beat], that cell's breath, 0..1. Only the 8 cells
// around the nearest corner are looked at: the hearts stay well inside their
// cells, so the nearest two are always among them.
float granules(vec3 p, float t, out float beat) {
  vec3 base = floor(p - 0.5);
  float d1 = 9.0, d2 = 9.0, h1 = 0.0;
  for (float z = 0.0; z < 2.0; z += 1.0) {
    for (float y = 0.0; y < 2.0; y += 1.0) {
      for (float x = 0.0; x < 2.0; x += 1.0) {
        vec3 c = base + vec3(x, y, z);
        vec3 h = hash33(c);
        vec3 heart = c + 0.5 + 0.28 * (h - 0.5) +
                     0.16 * sin(t * (0.25 + 0.3 * h.yzx) + h * 6.2832);
        vec3 v = heart - p;
        float d = dot(v, v);
        if (d < d1) {
          d2 = d1;
          d1 = d;
          h1 = h.x;
        } else if (d < d2) {
          d2 = d;
        }
      }
    }
  }
  beat = 0.5 + 0.5 * sin(t * (0.35 + 0.5 * h1) + h1 * 37.0);
  return sqrt(d2) - sqrt(d1);
}

vec3 toSun(vec3 v) {
  return vec3(uRot.x * v.x + uRot.y * v.z, v.y, -uRot.y * v.x + uRot.x * v.z);
}

vec3 face(vec2 uv) {
  return mix(texture(uFace, uv).rgb, texture(uFaceNext, uv).rgb, uMix);
}

// The plasma's currents at [q]: a slow swirl that drifts.
vec2 current(vec2 q, float t) {
  vec3 at = vec3(q * 2.3, t * 0.09);
  return vec2(noise3(at), noise3(at + vec3(17.0, 9.0, 3.0))) - 0.5;
}

// Where the photo is read for a point [q] of the face (in solar radii from
// the center), once the Sun has turned round its axis like the Sun made of
// light: the point goes back onto the sphere, turns, and is read where the
// photo shows it. The photo holds only the near half, so the far half reads
// it again from behind (the same picture through the sphere): the two
// halves meet at the rim without a seam. Past the rim (the corona's base)
// nothing turns.
vec2 photoAt(vec2 q) {
  float qq = dot(q, q);
  if (qq >= 1.0) return q;
  vec3 n = toSun(vec3(q, sqrt(1.0 - qq)));
  return n.xy;
}

// The photo at [q] (in solar radii from the center), turned round its axis
// ([photoAt]), its plasma carried along by the currents. Flow-map
// advection: two copies slide along the currents half a cycle apart and
// take turns, so it streams on forever without stretching. The limb holds
// still.
vec3 photo(vec2 q, float t) {
  vec2 r = photoAt(q);
  float hold = 1.0 - smoothstep(0.72, 1.0, length(q));
  vec2 flow = current(q, t) * 0.26 * hold;
  // Around La Mancha the plasma is drawn in, as if it were swallowed.
  if (uZone.z > 0.0) {
    vec2 toZone = uZone.xy - q;
    float pull = smoothstep(uZone.z * 3.2, uZone.z * 0.8, length(toZone));
    flow += normalize(toZone + 1e-5) * 0.09 * pull;
  }
  vec2 shimmer = vec2(noise3(vec3(q * 6.0, t * 0.5)),
                      noise3(vec3(q * 6.0 + 9.0, t * 0.5))) - 0.5;
  r += shimmer * 0.008 * hold;
  float cycle = t * 0.22;
  float p0 = fract(cycle), p1 = fract(cycle + 0.5);
  float w = abs(1.0 - 2.0 * p0);
  const float k = 0.5 / 1.15;
  vec3 a = face(0.5 + (r - flow * p0) * k);
  vec3 b = face(0.5 + (r - flow * p1) * k);
  return mix(a, b, w);
}

// La Mancha over the face [col] at [q]: foreshortened where it sits on the
// sphere. Umbra almost black, with an ember that breathes in its depth; a
// penumbra of filaments that slide inward; a darker rim of cooled plasma.
vec3 mancha(vec3 col, vec2 q, float t) {
  if (uZone.z <= 0.0) return col;
  vec2 c = uZone.xy;
  float muC = sqrt(max(0.05, 1.0 - dot(c, c)));
  vec2 e = normalize(c + 1e-5);
  vec2 dq = q - c;
  vec2 local = vec2(dot(dq, e) / muC, dot(dq, vec2(-e.y, e.x)));
  float dl = length(local);
  if (dl > uZone.z * 2.2) return col;
  // Its shape and filaments are read upright, as the screen stands: only
  // the foreshortening follows where it sits. (Read along the line to the
  // center, they spun round as it crossed the middle of the face.)
  vec2 upright = e * local.x + vec2(-e.y, e.x) * local.y;
  vec2 dir = upright / (dl + 1e-5);
  // A soft, uneven outline (never a polygon).
  float lump = 1.0 + 0.42 * (noise3(vec3(dir * 1.3, 3.0)) - 0.5) +
               0.16 * (noise3(vec3(dir * 3.2, 7.0)) - 0.5);
  float r = dl / (uZone.z * lump);
  // Penumbra: fine radial filaments, crawling toward the core.
  // Streaks: fine across, long along the radius, sliding inward.
  float fil = noise3(vec3(dir * 13.0, r * 1.4 + t * 0.3));
  float crawl = noise3(vec3(dir * 5.0, r * 4.0 + t * 0.45));
  float penumbra = 1.0 - smoothstep(0.82, 1.08, r);
  float umbra = 1.0 - smoothstep(0.32, 0.52, r);
  float shade = mix(1.0, 0.3 + 0.32 * fil + 0.1 * crawl, penumbra);
  shade = mix(shade, 0.03, umbra);
  vec3 outCol = col * shade;
  // Penumbra warms toward brown-red, as cooled plasma does.
  outCol = mix(outCol, outCol * vec3(1.1, 0.75, 0.55), penumbra * (1.0 - umbra) * 0.5);
  // A faint ring of cooled plasma just outside it.
  outCol *= 1.0 - 0.16 * smoothstep(1.9, 1.15, r) * (1.0 - penumbra);
  // The ember: something down there, breathing slowly.
  float breath = 0.55 + 0.45 * sin(t * 0.6) * sin(t * 0.23 + 1.0);
  outCol += vec3(0.8, 0.1, 0.03) * exp(-r * r / 0.05) * breath * 0.6;
  outCol += vec3(1.0, 0.42, 0.12) * exp(-r * r / 0.006) * breath * 0.35;
  // At the very edge it thins to a line: let it slip away softly.
  return mix(col, outCol, smoothstep(0.06, 0.22, muC));
}

void main() {
  vec2 p = FlutterFragCoord().xy - uSize * 0.5;
  float d = length(p);
  float R = uRadius;
  float edge = uSize.x * 0.5;
  // The box's corners hold nothing: done at once.
  if (d > edge) {
    fragColor = vec4(0.0);
    return;
  }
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
  // A touch's rings: a ragged front of fire, a thin echo behind it, and a
  // soft shock ahead, all leaving the rim.
  float ring = 0.0, echo = 0.0, shock = 0.0;
  if (uPulse > 0.0) {
    float k = (beyond - uPulse * 1.15 * (0.88 + 0.24 * rays)) / 0.055;
    ring = exp(-k * k) * flare * 0.8;
    float e = (beyond - uPulse * 0.72) / 0.03;
    echo = exp(-e * e) * flare * 0.45;
    float s = (beyond - uPulse * 1.5) / 0.22;
    shock = exp(-s * s) * flare * 0.22;
    prom *= 1.0 + 2.2 * flare;
  }
  float fade = 1.0 - smoothstep(edge * 0.74, edge, d);
  vec3 coronaRgb = mix(SOL, CORAZON, exp(-beyond / 0.08) * (1.0 - 0.7 * real));
  vec3 glowRgb = coronaRgb * corona + SOL_DEEP * glow + SOL_DEEP * prom +
                 CORAZON * ring + SOL * echo + SOL_DEEP * shock;
  float glowA = corona + glow + prom + ring + echo + shock;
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
    vec3 at = vec3(q * 6.0, t * 0.7);
    float boil = 0.72 + 0.32 * noise3(at) + 0.2 * noise3(at * 2.7 + vec3(0.0, 0.0, t * 0.8));
    col *= boil;
    col = pow(col, vec3(0.92)) * 1.16;
  } else {
    vec3 n = toSun(vec3(q, mu));
    // The surface boils. Up close the Sun is fine grain: tiny cells of
    // plasma, too small to see one by one at this size, so they read as a
    // soft simmer that never sits still. Over them, wide patches of light
    // (supergranules) swell, fade and drift, slowly but visibly; and a slow
    // current carries it all. Calmer toward the rim.
    vec3 drift = vec3(noise3(n * 2.5 + vec3(0.0, 0.0, t * 0.11)),
                      noise3(n * 2.5 + vec3(5.0, 1.0, t * 0.09)), 0.0) - 0.5;
    float beat;
    float lane = granules(n * 52.0 + drift * 4.0, t * 2.2, beat);
    float grain = smoothstep(0.0, 0.55, lane) * (0.6 + 0.4 * beat);
    vec3 m = n * 6.0 + drift * 1.5;
    float patches = 0.65 * noise3(m + vec3(0.0, 0.0, t * 0.34)) +
                    0.35 * noise3(m * 2.1 + vec3(3.0, 7.0, -t * 0.47));
    float near = smoothstep(0.05, 0.5, mu);
    float gran = 0.9 + near * (0.055 * grain - 0.025 + 0.2 * (patches - 0.5));
    // It boils as SDO's Suns do: cells of plasma, held on the sphere so they
    // turn with it, brightening and fading as they churn.
    vec3 cells = vec3(n * 7.0);
    float boil = 0.5 * noise3(cells + vec3(0.0, 0.0, t * 0.7)) +
                 0.5 * noise3(cells * 2.4 + vec3(4.0, 2.0, t * 0.95));
    gran *= 1.0 + near * 0.3 * (boil - 0.5);
    // Faculae: bright patches that show near the edge, flickering.
    float fac = smoothstep(0.6, 0.78, noise3(n * 6.0 + vec3(3.0, 3.0, 3.0 + t * 0.12))) *
                pow(1.0 - mu, 1.4);
    float intensity = gran + 0.3 * fac;
    // Limb darkening (Eddington), and the edge turns redder.
    float limb = 0.45 + 0.55 * pow(mu, 0.6);
    vec3 center = mix(SOL, CORAZON, 0.55);
    vec3 face = mix(EMBER, mix(SOL_DEEP, center, smoothstep(0.25, 0.95, mu)),
                    smoothstep(0.0, 0.3, mu));
    col = face * intensity * limb * 1.08;
  }
  col = mancha(col, q, t);
  if (uPulse > 0.0) {
    // A ripple of light runs out across the face from where it was touched,
    // and the spot itself flashes.
    float s = length(q - uTouch);
    float front = s - uPulse * 2.4;
    float ripple = exp(-front * front / 0.02) * (0.6 + 0.4 * sin(front * 40.0));
    float flash = exp(-s * s / (0.02 + 0.15 * uPulse));
    col += (CORAZON * ripple * 0.5 + SOL * flash * 0.9) * flare;
    col += CORAZON * flare * 0.12;
  }

  float a = 1.0 - smoothstep(R - 1.0, R + 1.0, d);
  fragColor = vec4(col * a + glowRgb * (1.0 - a), a + glowA * (1.0 - a));
}
