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
uniform sampler2D uColor;  // equirectangular albedo
uniform sampler2D uRelief; // equirectangular elevation

out vec4 fragColor;

const float PI = 3.14159265;
const vec3 SERON = vec3(0.357, 0.761, 1.0);
const vec3 ASTRAL = vec3(0.549, 0.486, 1.0);

float hash12(vec2 p) {
  vec3 p3 = fract(vec3(p.xyx) * 0.1031);
  p3 += dot(p3, p3.yzx + 33.33);
  return fract((p3.x + p3.y) * p3.z);
}

vec3 tilt(vec3 v) {
  const float ct = 0.966, st = 0.259; // 15 degrees: the poles lean in
  return vec3(v.x, ct * v.y - st * v.z, st * v.y + ct * v.z);
}

vec3 turn(vec3 v) {
  return vec3(uRot.x * v.x + uRot.y * v.z, v.y, -uRot.y * v.x + uRot.x * v.z);
}

void main() {
  vec2 p = FlutterFragCoord().xy - uSize * 0.5;
  float d = length(p);
  float R = uRadius;
  float edge = uSize.x * 0.5;
  float magic = clamp(uStyle, 0.0, 1.0);
  float wave = uPulse > 0.0 ? pow(1.0 - uPulse, 1.6) : 0.0;

  // ── Around her ──
  float beyond = max(d - R, 0.0);
  float aura = exp(-beyond / (R * 0.22)) *
               (0.10 + magic * (0.12 + 0.16 * uFlow) + 0.35 * wave);
  float haze = exp(-beyond / (R * 0.9)) * (0.025 + 0.045 * magic);
  float ring = 0.0;
  if (uPulse > 0.0) {
    float k = (d - R * (1.0 + uPulse * 1.15)) / (R * 0.06);
    ring = exp(-k * k) * wave * 0.8;
  }
  float fade = 1.0 - smoothstep(edge * 0.72, edge, d);
  vec3 auraColor = mix(vec3(0.75, 0.82, 1.0), SERON, magic);
  vec3 glowRgb = (auraColor * aura + ASTRAL * haze + SERON * ring) * fade;
  float glowA = clamp((aura + haze + ring) * fade, 0.0, 1.0);
  if (d > R + 1.5) {
    fragColor = vec4(glowRgb, glowA);
    return;
  }

  // ── Her face ──
  vec2 q = p / R;
  float mu = sqrt(max(0.0, 1.0 - dot(q, q))); // toward the viewer
  vec3 nv = vec3(q, mu);
  vec3 n = turn(tilt(nv)); // moon space

  float lon = atan(n.x, n.z);
  float lat = asin(clamp(-n.y, -1.0, 1.0));
  vec2 uv = vec2(0.5 + lon / (2.0 * PI), 0.5 - lat / PI);

  // Relief: the slope of the elevation map tilts the normal.
  const vec2 texel = vec2(1.0 / 1024.0, 1.0 / 512.0);
  float hE = texture(uRelief, uv + vec2(texel.x, 0.0)).r;
  float hW = texture(uRelief, uv - vec2(texel.x, 0.0)).r;
  float hN = texture(uRelief, uv - vec2(0.0, texel.y)).r;
  float hS = texture(uRelief, uv + vec2(0.0, texel.y)).r;
  vec3 east = vec3(cos(lon), 0.0, -sin(lon));
  vec3 north = vec3(-sin(lat) * sin(lon), -cos(lat), -sin(lat) * cos(lon));
  vec3 nr = normalize(n - 5.5 * ((hE - hW) * east + (hN - hS) * north));

  // The sun drifts a little around her: the terminator breathes.
  float drift = 0.07 * sin(uTime * 0.05);
  vec3 lightView = normalize(vec3(-0.86 + drift, -0.28, 0.43));
  vec3 L = turn(tilt(lightView));
  vec3 V = turn(tilt(vec3(0.0, 0.0, 1.0)));

  float mu0 = max(dot(nr, L), 0.0);
  float muV = max(dot(n, V), 0.02);
  float lommel = mu0 / (mu0 + muV);
  float lambert = mu0;
  float light = 1.45 * lommel + 0.35 * lambert;

  vec3 albedo = texture(uColor, uv).rgb;
  // The map is washed out; the real seas are about half as bright as the
  // highlands, so give them their depth back.
  albedo = pow(albedo, vec3(2.1)) * 1.8 *
           mix(vec3(1.0), vec3(0.93, 0.96, 1.05), magic);
  vec3 col = albedo * light * 1.25;

  // Earthshine: the night side, faint and blue.
  float night = 1.0 - smoothstep(-0.05, 0.25, dot(n, L));
  col += albedo * vec3(0.10, 0.15, 0.28) * 0.55 * night;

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
  col += SERON * wave * 0.18;

  // Soft shoulder, so the bright limb never clips flat.
  col = vec3(1.0) - exp(-col * 1.35);

  float a = 1.0 - smoothstep(R - 1.0, R + 1.0, d);
  fragColor = vec4(col * a + glowRgb * (1.0 - a), a + glowA * (1.0 - a));
}
