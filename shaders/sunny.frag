// Sunny, drawn by the GPU.
//
// uStyle 1: the real Sun as NASA's Solar Dynamics Observatory sees it
// (courtesy of NASA/SDO and the AIA science team): a real time-lapse, its
// frames blended one into the next (uFace to uFaceNext by uMix) so the loops
// of plasma really move, wrapped on a sphere that turns; its plasma carried along by slow swirling currents
// (flow-map advection) and boiling in cells that brighten and fade; and a
// heat shimmer.
// uStyle 2: the Sun in visible light worn on the real one: the 304 Å
// time-lapse's texture (its chromosphere, cells and filaments that really
// move) in the photosphere's colors, with its limb darkening.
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
uniform float uPart;   // 0 = its face, 1 = the light around it
uniform float uMix;    // 0..1: how far from uFace to uFaceNext
uniform vec3 uZone;    // La Mancha: center (x, y) and radius, in solar radii
uniform vec4 uTone;    // the hour's tone: a tint, after a little to grey
// An SDO frame (disc radius = 1/1.15 of the half side) and the one after it;
// in visible light, the noise and the granules of sunny_grain.frag.
uniform sampler2D uFace;
uniform sampler2D uFaceNext;

out vec4 fragColor;

// The hour's tone (see BodyTone): a tint over its colors, after part of
// them has gone to grey. (1, 1, 1, 0) leaves them as they are.
vec3 toned(vec3 c) {
  float grey = dot(c, vec3(0.2126, 0.7152, 0.0722));
  return mix(c, vec3(grey), uTone.a) * uTone.rgb;
}

const float PI = 3.14159265;
const vec3 CORAZON = vec3(1.0, 0.957, 0.863);
const vec3 SOL = vec3(1.0, 0.71, 0.278);
const vec3 SOL_DEEP = vec3(1.0, 0.478, 0.184);
const vec3 EMBER = vec3(0.62, 0.20, 0.08);
// The 304 Å frames' average light over the disc, and how much of their
// contrast the visible Sun keeps.
const float SKIN_MEAN = 0.19;
const float SKIN_CONTRAST = 0.3;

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

float noise2(vec2 p) {
  vec2 i = floor(p), f = fract(p);
  f = f * f * (3.0 - 2.0 * f);
  vec4 h = fract((vec4(i.x, i.x + 1.0, i.x, i.x + 1.0) * 0.1031 +
                  vec4(i.y, i.y, i.y + 1.0, i.y + 1.0) * 0.1137));
  h = fract((h + 33.33) * (h * 17.17 + 5.31) * (h + 1.7));
  return mix(mix(h.x, h.y, f.x), mix(h.z, h.w, f.x), f.y);
}

// The same soft noise as noise3, read from a picture (sunny_grain.frag)
// where that one works out eight hashes: one read for each. Only in visible
// light, whose face is made of it.
float grain3(vec3 p) {
  vec3 i = floor(p);
  vec3 f = fract(p);
  f = f * f * (3.0 - 2.0 * f);
  vec2 at = mod(i.xy + vec2(37.0, 17.0) * i.z, 256.0) + f.xy + 0.5;
  vec2 layers = texture(uFace, at / 257.0).rg;
  return mix(layers.x, layers.y, f.z);
}

// Granules, the Sun's real texture: cells of rising plasma parted by dark
// lanes, from the block of them in sunny_grain.frag. Returns the lane's width
// at [p], in cells (0 on a lane, growing toward a cell's heart) and that
// cell's number, 0..1.
vec2 slice(vec2 q, float z) {
  z = mod(z, 60.0);
  float row = floor(z / 8.0);
  vec2 corner = vec2(z - 8.0 * row, row) * 62.0 + 1.0;
  return texture(uFaceNext, (corner + q) / 496.0).rg;
}
vec2 granules(vec3 p) {
  vec3 q = mod(p, 12.0) * 5.0;
  float z = q.z - 0.5;
  float below = floor(z);
  return mix(slice(q.xy, below), slice(q.xy, below + 1.0), z - below);
}

vec3 toSun(vec3 v) {
  return vec3(uRot.x * v.x + uRot.y * v.z, v.y, -uRot.y * v.x + uRot.x * v.z);
}

vec3 face(vec2 uv) {
  return mix(texture(uFace, uv).rgb, texture(uFaceNext, uv).rgb, uMix);
}

// One side of the globe: the photo at [r] (solar radii from its middle). The
// four sides are the same photo, each mirrored its own way, so a side never
// looks like the one next to it.
vec3 side(vec2 r, float k) {
  float id = mod(k, 4.0);
  r *= vec2(mod(id, 2.0) > 0.5 ? -1.0 : 1.0, id > 1.5 ? -1.0 : 1.0);
  return face(0.5 + r * (0.5 / 1.15));
}

