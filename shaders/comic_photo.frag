#version 460 core
// Makes a photo look drawn: flat colors, dots in the shadows and ink lines.
#include <flutter/runtime_effect.glsl>

precision highp float;

uniform vec2 uSize;
// The part of the photo to show: left, top, width and height, from 0 to 1.
uniform vec4 uPart;
uniform sampler2D uPhoto;

out vec4 fragColor;

const vec3 kInk = vec3(0.102, 0.078, 0.149);

vec3 photoAt(vec2 position) {
  return texture(uPhoto, uPart.xy + clamp(position / uSize, 0.0, 1.0) * uPart.zw).rgb;
}

float brightness(vec3 color) {
  return dot(color, vec3(0.299, 0.587, 0.114));
}

void main() {
  vec2 position = FlutterFragCoord().xy;

  // The points around this one, for a smooth color and for finding edges.
  float d = 1.3;
  vec3 a = photoAt(position + vec2(-d, -d));
  vec3 b = photoAt(position + vec2(0.0, -d));
  vec3 c = photoAt(position + vec2(d, -d));
  vec3 e = photoAt(position + vec2(-d, 0.0));
  vec3 f = photoAt(position);
  vec3 g = photoAt(position + vec2(d, 0.0));
  vec3 h = photoAt(position + vec2(-d, d));
  vec3 i = photoAt(position + vec2(0.0, d));
  vec3 j = photoAt(position + vec2(d, d));
  vec3 color = (a + b + c + e + f * 2.0 + g + h + i + j) / 10.0;

  // Dark photos get lighter, so the dots and lines can be seen.
  float light = pow(clamp(brightness(color) * 1.08, 0.0, 1.0), 0.62);
  float steps = floor(light * 5.0 + 0.5) / 5.0;
  vec3 hue = color / max(brightness(color), 0.04);
  vec3 flatColor = clamp(mix(vec3(1.0), hue, 1.45) * mix(0.16, 1.02, steps), 0.0, 1.0);

  // Bigger dots where it's darker.
  vec2 turned = mat2(0.7071, -0.7071, 0.7071, 0.7071) * position / 4.2;
  float dot = length(fract(turned) - 0.5);
  float radius = 0.62 * sqrt(clamp(0.92 - light, 0.0, 1.0));
  float isDot = 1.0 - smoothstep(radius - 0.09, radius + 0.09, dot);
  flatColor = mix(flatColor, flatColor * 0.55 + kInk * 0.12, isDot * 0.75);

  float x = brightness(c + 2.0 * g + j - a - 2.0 * e - h);
  float y = brightness(h + 2.0 * i + j - a - 2.0 * b - c);
  float edge = length(vec2(x, y)) / (0.35 + light);
  fragColor = vec4(mix(flatColor, kInk, smoothstep(0.32, 0.75, edge)), 1.0);
}
