// A sheet of painted glass, whole: its fill, the glint in its corner, its rim
// of light and, for glass that stands over moving content, the veil under
// them. One pass over the card where a gradient for each would be three or
// four, each with a table of 256 colors sent to the GPU again on every frame.
//
// The numbers are GlassPainter's own (glass.dart), which draws the same with
// plain gradients where this can't run.
#version 460 core
precision highp float;

#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;     // the card, in logical pixels
uniform float uRadius;  // its corners
uniform float uPixel;   // a pixel of the screen, in logical ones
uniform vec4 uVeilTop;  // under it all; alpha 0 where there's none
uniform vec4 uVeilBottom;
uniform vec4 uFillTop;  // from the top left corner to the bottom right one
uniform vec4 uFillBottom;
uniform vec4 uGlint;    // the light in its top left corner
uniform vec4 uRimTop;   // the rim, along the same way as the fill
uniform vec4 uRimFaint;
uniform vec4 uRimEnd;

out vec4 fragColor;

vec4 lit(vec4 c) { return vec4(c.rgb * c.a, c.a); }

vec4 over(vec4 top, vec4 under) { return top + under * (1.0 - top.a); }

void main() {
  vec2 p = FlutterFragCoord().xy;
  float r = min(uRadius, 0.5 * min(uSize.x, uSize.y));
  vec2 q = abs(p - 0.5 * uSize) - (0.5 * uSize - r);
  float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
  float cover = clamp(0.5 - d / uPixel, 0.0, 1.0);
  if (cover <= 0.0) {
    fragColor = vec4(0.0);
    return;
  }
  float along = clamp(dot(p, uSize) / dot(uSize, uSize), 0.0, 1.0);
  vec4 c = lit(mix(uVeilTop, uVeilBottom, clamp(p.y / uSize.y, 0.0, 1.0)));
  c = over(lit(mix(uFillTop, uFillBottom, along)), c);
  float reach = min(uSize.x, uSize.y) * 0.9 + 40.0;
  float far = min(length(p - vec2(uSize.x * 0.12, 0.0)) / reach, 1.0);
  c = over(lit(mix(uGlint, vec4(0.0), far)), c);
  // The rim: one logical pixel, just inside the edge.
  float rim = clamp(0.5 + (d + 1.0) / uPixel, 0.0, 1.0);
  if (rim > 0.0) {
    vec4 line = mix(uRimTop, uRimFaint, min(along / 0.45, 1.0));
    line = mix(line, uRimEnd, max(along - 0.8, 0.0) / 0.2);
    c = over(lit(line) * rim, c);
  }
  fragColor = c * cover;
}
