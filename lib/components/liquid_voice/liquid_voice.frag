// Adapted from Pin-UI LiquidVoice. Coordinates are logical pixels.
#include <flutter/runtime_effect.glsl>
precision highp float;
uniform vec2 uRes;
uniform vec4 uRect;
uniform float uTime;
uniform float uFrom;
uniform float uTo;
uniform float uReveal;
uniform float uDark;
uniform float uDpr;
out vec4 o;

float inverseSmoothstep(float lo, float hi, float v) { return 1. - smoothstep(lo, hi, v); }
vec3 day(vec2 uv, float t){
  vec3 c = mix(vec3(0.080, 0.430, 0.800), vec3(0.020, 0.290, 0.690), inverseSmoothstep(0.05, 0.85, uv.y + 0.18 * sin(uv.x * 2.4 + t) - 0.1 * uv.x));
  c = mix(c, vec3(0.250, 0.700, 0.900), smoothstep(0.38, 1.05, uv.x + 0.22 * uv.y + 0.04 * sin(t * 1.7 + uv.y * 3.0)));
  c = mix(c, vec3(0.800, 0.890, 0.950), 0.95 * inverseSmoothstep(0.0, 0.62, length((uv - vec2(-0.06, 1.08)) * vec2(1.0, 1.25))));
  c = mix(c, vec3(0.62, 0.88, 0.98), 0.55 * inverseSmoothstep(0.0, 0.55, length(uv - vec2(1.06, -0.02))));
  c = mix(c, vec3(0.55, 0.85, 0.96), 0.35 * inverseSmoothstep(0.0, 0.5, length(uv - vec2(1.0, 1.05))));
  return c;
}
vec3 night(vec2 uv, float t){
  vec3 c = mix(vec3(0.035, 0.075, 0.190), vec3(0.012, 0.030, 0.095), inverseSmoothstep(0.05, 0.85, uv.y + 0.18 * sin(uv.x * 2.4 + t) - 0.1 * uv.x));
  c = mix(c, vec3(0.030, 0.230, 0.380), smoothstep(0.42, 1.08, uv.x + 0.22 * uv.y + 0.04 * sin(t * 1.7 + uv.y * 3.0)));
  c = mix(c, vec3(0.140, 0.230, 0.420), 0.80 * inverseSmoothstep(0.0, 0.60, length((uv - vec2(-0.06, 1.08)) * vec2(1.0, 1.25))));
  c = mix(c, vec3(0.100, 0.420, 0.620), 0.45 * inverseSmoothstep(0.0, 0.55, length(uv - vec2(1.06, -0.02))));
  c = mix(c, vec3(0.360, 0.220, 0.620), 0.18 * inverseSmoothstep(0.0, 0.5, length(uv - vec2(0.5, -0.1))));
  return c;
}

vec3 sky(vec2 p) {
  vec2 uv = clamp(p / uRes, 0., 1.);
  float t = uTime * 0.06;
  float m = 1. - smoothstep(uReveal - 90., uReveal, distance(p, uRect.xy));
  return mix(day(uv,t), night(uv,t), mix(uFrom,uTo,m));
}
float hash(vec2 p){ return fract(sin(dot(p,vec2(12.9898,78.233))) * 43758.5453); }
vec3 blurred(vec2 p, float r){
  vec3 s = sky(p) * 4.0;
  s += (sky(p + vec2(r, 0.0)) + sky(p - vec2(r, 0.0)) + sky(p + vec2(0.0, r)) + sky(p - vec2(0.0, r))) * 2.0;
  s += sky(p + vec2(r, r)) + sky(p + vec2(-r, r)) + sky(p + vec2(r, -r)) + sky(p - vec2(r, r));
  return s * 0.0625;
}
float sdBox(vec2 p, vec2 b, float r){
  vec2 q = abs(p) - b + r;
  return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}
float shape(vec2 lp){ return sdBox(lp, uRect.zw, min(uRect.z, uRect.w)); }

void main(){
  vec2 p  = FlutterFragCoord().xy;
  vec2 lp = p - uRect.xy;
  float d = shape(lp);
  vec3 col = sky(p);

  // a soft drop shadow (the preset's y is "up", so flip it), deeper at night
  float ds = shape(lp - vec2(0., 8.076923));
  float sh = 1.0 - smoothstep(-20.1923 * 0.35, 20.1923, ds);
  col *= 1.0 - sh * 15.0 * 0.01 * mix(1.0, 2.2, uDark) * step(0.0, d);

  if (d < 1.0) {
    vec2 e = vec2(0.75, 0.0);
    vec2 n = normalize(vec2(shape(lp + e.xy) - shape(lp - e.xy), shape(lp + e.yx) - shape(lp - e.yx)) + 1e-5);

    float x    = clamp(-d / 16.153846, 0.0, 1.0);
    float rim  = 1.0 - sqrt(1.0 - (1.0 - x) * (1.0 - x));        // a circular bevel
    vec2 base  = uRect.xy + lp * (1.0 - 0.05);                // gentle magnification
    vec2 off   = -n * rim * 16.153846 * (1.4 - 1.0) * 2.2;     // the rim pulls the scene inward
    float disp = 7.0 * 0.02;
    float rad  = 1.0 * (1.0 + 1.0 * rim * 3.0) * 1.5;

    vec3 g = vec3(blurred(base + off * (1.0 - disp), rad).r,
                  blurred(base + off,                rad).g,
                  blurred(base + off * (1.0 + disp), rad).b);

    g = mix(g, mix(vec3(0.70, 0.88, 1.0), vec3(0.42, 0.58, 0.85), uDark), mix(0.30, 0.16, uDark)) * 1.02;   // frosted body

    float fe = pow(clamp(1.0 + d / 24.23077, 0.0, 1.0), 1.0 + 20.0 * 0.12);
    g += fe * 20.0 * 0.01 * mix(0.85, 0.6, uDark);

    float a  = radians((-45.0));
    vec2  L  = vec2(cos(a), sin(a));
    float ge = pow(clamp(1.0 + d / 24.23077, 0.0, 1.0), 1.0 + 20.0 * 0.12);
    float cv = mix(1.0, 9.0, 50.0 * 0.01);
    float glare = pow(max(dot(n, L), 0.0), cv) + pow(max(dot(n, -L), 0.0), cv) * 80.0 * 0.01;
    g += glare * ge * 90.0 * 0.01 * mix(0.55, 0.45, uDark);

    g = mix(g, vec3(1.0), inverseSmoothstep(0.0, 1.6, abs(d + 0.6)) * mix(0.22, 0.16, uDark));   // hairline
    col = mix(col, g, clamp(0.5 - d, 0.0, 1.0));
  }

  col += (hash(floor(p * uDpr) + fract(uTime) * 17.0) - 0.5) * mix(0.035, 0.025, uDark);   // grain
  o = vec4(col, 1.0);
}