// The photo wrapped on the sphere, at [n] (a point of the Sun, turned with
// it). SDO only sees one face, so the globe has four sides a quarter turn
// apart, each the photo laid back on the sphere it was taken from: seen
// straight on, a side is the photo as it was. Where two meet they melt into
// each other. The plasma streams by flow-map advection: two copies slide
// along slow currents half a cycle apart and take turns, so it runs on
// forever without stretching. The currents are waves bent by other waves, on
// the sphere itself: they turn with the Sun, and cost a few sines a pixel
// where noise would cost dozens of hashes.
vec3 photo(vec3 n, float t) {
  float s = atan(n.x, n.z) / (0.5 * PI) + 4.0;
  float k = floor(s + 0.5);
  float off = s - k; // -0.5..0.5: across this side
  float wide = sqrt(max(0.0, 1.0 - n.y * n.y));

  vec3 bent = n * 4.3 + 1.6 * sin(n.yzx * 3.7 + vec3(t * 0.11, 2.0, -t * 0.09));
  vec2 flow = sin(vec2(bent.x + bent.z * 1.3, bent.y * 1.2 - bent.x + 2.0)) * 0.085;
  vec2 shimmer = sin(vec2(dot(n, vec3(23.0, 13.0, 17.0)) + t * 1.9,
                          dot(n, vec3(15.0, -21.0, 11.0)) - t * 1.6)) * 0.0022;
  // Around La Mancha the plasma is drawn in, as if it were swallowed.
  vec3 pull = vec3(0.0);
  if (uZone.z > 0.0) {
    float facing = sqrt(max(0.0, 1.0 - dot(uZone.xy, uZone.xy)));
    vec3 toZone = toSun(vec3(uZone.xy, facing)) - n;
    float near = smoothstep(uZone.z * 3.2, uZone.z * 0.8, length(toZone));
    pull = normalize(toZone + 1e-5) * 0.09 * near * smoothstep(0.05, 0.3, facing);
  }

  float cycle = t * 0.22;
  float p0 = fract(cycle), p1 = fract(cycle + 0.5);
  float w = abs(1.0 - 2.0 * p0);
  float melt = 0.5 * smoothstep(0.24, 0.5, abs(off));
  vec3 col = vec3(0.0);
  for (float i = 0.0; i < 2.0; i += 1.0) {
    float part = i < 0.5 ? 1.0 - melt : melt;
    if (part <= 0.0) continue;
    float ki = k + i * sign(off);
    float lon = (s - ki) * 0.5 * PI, mid = ki * 0.5 * PI;
    vec2 r = vec2(sin(lon) * wide, n.y);
    // The limb of the photo holds still.
    float hold = 1.0 - smoothstep(0.72, 1.0, length(r));
    vec2 run = flow * hold +
               vec2(cos(mid) * pull.x - sin(mid) * pull.z, pull.y);
    r += shimmer * hold;
    col += part * mix(side(r - run * p0, ki), side(r - run * p1, ki), w);
  }
  return col;
}

