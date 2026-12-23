// A sheet of painted glass (GlassCard) in one pass: what the canvas drew in
// four (its glow under it, the fill, the glint in the corner, the rim) now
// costs each pixel one draw. Phones draw Inicio's cards on every frame the
// screen shows, and four layers of them over halfSize the screen cost more than
// the sky. Same gradients, same colors, same order: it looks as it did.
#version 460 core
precision highp float;

#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;        // the card, in logical pixels
uniform float uRadius;     // its corners
uniform float uPixel;      // a screen pixel, in logical pixels
uniform vec4 uFillTop;     // the fill, from top left...
uniform vec4 uFillBottom;  // ...to bottom right (straight alpha)
uniform vec4 uGlint;       // the glint's color at its middle
uniform vec2 uGlintCenter; // where it shines from
uniform float uGlintRadius;
uniform vec4 uRimTop;      // the rim: bright at the top left,
uniform vec4 uRimFaint;    // faint along the sides,
uniform vec4 uRimEnd;      // a little back at the bottom right
uniform vec4 uShadow;      // the glow under it (alpha 0: none)
uniform float uSigma;      // how soft that glow is
uniform float uSpread;     // how far past the card (negative: inside)
uniform vec2 uOrigin;      // the card's top left in what's drawn

out vec4 fragColor;

vec4 premul(vec4 c) { return vec4(c.rgb * c.a, c.a); }

// How far [p] is from the edge of a rounded box of [halfSize] around the
// middle: negative inside.
float box(vec2 p, vec2 halfSize, float r) {
  vec2 q = abs(p) - halfSize + r;
  return min(max(q.x, q.y), 0.0) + length(max(q, 0.0)) - r;
}

// A rounded box blurred as a Gaussian of [sigma] (Evan Wallace's closed
// form): exact across, four samples down.
vec2 erf2(vec2 x) {
  vec2 s = sign(x), a = abs(x);
  x = 1.0 + (0.278393 + (0.230389 + 0.078108 * (a * a)) * a) * a;
  x *= x;
  return s - s / (x * x);
}

float gaussian(float x, float sigma) {
  return exp(-(x * x) / (2.0 * sigma * sigma)) / (2.50662827 * sigma);
}

float shadowX(float x, float y, float sigma, float corner, vec2 halfSize) {
  float delta = min(halfSize.y - corner - abs(y), 0.0);
  float curved = halfSize.x - corner + sqrt(max(0.0, corner * corner - delta * delta));
  vec2 integral = 0.5 + 0.5 * erf2((x + vec2(-curved, curved)) * (0.70710678 / sigma));
  return integral.y - integral.x;
}

float shadow(vec2 p, vec2 halfSize, float sigma, float corner) {
  float low = p.y - halfSize.y, high = p.y + halfSize.y;
  float start = clamp(-3.0 * sigma, low, high);
  float end = clamp(3.0 * sigma, low, high);
  float step = (end - start) / 4.0;
  float y = start + step * 0.5;
  float value = 0.0;
  for (int i = 0; i < 4; i++) {
    value += shadowX(p.x, p.y - y, sigma, corner, halfSize) * gaussian(y, sigma) * step;
    y += step;
  }
  return value;
}

void main() {
  vec2 local = FlutterFragCoord().xy - uOrigin;
  vec2 halfSize = uSize * 0.5;
  vec2 p = local - halfSize;
  float d = box(p, halfSize, uRadius);

  vec4 col = vec4(0.0);
  if (d < 1.0) {
    // Linear across the card, top left to bottom right.
    float t = clamp(dot(local, uSize) / dot(uSize, uSize), 0.0, 1.0);
    float cover = clamp(0.5 - d / uPixel, 0.0, 1.0);
    vec4 fill = premul(mix(uFillTop, uFillBottom, t)) * cover;
    float g = clamp(length(local - uGlintCenter) / uGlintRadius, 0.0, 1.0);
    vec4 glint = premul(mix(uGlint, vec4(0.0), g)) * cover;
    // The rim: a line a logical pixel wide just inside the edge.
    vec4 rimColor = t < 0.45 ? mix(uRimTop, uRimFaint, t / 0.45)
                  : t < 0.8 ? uRimFaint
                  : mix(uRimFaint, uRimEnd, (t - 0.8) / 0.2);
    float line = clamp((0.5 - abs(d + 0.5)) / uPixel + 0.5, 0.0, 1.0);
    vec4 rim = premul(rimColor) * line;
    col = glint + fill * (1.0 - glint.a);
    col = rim + col * (1.0 - rim.a);
  }
  if (uShadow.a > 0.0) {
    vec2 sh = halfSize + uSpread;
    float v = shadow(p, max(sh, vec2(0.0)), uSigma, max(uRadius + uSpread, 0.0));
    col += premul(vec4(uShadow.rgb, uShadow.a * v)) * (1.0 - col.a);
  }
  // As the canvas's gradients do: a whisper of noise so they never band.
  vec2 px = floor(FlutterFragCoord().xy / uPixel);
  float n = fract(sin(dot(px, vec2(12.9898, 78.233))) * 43758.5453) - 0.5;
  col.rgb += n / 255.0 * col.a;
  fragColor = col;
}
