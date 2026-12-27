// Tsuki, drawn by the GPU from the real Moon: NASA's LRO color map and
// LOLA elevation (CGI Moon Kit, NASA's Scientific Visualization Studio),
// wrapped on a sphere that turns.
//
// - Relief: normals from the elevation map, so crater walls and mountains
//   catch the light and throw it away along the terminator.
// - Light: Lommel-Seeliger, the way the real Moon reflects (why a full moon
//   looks flat and bright edge to edge), with a slow drift of the sun.
// - Earthshine: the night side keeps a faint blue ghost of itself.
// - Tsuki's own (uStyle 1): a breath of Seron at the rim, glints that
//   twinkle on the night side, an aura that grows with the flow, and the
//   wave a touch sends out.
// - Around her, a few rocks of space drift on slow tilted orbits: solids
//   with broken sides and pits of their own, tumbling, lit by the same sun, passing behind her and in front of her.
#version 460 core
precision highp float;

#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;    // the box, in logical pixels
uniform float uTime;   // seconds (stands still with reduced motion)
uniform float uRadius; // the moon's radius
uniform float uFlow;   // 0..1: how strong the Seron stream is
uniform float uPulse;  // 0 = none; 0..1 = a touch's wave, on its way out
uniform vec2 uRot;     // cos and sin of how far she has turned
uniform float uStyle;  // 0 = the real Moon; 1 = Tsuki (with her Seron)
uniform vec2 uTouch;   // where the last touch landed, in radii from her middle
uniform float uPart;   // 0 = her face, 1 = the light around her, 2 = a rock,
                       // 3 = her ground, laid flat
// The rock being drawn (part 2): center (x, y) from her middle, size, and
// depth (> 0 in front of her); and which one it is.
uniform vec4 uRock;
uniform float uIndex;
// Where the Sun is, seen from her, in the view's space (x right, y down,
// z toward the viewer): behind her when new, behind us when full, to her
// right or left between. Comes from the real phase of the day.
uniform vec3 uSun;
uniform vec4 uTone;
uniform sampler2D uColor;  // equirectangular albedo
// Her ground (made once, by part 3): the slope east and north in r and g,
// its fine light and dark in b. While part 3 makes it, the elevation map.
uniform sampler2D uGround;

out vec4 fragColor;

// The hour's tone (see BodyTone): a tint over her colors, after part of
// them has gone to grey. (1, 1, 1, 0) leaves them as they are.
vec3 toned(vec3 c) {
  float grey = dot(c, vec3(0.2126, 0.7152, 0.0722));
  return mix(c, vec3(grey), uTone.a) * uTone.rgb;
}

const float PI = 3.14159265;
const vec3 SERON = vec3(0.357, 0.761, 1.0);
const vec3 ASTRAL = vec3(0.549, 0.486, 1.0);
const vec3 LUNA_LIGHT = vec3(0.93, 0.95, 1.0);

float hash12(vec2 p) {
  vec3 p3 = fract(vec3(p.xyx) * 0.1031);
  p3 += dot(p3, p3.yzx + 33.33);
  return fract((p3.x + p3.y) * p3.z);
}

float hash1(float n) { return fract(sin(n * 127.1) * 43758.5453); }

vec3 spinAround(vec3 v, vec3 k, float a) {
  float c = cos(a), s = sin(a);
  return v * c + cross(k, v) * s + k * dot(k, v) * (1.0 - c);
}

// The larger of two distances, their edge worn round by [k].
float smax(float a, float b, float k) {
  float h = max(k - abs(a - b), 0.0) / k;
  return max(a, b) + h * h * k * 0.25;
}

// What a rock is made of: a long lump, broken off flat on some sides (its
// planes) and hit a few times (its pits). Worked out once a pixel, not once
// a step.
struct Stone {
  vec3 stretch;
  vec4 plane0, plane1, plane2, plane3;
  vec4 pit0, pit1;
};