// La Mancha over the face [col] at [q]: foreshortened where it sits on the
// sphere. Umbra almost black, with an ember that breathes in its depth; a
// penumbra of filaments that slide inward; a darker rim of cooled plasma.
vec3 mancha(vec3 col, vec2 q, float t) {
  if (uZone.z <= 0.0) return col;
  vec2 c = uZone.xy;
  float muC = sqrt(max(0.05, 1.0 - dot(c, c)));
  // Where this is on the surface from its heart, by the Sun's own east and
  // north: it's part of the sphere, so it only turns as the sphere does,
  // never round itself.
  vec3 heart = toSun(vec3(c, sqrt(max(0.0, 1.0 - dot(c, c)))));
  vec3 east = normalize(vec3(heart.z, 0.0, -heart.x));
  vec3 from = toSun(vec3(q, sqrt(max(0.0, 1.0 - dot(q, q))))) - heart;
  vec2 local = vec2(dot(from, east), dot(from, cross(heart, east)));
  float dl = length(local);
  if (dl > uZone.z * 2.2) return col;
  vec2 dir = local / (dl + 1e-5);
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
  if (d > edge || (uPart < 0.5 ? d > R + 1.5 : d < R - 5.0)) {
    fragColor = vec4(0.0);
    return;
  }
  float t = uTime;
  // Its light around it, for the visible Sun, is the visible Sun's.
  float real = uStyle > 1.5 ? 0.0 : clamp(uStyle, 0.0, 1.0);
  bool skin = uStyle > 1.5;
  float flare = uPulse > 0.0 ? pow(1.0 - uPulse, 1.5) : 0.0;
  vec2 q = p / R;

  // ── Around it: corona, glow, prominences, a touch's flare ──
  // Drawn apart from the face and under it.
  if (uPart > 0.5) {
  float beyond = max(d - R, 0.0) / R;
  vec2 dir = d > 0.0 ? p / d : vec2(1.0, 0.0);
  // Three sizes of streamer, each turned from the others so none of their
  // edges line up.
  float rays = 0.36 * noise2(dir * 2.2 + vec2(t * 0.13, 40.0 - t * 0.11)) +
               0.36 * noise2(mat2(0.8, 0.6, -0.6, 0.8) * dir * 4.1 +
                             vec2(20.0 - t * 0.17, t * 0.15 + 60.0)) +
               0.28 * noise2(mat2(0.28, 0.96, -0.96, 0.28) * dir * 8.0 +
                             vec2(90.0 + t * 0.22, 30.0 - t * 0.2));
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
  // The plasma at the limb shines a little past it (the corona's base), and
  // turns with the rest.
  if (real > 0.0 && beyond < 0.15) {
    vec3 limb = photo(toSun(vec3(dir * 0.96, 0.28)), t) *
                0.7 * exp(-beyond / 0.045) * real;
    glowRgb += limb;
    glowA += max(limb.r, max(limb.g, limb.b));
  }
  glowRgb *= fade;
  glowA = clamp(glowA * fade, 0.0, 1.0);
  fragColor = vec4(toned(glowRgb), glowA);
  return;
  }

  // ── Its face ──
  float mu = sqrt(max(0.0, 1.0 - dot(q, q)));
  vec3 col;
  if (real > 0.5 || skin) {
    vec3 n = toSun(vec3(q, mu));
    col = photo(n, t);
    // It boils: cells of plasma brighten and fade, each in its own time, in
    // their place on the sphere.
    vec3 cells = sin(n * 11.0 + 2.2 * sin(n.zxy * 7.0));
    float slow = 0.5 + 0.5 * sin(t * 0.8 + 2.4 * (cells.x * cells.y + cells.z));
    vec3 grains = sin(n * 29.0 + 2.6 * sin(n.yzx * 17.0));
    float quick = 0.5 + 0.5 * sin(t * 1.5 + 2.4 * (grains.x * grains.z + grains.y));
    col *= 0.78 + 0.26 * slow + 0.16 * quick;
    if (skin) {
      // Its light, measured against the time-lapse's own average, sets
      // how bright the photosphere is there: the same cells, in its colors.
      float k = dot(col, vec3(0.2126, 0.7152, 0.0722)) / SKIN_MEAN;
      float intensity = mix(1.0, k, SKIN_CONTRAST);
      float limb = 0.45 + 0.55 * pow(mu, 0.6);
      vec3 center = mix(SOL, CORAZON, 0.55);
      vec3 face = mix(EMBER, mix(SOL_DEEP, center, smoothstep(0.25, 0.95, mu)),
                      smoothstep(0.0, 0.3, mu));
      col = face * intensity * limb * 1.08;
    } else {
    col = pow(col, vec3(0.92)) * 1.16;
    // A ball, not a disc: it falls off toward the edge, and the very rim
    // glows, as the Sun's does in this light.
    col *= 0.62 + 0.38 * smoothstep(0.0, 0.62, mu);
    col += SOL * pow(1.0 - mu, 5.0) * 0.55;
    }
  } else {
    vec3 n = toSun(vec3(q, mu));
    // The surface boils. Up close the Sun is fine grain: tiny cells of
    // plasma, too small to see one by one at this size, so they read as a
    // soft simmer that never sits still. Over them, wide patches of light
    // (supergranules) swell, fade and drift, slowly but visibly; and a slow
    // current carries it all. Calmer toward the rim.
    vec3 drift = vec3(grain3(n * 2.5 + vec3(0.0, 0.0, t * 0.11)),
                      grain3(n * 2.5 + vec3(5.0, 1.0, t * 0.09)), 0.0) - 0.5;
    // The cells well up and sink: the sphere moves out and in through the
    // block, so each one swells, shifts and gives way to another in place.
    // Each one's light breathes too, on its own clock.
    vec2 cell = granules(n * (52.0 + 0.8 * sin(t * 0.31)) + drift * 4.0);
    float beat = 0.5 + 0.5 * sin(t * (0.77 + 1.1 * cell.y) + cell.y * 37.0);
    float grain = smoothstep(0.0, 0.55, cell.x) * (0.6 + 0.4 * beat);
    vec3 m = n * 6.0 + drift * 1.5;
    float patches = 0.65 * grain3(m + vec3(0.0, 0.0, t * 0.34)) +
                    0.35 * grain3(m * 2.1 + vec3(3.0, 7.0, -t * 0.47));
    float near = smoothstep(0.05, 0.5, mu);
    float gran = 0.9 + near * (0.055 * grain - 0.025 + 0.2 * (patches - 0.5));
    // It boils as the SDO looks do: cells of plasma, held on the sphere so
    // they turn with it, brightening and fading as they churn.
    vec3 cells = n * 7.0;
    float boil = 0.5 * grain3(cells + vec3(0.0, 0.0, t * 0.7)) +
                 0.5 * grain3(cells * 2.4 + vec3(4.0, 2.0, t * 0.95));
    gran *= 1.0 + near * 0.3 * (boil - 0.5);
    // Faculae: bright patches that show near the edge, flickering.
    float fac = smoothstep(0.6, 0.78, grain3(n * 6.0 + vec3(3.0, 3.0, 3.0 + t * 0.12))) *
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
  fragColor = vec4(toned(col) * a, a);
}
