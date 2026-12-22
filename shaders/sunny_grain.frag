// What Sunny's visible look (sunny.frag, uStyle 0) is made of, worked out
// once into two pictures instead of on every pixel of every frame:
//
// uWhat 0: a lattice of noise, 257 x 257 (256 that repeat, and the first
// again at the end, so a read between two never meets a seam). In red the
// value at (x, y); in green the one 37, 17 further on, which is where the
// next layer up lies: one read then gives both layers of a point in space.
//
// uWhat 1: a block of granules, 12 cells to a side at 5 points a cell, cut
// in 60 slices laid 8 to a row, each in a frame of one repeated point. In
// red how far a point is from the dark lane between two cells; in green a
// number of the cell it's in.
#version 460 core
precision highp float;

#include <flutter/runtime_effect.glsl>

uniform float uWhat;

out vec4 fragColor;

float hash12(vec2 p) {
  vec3 p3 = fract(p.xyx * 0.1031);
  p3 += dot(p3, p3.yzx + 33.33);
  return fract((p3.x + p3.y) * p3.z);
}

vec3 hash33(vec3 p3) {
  p3 = fract(p3 * vec3(0.1031, 0.1030, 0.0973));
  p3 += dot(p3, p3.yxz + 33.33);
  return fract((p3.xxy + p3.yxx) * p3.zyx);
}

const float CELLS = 12.0, FINE = 5.0, SIDE = 60.0, FRAMED = 62.0;

// The lane's width at [p] (0 on a lane, growing toward a cell's heart): how
// much nearer its own heart is than the next one. And its cell's number.
vec2 granule(vec3 p) {
  vec3 base = floor(p - 0.5);
  float d1 = 9.0, d2 = 9.0, own = 0.0;
  for (float z = 0.0; z < 2.0; z += 1.0) {
    for (float y = 0.0; y < 2.0; y += 1.0) {
      for (float x = 0.0; x < 2.0; x += 1.0) {
        vec3 c = base + vec3(x, y, z);
        vec3 h = hash33(mod(c, CELLS) + 1.0);
        // Its two shifts, each from a number of its own: from the same one
        // they'd partly undo each other, and the cells line up in a grid.
        vec3 heart = c + 0.5 + 0.28 * (h - 0.5) + 0.16 * sin(h.yzx * 6.2832);
        vec3 v = heart - p;
        float d = dot(v, v);
        if (d < d1) {
          d2 = d1;
          d1 = d;
          own = h.x;
        } else if (d < d2) {
          d2 = d;
        }
      }
    }
  }
  return vec2(sqrt(d2) - sqrt(d1), own);
}

void main() {
  vec2 at = floor(FlutterFragCoord().xy);
  if (uWhat < 0.5) {
    fragColor = vec4(hash12(mod(at, 256.0) + 1.0),
                     hash12(mod(at + vec2(37.0, 17.0), 256.0) + 1.0), 0.0, 1.0);
    return;
  }
  vec2 tile = floor(at / FRAMED);
  vec2 in2 = at - tile * FRAMED - 1.0;
  float slice = tile.x + 8.0 * tile.y;
  vec2 g = granule(vec3(in2 + 0.5, slice + 0.5) / FINE);
  fragColor = vec4(min(g.x, 1.0), g.y, 0.0, 1.0);
}