vec4 chip(vec3 way, vec3 h, float far) {
  return vec4(normalize(way + (h - 0.5) * 0.9), far);
}

// How far [p] is from the stone's surface (its longest side is about 1).
float stoneAt(vec3 p, Stone s) {
  float d = length(p * s.stretch) - 0.95;
  d = smax(d, dot(p, s.plane0.xyz) - s.plane0.w, 0.14);
  d = smax(d, dot(p, s.plane1.xyz) - s.plane1.w, 0.10);
  d = smax(d, dot(p, s.plane2.xyz) - s.plane2.w, 0.12);
  d = smax(d, dot(p, s.plane3.xyz) - s.plane3.w, 0.08);
  d = smax(d, s.pit0.w - length(p - s.pit0.xyz), 0.09);
  d = smax(d, s.pit1.w - length(p - s.pit1.xyz), 0.07);
  return d;
}

// The maps' middle latitudes, where nothing is stretched, repeated without a
// seam: every other copy is mirrored.
vec2 mirrored(vec2 uv) {
  vec2 m = abs(fract(uv * vec2(0.5, 1.0)) * 2.0 - 1.0);
  return vec2(m.x, 0.25 + 0.5 * m.y);
}

// A slope kept in a byte: most of them are faint, so those get most of it.
float packed(float s) {
  return 0.5 + 0.5 * sign(s) * sqrt(min(abs(s), 1.0));
}
vec2 slopeOf(vec2 b) {
  vec2 s = b * 2.0 - 1.0;
  return s * abs(s);
}

// Her ground at [uv]: how it slopes, from the elevation map, and below what
// the map resolves more of the same: her own ground again, many times
// smaller. Toward the poles the map bunches up, so that fades there.
vec4 groundAt(vec2 uv) {
  const vec2 texel = vec2(1.0 / 1024.0, 1.0 / 512.0);
  float hE = texture(uGround, uv + vec2(texel.x, 0.0)).r;
  float hW = texture(uGround, uv - vec2(texel.x, 0.0)).r;
  float hN = texture(uGround, uv - vec2(0.0, texel.y)).r;
  float hS = texture(uGround, uv + vec2(0.0, texel.y)).r;
  vec2 fine = uv * 6.0 + vec2(0.37, 0.11);
  float f0 = texture(uGround, mirrored(fine)).r;
  float fE = texture(uGround, mirrored(fine + vec2(0.0022, 0.0))).r - f0;
  float fN = texture(uGround, mirrored(fine - vec2(0.0, 0.0044))).r - f0;
  float calm = smoothstep(0.25, 0.7, sin(uv.y * PI));
  vec2 slope = 5.5 * vec2(hE - hW, hN - hS) + 2.6 * calm * vec2(fE, fN);
  float shade = calm * (texture(uColor, mirrored(fine)).r - 0.55);
  return vec4(packed(slope.x), packed(slope.y), 0.5 + 0.5 * shade, 1.0);
}

// The rock at pixel [p] (from the box's center): its premultiplied color. A
// solid that tumbles: each pixel looks along its ray for the surface, then lights it,
// with the Moon's own ground as its grain.
vec4 rock(vec4 r, vec2 p, vec3 light, float magic, float wave, float edge) {
  float fi = uIndex + 1.0;
  vec2 c = r.xy;
  float size = r.z * 1.25;
  vec2 q = (p - c) / size;
  float room = 1.1 - dot(q, q);
  if (room <= 0.0) return vec4(0.0);

  vec3 h = vec3(hash1(fi * 13.7), hash1(fi * 17.3), hash1(fi * 19.1));
  vec3 g = vec3(hash1(fi * 23.9), hash1(fi * 29.3), hash1(fi * 31.7));
  Stone s;
  s.stretch = vec3(1.0, 1.15 + 0.45 * h.x, 1.1 + 0.35 * h.y);
  s.plane0 = chip(vec3(0.6, 0.7, 0.2), h, 0.50 + 0.12 * g.x);
  s.plane1 = chip(vec3(-0.7, 0.3, 0.6), g, 0.52 + 0.14 * g.y);
  s.plane2 = chip(vec3(0.1, -0.8, 0.5), h.zxy, 0.46 + 0.12 * g.z);
  s.plane3 = chip(vec3(0.5, -0.2, -0.8), g.yzx, 0.48 + 0.14 * h.z);
  s.pit0 = vec4(normalize(g - 0.5) * 0.80, 0.30);
  s.pit1 = vec4(normalize(h.zxy - 0.5) * 0.78, 0.21);

  // It's the ray and the light that turn, not the rock.
  vec3 axis = normalize(vec3(h.x - 0.5, 0.6, g.x - 0.5));
  float a = uTime * (0.12 + 0.3 * h.y) * (h.z > 0.5 ? 1.0 : -1.0) + g.y * 6.2832;
  float start = sqrt(room);
  vec3 from = spinAround(vec3(q, start), axis, a);
  vec3 way = spinAround(vec3(0.0, 0.0, -1.0), axis, a);
  vec3 sun = spinAround(light, axis, a);

  float t = 0.0, closest = 9.0, at = 0.0;
  for (int k = 0; k < 7; k++) {
    float d = stoneAt(from + way * t, s);
    if (d < closest) {
      closest = d;
      at = t;
    }
    if (d < 0.012 || t > 2.0 * start) break;
    t += d;
  }
  // Its edge, a pixel soft.
  float cover = 1.0 - clamp((closest - 0.012) * size * 2.2, 0.0, 1.0);
  if (cover <= 0.0) return vec4(0.0);

  vec3 hit = from + way * at;
  const vec2 e = vec2(0.04, 0.0);
  vec3 n = normalize(vec3(stoneAt(hit + e.xyy, s), stoneAt(hit + e.yxy, s),
                          stoneAt(hit + e.yyx, s)) - closest);
  // Its grain: the Moon's ground, small.
  // Laid on from the side it faces most, so it never smears.
  vec3 side = abs(n);
  vec2 ground = side.x > max(side.y, side.z) ? hit.yz
                : side.y > side.z            ? hit.zx
                                             : hit.xy;
  ground = ground * vec2(0.075, 0.15) + h.xy * 3.0;
  vec2 here = mirrored(ground);
  // In a mirrored copy it slopes the other way.
  vec2 slope = 0.7 * slopeOf(texture(uGround, here).rg) *
               sign(fract(ground * vec2(0.5, 1.0)) - 0.5) * vec2(1.0, -1.0);
  float g0 = texture(uColor, here).r;
  n = normalize(n - (side.x > max(side.y, side.z) ? vec3(0.0, slope)
                     : side.y > side.z ? vec3(slope.y, 0.0, slope.x)
                                       : vec3(slope, 0.0)));

  float lit = max(dot(n, sun), 0.0);
  // What stands between it and the sun: the far wall of a pit.
  float shade = clamp(0.35 + stoneAt(hit + sun * 0.2, s) / 0.16, 0.0, 1.0);
  float facing = max(dot(n, -way), 0.0);

  vec3 stone = mix(vec3(0.40, 0.385, 0.37), vec3(0.30, 0.31, 0.34), h.z) *
               (0.8 + 0.45 * g.z) * (0.55 + 0.9 * g0);
  // As dust reflects: flat where the sun hits, gone fast where it doesn't.
  vec3 col = stone * 2.3 * shade * lit / (0.35 + 0.65 * (lit + facing)) *
             vec3(1.0, 0.985, 0.95);
  // Earthshine on its dark side, and Seron catching its edge.
  col += stone * vec3(0.17, 0.23, 0.38);
  col += SERON * pow(1.0 - facing, 2.0) * (0.05 + 0.35 * wave) * magic;
  col = vec3(1.0) - exp(-col * 1.35);
  float fade = 1.0 - smoothstep(edge * 0.86, edge * 0.99, length(c) + size);
  float alpha = cover * fade;
  return vec4(col * alpha, alpha);
}

vec4 over(vec4 top, vec4 under) { return top + under * (1.0 - top.a); }

vec3 tilt(vec3 v) {
  const float ct = 0.966, st = 0.259; // 15 degrees: the poles lean in
  return vec3(v.x, ct * v.y - st * v.z, st * v.y + ct * v.z);
}

vec3 turn(vec3 v) {
  return vec3(uRot.x * v.x + uRot.y * v.z, v.y, -uRot.y * v.x + uRot.x * v.z);
}

void main() {
  if (uPart > 2.5) {
    fragColor = groundAt(FlutterFragCoord().xy / uSize);
    return;
  }
  vec2 p = FlutterFragCoord().xy - uSize * 0.5;
  float d = length(p);
  float R = uRadius;
  float edge = uSize.x * 0.5;
  // The box's corners hold nothing: done at once.
  if (d > edge || (uPart < 0.5 && d > R + 1.5) ||
      (uPart == 1.0 && d < R - 5.0)) {
    fragColor = vec4(0.0);
    return;
  }
  float magic = clamp(uStyle, 0.0, 1.0);
  float wave = uPulse > 0.0 ? pow(1.0 - uPulse, 1.6) : 0.0;

  // ── Around her ──
  // Drawn apart from her face and under it.
  if (uPart == 1.0) {
  float beyond = max(d - R, 0.0);
  float aura = exp(-beyond / (R * 0.22)) *
               (0.10 + magic * (0.12 + 0.16 * uFlow) + 0.35 * wave);
  float haze = exp(-beyond / (R * 0.9)) * (0.025 + 0.045 * magic);
  // A touch's rings: a wavering front of Seron, a thin echo behind it and
  // a soft shock ahead.
  float ring = 0.0, echo = 0.0, shock = 0.0;
  if (uPulse > 0.0) {
    float ang = atan(p.y, p.x);
    float waver = 0.5 + 0.5 * sin(ang * 5.0 + uTime * 1.3) * sin(ang * 3.0 - uTime);
    float k = (d - R * (1.0 + uPulse * 1.15 * (0.9 + 0.2 * waver))) / (R * 0.055);
    ring = exp(-k * k) * wave * 0.8;
    float e = (d - R * (1.0 + uPulse * 0.7)) / (R * 0.03);
    echo = exp(-e * e) * wave * 0.4;
    float s = (d - R * (1.0 + uPulse * 1.5)) / (R * 0.22);
    shock = exp(-s * s) * wave * 0.2;
  }
  float fade = 1.0 - smoothstep(edge * 0.72, edge, d);
  vec3 auraColor = mix(vec3(0.75, 0.82, 1.0), SERON, magic);
  vec3 glowRgb = (auraColor * aura + ASTRAL * haze + SERON * ring +
                  LUNA_LIGHT * echo + ASTRAL * shock) * fade;
  float glowA = clamp((aura + haze + ring + echo + shock) * fade, 0.0, 1.0);
  // The hour's tone may push a color past what it covers, and where that's
  // drawn over white it overflows: it covers as much as it shines.
  vec3 lit = toned(glowRgb);
  glowA = clamp(max(glowA, max(lit.r, max(lit.g, lit.b))), 0.0, 1.0);
  fragColor = vec4(min(lit, vec3(glowA)), glowA);
  return;
  }

  vec3 lightView = normalize(uSun);

  // ── The rocks ──
  // Each into a picture of its own, laid over her or, behind her, under her
  // face.
  if (uPart == 2.0) {
  vec4 r = rock(uRock, p, lightView, magic, wave, edge);
  r.rgb = min(toned(r.rgb), vec3(r.a));
  fragColor = r;
  return;
  }

  // ── Her face ──
  vec2 q = p / R;
  float mu = sqrt(max(0.0, 1.0 - dot(q, q))); // toward the viewer
  vec3 nv = vec3(q, mu);
  vec3 n = turn(tilt(nv)); // moon space

  vec2 uv = vec2(0.5 + atan(n.x, n.z) / (2.0 * PI),
                 0.5 - asin(clamp(-n.y, -1.0, 1.0)) / PI);

  // Relief: the slope of her ground tilts the normal. As on the real Moon
  // it shows with the light from the side (her quarters) and flattens out
  // as it comes from behind us: a full Moon has almost no shadows.
  vec3 ground = texture(uGround, uv).rgb;
  float sideways = clamp((1.0 - lightView.z) / 0.6, 0.0, 1.0);
  vec2 slope = slopeOf(ground.rg) * sideways;
  float round = max(sqrt(max(0.0, 1.0 - n.y * n.y)), 1e-4);
  vec3 east = vec3(n.z, 0.0, -n.x) / round;
  vec3 north = vec3(n.y * n.x / round, -round, n.y * n.z / round);
  vec3 nr = normalize(n - slope.x * east - slope.y * north);

  vec3 L = turn(tilt(lightView));
  vec3 V = turn(tilt(vec3(0.0, 0.0, 1.0)));

  // Where the smooth sphere is lit, a slope never turns a pixel black on
  // its own: no dark grains along her limb.
  float mu0 = max(dot(nr, L), 0.3 * max(dot(n, L), 0.0));
  float muV = max(dot(n, V), 0.02);
  float lommel = mu0 / (mu0 + muV);
  float lambert = mu0;
  float light = 1.45 * lommel + 0.35 * lambert;

  vec3 albedo = texture(uColor, uv).rgb;
  albedo *= 1.0 + 0.22 * (ground.b * 2.0 - 1.0);
  // The map is washed out; the real seas are about half as bright as the
  // highlands, so give them their depth back.
  albedo = pow(albedo, vec3(2.1)) * 1.8 *
           mix(vec3(1.0), vec3(0.93, 0.96, 1.05), magic);
  vec3 col = albedo * light * 1.25;

  // Earthshine: the night side, faint and blue. Strongest by a thin
  // crescent, as in the real sky: the Earth she sees is then nearly full.
  float night = 1.0 - smoothstep(-0.05, 0.25, dot(n, L));
  float earthFull = 1.0 - (1.0 + lightView.z) * 0.5;
  col += albedo * vec3(0.10, 0.15, 0.28) * mix(0.4, 1.25, earthFull) * night;

  // Tsuki's glints: tiny lights that come and go on her night side.
  if (magic > 0.0) {
    vec2 cell = floor(uv * vec2(260.0, 130.0));
    float h = hash12(cell);
    float tw = sin(uTime * (0.6 + h * 1.6) + h * 40.0);
    vec2 f = fract(uv * vec2(260.0, 130.0)) - 0.5;
    float dotShape = smoothstep(0.32, 0.0, length(f));
    float glint = step(0.985, h) * max(tw, 0.0) * dotShape * night;
    col += SERON * glint * (0.9 + 0.6 * uFlow) * magic;
    // The Seron she keeps, seen at her rim.
    col += SERON * pow(1.0 - mu, 3.0) * (0.45 + 0.2 * sin(uTime * 1.2)) * magic;
  }
  if (uPulse > 0.0) {
    // A ripple of Seron runs across her from where she was touched, and the
    // spot itself glows.
    float s = length(q - uTouch);
    float front = s - uPulse * 2.4;
    float ripple = exp(-front * front / 0.02) * (0.6 + 0.4 * sin(front * 40.0));
    float flash = exp(-s * s / (0.02 + 0.15 * uPulse));
    col += (SERON * ripple * 0.45 + LUNA_LIGHT * flash * 0.6) * wave;
    col += SERON * wave * 0.1;
  }

  col = toned(col);

  // Soft shoulder, so the bright limb never clips flat.
  col = vec3(1.0) - exp(-col * 1.35);

  float a = 1.0 - smoothstep(R - 1.0, R + 1.0, d);
  fragColor = vec4(col * a, a);
}
