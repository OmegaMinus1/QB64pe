// The ground of terrain.bm: a grid of heights with water, paint, snow, wetness and leaves on it.
//
// The ground's colours, the snow on it, the puddles and the ice on the water follow the BASV World Builder's
// WORLDSCENE.BI, SEASON.BI and WET.BI (Copyright (c) 2026 Omega / Matthew Adam Motsinger) and TorquePhoton's
// weatherMaterial.hlsl (Copyright (c) 2026 Matthew A Motsinger). Finding where a ray meets the grid, the water's look
// and the noise are written for this library.
//
// There are two grids around 0, 0: a near one with 1024 points a side, and a far one with 256 to the horizon.
uniform samplerBuffer landTex;
uniform vec2 passSize;
uniform vec4 season;           // see weatherMaterial.glsl
uniform vec4 landShape;        // metres between the points of the near and of the far grid, how deep the deepest snow is, 1 if there is ground
uniform vec4 landLook;         // the noise's seed, the hills' height, the sea's level (-1000: none), how high the ripples are
uniform vec4 landIce;          // x how much of the water has frozen, y the snow on it, z the rain, w leaves on the ground at all

vec3 toLinear(vec3 c) { return pow(max(c, 0.0), vec3(2.2)); }
vec3 toScreen(vec3 c) { return pow(max(c, 0.0), vec3(1.0 / 2.2)); }

// where each part starts in landTex
const int LAND_FAR = 1048576;       // near points come first: height with snow, water's level, paint's colour, paint
const int LAND_TOPS = 1114112;      // the highest place in squares of 2, 4, 8 ... cells, four squares together
const int LAND_FARTOPS = 1201493;
const int LAND_COVER = 1206954;     // 512 a side, on every second near point: snow, snow in the open, wetness, leaves
const int LAND_FARCOVER = 1469098;  // on every far point
const int LAND_RINGS = 1534634;     // 8 rings on the water: x, y, when it began, how strong
const int LAND_MARKS = 1534642;     // 64 x 64 squares of a metre: where the marks begin which reach into it, and how many
const int LAND_MARK = 1538738;      // 2 each: middle, way; half as wide, half as long, how much is left, shape + 4 kind + pattern

struct LandHit { int what; float s; };       // 0 nothing, 1 ground, 2 water; how far

int landSide(bool far) { return far ? 256 : 1024; }
float landStep(bool far) { return far ? landShape.y : landShape.x; }

vec4 landPoint(bool far, ivec2 c)
{
   int n = landSide(far);
   c = clamp(c, ivec2(0), ivec2(n - 1));
   return texelFetch(landTex, (far ? LAND_FAR : 0) + c.y * n + c.x);
}

float landTop(bool far, int level, ivec2 q)
{
   int whole = landSide(far) >> 2, g = landSide(far) >> (level + 1);
   int start = (whole * whole - g * g) / 3 * 4;
   vec4 four = texelFetch(landTex, (far ? LAND_FARTOPS : LAND_TOPS) + start + (q.y >> 1) * g + (q.x >> 1));
   return (q.y & 1) == 0 ? ((q.x & 1) == 0 ? four.x : four.y) : ((q.x & 1) == 0 ? four.z : four.w);
}

// The sea goes on beyond both grids
bool landSea(vec3 o, vec3 d, inout float t)
{
   if (landLook.z <= -900.0 || d.z >= 0.0 || o.z <= landLook.z)
      return false;
   float sea = (landLook.z - o.z) / d.z;
   vec2 p = abs(o.xy + d.xy * sea);
   if (sea >= t || max(p.x, p.y) <= landShape.y * 127.0)
      return false;
   t = sea;
   return true;
}

float landMix(vec4 four, vec2 f) { return mix(mix(four.x, four.y, f.x), mix(four.z, four.w, f.x), f.y); }

#ifndef HARDWARE               // metaltrace.h makes triangles of the grids, which the hardware finds together with the things
// Where a curve through a, m and b (at 0, 0.5 and 1) first goes below 0; 2 if it doesn't
float landCross(float a, float m, float b)
{
   float c2 = 2.0 * (a + b) - 4.0 * m, c1 = b - a - c2;
   if (abs(c2) < 1e-6)
      return b < 0.0 ? a / (a - b) : 2.0;
   float disc = c1 * c1 - 4.0 * c2 * a;
   if (disc < 0.0)
      return 2.0;
   float q = -0.5 * (c1 + (c1 < 0.0 ? -sqrt(disc) : sqrt(disc)));
   float r1 = q / c2, r2 = abs(q) > 1e-12 ? a / q : 2.0;
   float lo = min(r1, r2), hi = max(r1, r2);
   return lo >= 0.0 && lo <= 1.0 ? lo : (hi >= 0.0 && hi <= 1.0 ? hi : 2.0);
}

// Follows a ray over one grid from s0 to s1. Big squares it passes above are left out at once, so it only looks at
// single cells where it comes near the ground. begins: the ray starts here, and may start under the ground.
LandHit landGrid(bool far, vec3 o, vec3 d, float s0, float s1, bool begins)
{
   LandHit hit;
   hit.what = 0;
   hit.s = s1;
   int n = landSide(far), most = far ? 7 : 9;
   float cell = landStep(far);
   vec2 p0 = o.xy / cell + float(n / 2), dp = d.xy / cell;
   vec2 dir = mix(vec2(-1.0), vec2(1.0), greaterThanEqual(dp, vec2(0.0)));
   vec2 inv = 1.0 / mix(dp, dir * 1e-7, lessThan(abs(dp), vec2(1e-7)));
   int level = begins ? 3 : most;
   float s = s0, tiny = 1e-3 / max(length(dp), 1e-3);
   bool underGround = begins, underWater = begins;
   for (int guard = 0; guard < 700; guard++)
   {
      if (s >= s1)
         break;
      ivec2 c = ivec2(floor(p0 + dp * s + dir * 5e-4));
      if (min(c.x, c.y) < 0 || max(c.x, c.y) >= n)
         break;
      ivec2 q = ivec2(c.x >> level, c.y >> level);
      vec2 edge = (vec2(q + ivec2(greaterThanEqual(dp, vec2(0.0)))) * float(1 << level) - p0) * inv;
      float e = min(max(min(edge.x, edge.y), s + tiny), s1);
      if (level > 0)
      {
         if (o.z + d.z * (d.z < 0.0 ? e : s) > landTop(far, level, q) + landShape.z)
         {
            s = e;
            level = min(level + 1, most);
            underGround = underWater = false;
         }
         else
            level--;
         continue;
      }
      vec4 a = landPoint(far, c), b = landPoint(far, c + ivec2(1, 0)), g = landPoint(far, c + ivec2(0, 1)), h = landPoint(far, c + ivec2(1, 1));
      vec4 ground = vec4(a.x, b.x, g.x, h.x), water = vec4(a.y, b.y, g.y, h.y);
      float m = 0.5 * (s + e);
      vec2 f0 = clamp(p0 + dp * s - vec2(c), 0.0, 1.0), f1 = clamp(p0 + dp * m - vec2(c), 0.0, 1.0), f2 = clamp(p0 + dp * e - vec2(c), 0.0, 1.0);
      vec3 z = o.z + d.z * vec3(s, m, e);
      float a0 = z.x - landMix(ground, f0), a1 = z.y - landMix(ground, f1), a2 = z.z - landMix(ground, f2);
      float best = 2.0;
      if (a0 >= 0.0)
      {
         underGround = false;
         best = landCross(a0, a1, a2);
      }
      else if (!underGround)
         best = 0.0;
      if (best <= 1.0)
         hit.what = 1;
      if (max(max(water.x, water.y), max(water.z, water.w)) > -900.0)
      {
         a0 = z.x - landMix(water, f0);
         a1 = z.y - landMix(water, f1);
         a2 = z.z - landMix(water, f2);
         float w = 2.0;
         if (a0 >= 0.0)
         {
            underWater = false;
            w = landCross(a0, a1, a2);
         }
         else if (!underWater)
            w = 0.0;
         if (w <= 1.0 && w < best)
         {
            hit.what = 2;
            best = w;
         }
      }
      else
         underWater = false;
      if (hit.what != 0)
      {
         hit.s = s + best * (e - s);
         return hit;
      }
      s = e;
      level = 1;
   }
   hit.what = 0;
   return hit;
}

// The ground or water a ray meets before t: 0 nothing, 1 near ground, 2 near water, 3 far ground, 4 far water, 5 the sea
// beyond both
int landWalk(vec3 o, vec3 d, inout float t)
{
   if (landShape.w == 0.0)
      return 0;
   vec2 dir = mix(vec2(-1.0), vec2(1.0), greaterThanEqual(d.xy, vec2(0.0)));
   vec2 inv = 1.0 / mix(d.xy, dir * 1e-9, lessThan(abs(d.xy), vec2(1e-9)));
   float wide = landShape.x * 511.5, wide2 = landShape.y * 127.0;
   vec2 a = (-dir * wide - o.xy) * inv, b = (dir * wide - o.xy) * inv;
   vec2 a2 = (-dir * wide2 - o.xy) * inv, b2 = (dir * wide2 - o.xy) * inv;
   float in1 = max(max(a.x, a.y), 0.0), out1 = min(b.x, b.y), in2 = max(max(a2.x, a2.y), 0.0), out2 = min(min(b2.x, b2.y), t);
   LandHit hit;
   hit.what = 0;
   bool meetsNear = in1 < out1;
   if (in2 < out2)
   {
      if (!meetsNear || in1 > 0.0)
         hit = landGrid(true, o, d, in2, meetsNear ? min(in1, out2) : out2, in2 == 0.0);
      if (hit.what != 0)
      {
         t = hit.s;
         return hit.what + 2;
      }
      if (meetsNear && in1 < out2)
      {
         hit = landGrid(false, o, d, in1, min(out1, out2), in1 == 0.0);
         if (hit.what != 0)
         {
            t = hit.s;
            return hit.what;
         }
         if (out1 < out2)
            hit = landGrid(true, o, d, out1, out2, false);
         if (hit.what != 0)
         {
            t = hit.s;
            return hit.what + 2;
         }
      }
   }
   return landSea(o, d, t) ? 5 : 0;
}
#endif

//--- What it looks like ---------------------------------------------------------
float landNoise(vec2 p)
{
   vec2 g = floor(p), f = p - g;
   ivec2 c = ivec2(g);
   f = f * f * (3.0 - 2.0 * f);
   return mix(mix(phCell(c, 5u), phCell(c + ivec2(1, 0), 5u), f.x), mix(phCell(c + ivec2(0, 1), 5u), phCell(c + ivec2(1, 1), 5u), f.x), f.y) * 2.0 - 1.0;
}
float landFbm(vec2 p) { return 0.62 * landNoise(p) + 0.31 * landNoise(p * 2.0 + 7.3) + 0.15 * landNoise(p * 4.0 + 3.1); }

vec3 landBytes(float w)
{
   uint c = uint(max(w, 0.0));
   return vec3(float(c & 255u), float((c >> 8) & 255u), float((c >> 16) & 255u)) / 255.0;
}

// What lies on the ground: snow, snow in the open, wetness, leaves
vec4 landCover(vec2 p)
{
   bool far = max(abs(p.x), abs(p.y)) > landShape.x * 511.0;
   int n = far ? 256 : 512, at = far ? LAND_FARCOVER : LAND_COVER;
   vec2 q = p / (far ? landShape.y : landShape.x * 2.0) + float(n / 2);
   ivec2 c = ivec2(floor(q));
   vec2 f = q - vec2(c);
   ivec2 c0 = clamp(c, ivec2(0), ivec2(n - 1)), c1 = clamp(c + ivec2(1), ivec2(0), ivec2(n - 1));
   vec4 a = texelFetch(landTex, at + c0.y * n + c0.x), b = texelFetch(landTex, at + c0.y * n + c1.x);
   vec4 g = texelFetch(landTex, at + c1.y * n + c0.x), h = texelFetch(landTex, at + c1.y * n + c1.x);
   return mix(mix(a, b, f.x), mix(g, h, f.x), f.y);
}

// Snow on trees, roofs and rocks: the deeper it lies in the open, the steeper the places it holds on to
float landThingSnow(vec3 P, float up, float snow)
{
   float edge = (sin(P.x * 2.3 + sin(P.y * 1.7) * 1.5) * sin(P.y * 2.1 - P.z * 1.3) + sin(P.x * 7.1 + P.y * 5.3 + P.z * 3.7) * 0.35) * 0.09;
   float need = mix(0.3, 0.0, min(snow, 1.0));
   return smoothstep(0.02, 0.2, snow + edge) * smoothstep(0.42 + need, 0.72 + need, up + edge);
}

// Leaves by season; each tree has a colour of its own in autumn (0 to 1), and some stay green
vec3 landLeaves(vec3 c, vec4 season, float hue)
{
   vec3 now = pow(c, vec3(2.2)), old = vec3(0.36, 0.045, 0.012);                // red, orange, yellow
   old = mix(old, vec3(0.46, 0.13, 0.015), smoothstep(0.35, 0.4, hue));
   old = mix(old, vec3(0.52, 0.3, 0.03), smoothstep(0.65, 0.7, hue));
   old *= 0.35 + 0.65 * now.g / 0.16;
   old = mix(now * vec3(1.6, 0.9, 0.8), old, smoothstep(0.12, 0.17, hue));
   now *= vec3(1.0) + vec3(0.25, 0.15, -0.15) * season.x + vec3(-0.25, -0.45, -0.4) * season.z;
   return toScreen(min(mix(now, old, max(season.y, season.z * 0.7)), 1.0));
}

// The ground's own colour (linear), and how much grass there is
vec3 landColor(vec2 p, float h, float up, bool fine, out float grass)
{
   vec2 q = p / 60.0 + landLook.x * vec2(5.13, -3.71);
   float m = landFbm(q), m2 = 0.0, m3 = 0.0;
   if (fine)
   {
      m2 = landNoise(q * 2.7 + vec2(19.1, 7.3)) * 0.65 + landNoise(q * 5.4 + vec2(1.7, 4.3)) * 0.35;
      m3 = landNoise(q * 5.0 + vec2(-4.7, 12.9)) * 0.6 + landNoise(q * 10.0 + vec2(8.1, 2.9)) * 0.4;
   }
   float slope = 1.0 - up;                                    // 0 flat, 0.13 at 30 degrees, 0.29 at 45
   float dry = clamp(0.35 + m * 0.9 + h / max(landLook.y, 1.0) * 0.25, 0.0, 1.0) * 0.75;
   vec3 c = mix(vec3(0.16, 0.28, 0.09), vec3(0.30, 0.29, 0.14), dry);
   float dirt = max(smoothstep(0.09, 0.2, slope), smoothstep(0.45, 0.7, m2) * 0.8);
   c = mix(c, vec3(0.26, 0.19, 0.11), dirt);
   float rock = smoothstep(0.2, 0.34, slope);
   c = mix(c, vec3(0.33, 0.32, 0.30), rock);
   grass = (1.0 - dry * 0.6) * (1.0 - dirt) * (1.0 - rock);
   if (landLook.z > -900.0)                                   // a beach
   {
      float beach = 1.0 - smoothstep(0.6, 1.8, h - landLook.z + m * 0.4);
      c = mix(c, vec3(0.62, 0.53, 0.36), beach);
      grass *= 1.0 - beach;
   }
   return c * (1.0 + m3 * 0.35);
}

// Ripples: which way the water faces
vec3 landRipples(vec2 p, float dist)
{
   float high = landLook.w * (1.0 - smoothstep(20.0, 400.0, dist) * 0.8), t = phTime;
   vec2 n = vec2(0.0);
   for (int i = 0; i < 5; i++)
   {
      float a = float(i) * 2.399 + 0.6, k = 0.9 * pow(1.9, float(i));
      vec2 w = vec2(cos(a), sin(a));
      n += w * cos(dot(p, w) * k + t * sqrt(9.8 * k) + float(i) * 1.7 + sin(dot(p, w.yx) * k * 0.31)) * pow(0.8, float(i));
   }
   n *= high;
   if (landIce.z > 0.0 && dist < 60.0)                        // rings of raindrops
   {
      ivec2 c = ivec2(floor(p * 2.5));
      uint now = uint(phTime * 1.6 + phCell(c, 31u) * 64.0);
      vec2 to = p * 2.5 - vec2(c) - 0.25 - 0.5 * vec2(phCell(c, now), phCell(c, now + 9u));
      float age = fract(phTime * 1.6 + phCell(c, 31u) * 64.0), r = length(to);
      n += to / max(r, 0.01) * sin((r - age * 0.5) * 60.0) * smoothstep(0.06, 0.0, abs(r - age * 0.5)) * (1.0 - age) * 0.25 * landIce.z;
   }
   return normalize(vec3(n, 1.0));
}

// The rings where a fish came out or went in. This loop and the one in landMarks have a fixed length: with one which isn't
// known beforehand, NVIDIA's compiler makes the whole shader a third slower
void landRings(vec2 p, inout vec3 N)
{
   vec2 n = vec2(0.0);
   for (int i = 0; i < 8; i++)
   {
      vec4 ring = texelFetch(landTex, LAND_RINGS + i);
      float age = phTime - ring.z;
      ring.w *= step(0.0, age) * step(age, 2.6);
      vec2 to = p - ring.xy;
      float r = length(to), wide = 0.15 + age * 0.9;
      n += to / max(r, 0.01) * sin((r - wide) * 22.0) * smoothstep(0.45, 0.0, abs(r - wide)) * (1.0 - age / 2.6) * 0.9 * ring.w;
   }
   N = normalize(vec3(N.xy / N.z + n, 1.0));
}

//--- Footprints and ruts --------------------------------------------------------
// How far the ground is pushed in (-1) or up at uv, where a mark's edges are at -1 and 1. The three shapes are those of
// the BASV World Builder's FOOT.BI: a shoe, a tyre, and a robot's foot
float landSole(vec2 uv)
{
   float x = uv.x + 0.1 * (uv.y - 0.2), y = clamp(uv.y, -0.62, 0.55), k = (y + 0.12) / 0.22;
   float r = 0.66 + 0.26 * smoothstep(-0.2, 0.35, y) - 0.06 * exp(-k * k);                 // heel, arch, ball
   float d = length(vec2(x, (uv.y - y) * 2.2) / vec2(r, 0.95));
   float h = smoothstep(0.45, 1.0, d) - 1.0 + 0.4 * smoothstep(0.85, 1.05, d) * (1.0 - smoothstep(1.05, 1.45, d));
   return h + 0.06 * (1.0 - smoothstep(0.25, 0.5, d)) * (0.5 + 0.5 * sin(uv.y * 22.0));
}
float landRut(vec2 uv, float along)
{
   float a = abs(uv.x);
   float h = smoothstep(0.75, 1.0, a) - 1.0 + 0.45 * smoothstep(0.95, 1.1, a) * (1.0 - smoothstep(1.1, 1.45, a));
   return h + 0.08 * (1.0 - smoothstep(0.6, 0.85, a)) * (0.5 + 0.5 * sin((along + a * 0.06) * 52.0));
}
float landPad(vec2 uv)
{
   vec2 a = abs(uv) - vec2(0.55, 0.65);
   float d = (length(max(a, 0.0)) + min(max(a.x, a.y), 0.0) + 0.6) / 0.9;
   float h = smoothstep(0.55, 1.0, d) - 1.0 + 0.4 * smoothstep(0.85, 1.05, d) * (1.0 - smoothstep(1.05, 1.5, d));
   float inner = 1.0 - smoothstep(0.45, 0.6, d);
   return h + inner * (0.16 * smoothstep(0.2, 0.75, sin(uv.y * 10.0 + 1.5)) + 0.12 * (1.0 - smoothstep(0.03, 0.08, abs(uv.y + 0.4))));
}
float landMarkAt(vec2 at, vec4 size, int shape)
{
   vec2 uv = at / size.xy;
   return shape == 0 ? landSole(uv) : shape == 1 ? landRut(uv, at.y + fract(size.w) * 0.120831) : landPad(uv);
}

// Presses them into the ground at p: its normal and its colour (as on the screen)
void landMarks(vec2 p, float pixelWide, inout vec3 N, inout vec3 c)
{
   ivec2 square = ivec2(floor(p)) & 63;
   vec4 head = texelFetch(landTex, LAND_MARKS + square.y * 64 + square.x);
   int first = int(head.x), many = int(head.y);
   vec2 slope = vec2(0.0);
   vec3 tint = vec3(1.0);
   float deepest = 0.0, fine = 1.0 - smoothstep(0.012, 0.05, pixelWide);
   for (int j = 0; j < 24; j++)
   {
      if (j >= many)
         break;
      int i = first + j;
      vec4 a = texelFetch(landTex, LAND_MARK + i * 2), b = texelFetch(landTex, LAND_MARK + i * 2 + 1);
      int code = int(b.w), shape = code & 3, kind = code >> 2;
      vec2 to = p - a.xy, right = vec2(a.w, -a.z), at = vec2(dot(to, right), dot(to, a.zw));
      if (abs(at.x) > abs(b.x) * 1.6 || abs(at.y) > b.y * (shape == 1 ? 1.0 : 1.6))
         continue;
      float deep = (kind == 2 ? 0.045 : kind == 1 ? 0.016 : 0.006) * (shape == 1 ? 1.6 : 1.0) * b.z;
      float h = landMarkAt(at, b, shape), e = max(0.004, pixelWide * 0.5);
      if (abs(h) * deep <= deepest)
         continue;                                            // where two are, the deeper one is seen
      deepest = abs(h) * deep;
      vec2 up = (vec2(landMarkAt(at + vec2(e, 0.0), b, shape), landMarkAt(at + vec2(0.0, e), b, shape)) - h) * deep / e;
      slope = (right * up.x + a.zw * up.y) * fine;
      tint = mix(vec3(1.0), kind == 2 ? vec3(0.80, 0.86, 0.97) : kind == 1 ? vec3(0.62, 0.60, 0.58) : vec3(0.88, 0.86, 0.84), clamp(-h, 0.0, 1.0) * b.z);
   }
   if (deepest > 0.0)
   {
      N = normalize(vec3(N.xy / max(N.z, 0.2) - slope, 1.0));
      c *= tint;
   }
}

// Fills in what a ray found at distance t: where, the normals, the colour (as on the screen) and how rough it is
void landSurface(vec3 o, vec3 d, float t, int what, bool first, out vec3 P, out vec3 N, out vec3 Ng, out vec3 c, out float rough)
{
   P = o + d * t;
   bool far = what > 2;
   float cell = landStep(far);
   vec2 q = P.xy / cell + float(landSide(far) / 2);
   ivec2 i = ivec2(floor(q));
   vec2 f = q - vec2(i);
   vec4 a = landPoint(far, i), b = landPoint(far, i + ivec2(1, 0)), g = landPoint(far, i + ivec2(0, 1)), h = landPoint(far, i + ivec2(1, 1));
   float ground = landMix(vec4(a.x, b.x, g.x, h.x), f);
   // the paint on it, laid over each other already
   float ka = (1.0 - f.x) * (1.0 - f.y), kb = f.x * (1.0 - f.y), kg = (1.0 - f.x) * f.y, kh = f.x * f.y;
   vec3 paint = landBytes(a.z) * ka + landBytes(b.z) * kb + landBytes(g.z) * kg + landBytes(h.z) * kh;
   vec3 laid = landBytes(a.w) * ka + landBytes(b.w) * kb + landBytes(g.w) * kg + landBytes(h.w) * kh;     // how much, its grass
   float grass;

   if (what == 2 || what == 4 || what == 5)
   {
      float level = what == 5 ? landLook.z : landMix(vec4(a.y, b.y, g.y, h.y), f), depth = what == 5 ? 12.0 : max(level - ground, 0.0);
#ifndef HARDWARE
      P.z = level;
#endif
      Ng = vec3(0.0, 0.0, 1.0);
      N = landRipples(P.xy, t);
      if (first && t < 150.0)
         landRings(P.xy, N);
      vec3 bed = landColor(P.xy, ground, 1.0, false, grass) * (1.0 - laid.x) + paint;
      vec3 deep = vec3(0.012, 0.035, 0.038);
      c = bed * 0.7 * exp(-depth * vec3(1.5, 0.75, 0.8)) + deep * (1.0 - exp(-depth * 0.8));
      c = toScreen(c);
      rough = 0.03;
      vec4 ice = seaIceAt(P.xy, depth, landIce);
      if (ice.x > 0.0)
      {
         float lies = clamp(landIce.y * 1.4 - 0.3 + 0.5 * landNoise(P.xy * 0.35), 0.0, 1.0);
         c = mix(c, seaIceColour(ice.xyz, vec4(landIce.x, lies, 0.0, 0.0)), ice.x * 0.94);
         rough = mix(rough, mix(0.22, 0.55, lies), ice.x);
         N = normalize(mix(N, Ng, ice.x));
      }
      if (dot(N, d) > -0.02) N = Ng;
      return;
   }

#ifdef HARDWARE
   Ng = normalize(f.x + f.y < 1.0 ? vec3(a.x - b.x, a.x - g.x, cell) : vec3(g.x - h.x, b.x - h.x, cell));
#else
   P.z = ground;
   Ng = normalize(vec3(mix(a.x - b.x, g.x - h.x, f.y), mix(a.x - g.x, b.x - h.x, f.x), cell));
#endif
   vec4 west = vec4(landPoint(far, i + ivec2(-1, 0)).x, a.x, landPoint(far, i + ivec2(-1, 1)).x, g.x);
   vec4 east = vec4(b.x, landPoint(far, i + ivec2(2, 0)).x, h.x, landPoint(far, i + ivec2(2, 1)).x);
   vec4 south = vec4(landPoint(far, i + ivec2(0, -1)).x, landPoint(far, i + ivec2(1, -1)).x, a.x, b.x);
   vec4 north = vec4(g.x, h.x, landPoint(far, i + ivec2(0, 2)).x, landPoint(far, i + ivec2(1, 2)).x);
   N = normalize(vec3(landMix(west - east, f), landMix(south - north, f), 2.0 * cell));

   c = landColor(P.xy, ground, N.z, first, grass);
   c = c * (1.0 - laid.x) + paint;
   grass = grass * (1.0 - laid.x) + laid.y;
   rough = 0.9;
   float pixelWide = t * camRight.w * 2.0 / passSize.x;
   float grain = 0.0;
   if (first)
   {
      // blades and grains, as fine as can still be seen
      float n1 = landNoise(P.xy * 9.0), n2 = landNoise(P.xy * 31.0), n3 = landNoise(P.xy * 1.7);
      float see1 = 1.0 - smoothstep(0.03, 0.12, pixelWide), see2 = 1.0 - smoothstep(0.008, 0.035, pixelWide);
      grain = n1 * see1 * 0.5 + n2 * see2 * 0.5;
      c *= 1.0 + grain * mix(0.35, 0.75, grass) + n3 * 0.1;
   }
   // the grass by season: fresh in spring, gold in autumn, brown in winter, here more than there
   vec3 tint = vec3(1.0) + vec3(-0.1, 0.25, -0.3) * season.x + vec3(0.85, 0.05, -0.45) * season.y + vec3(0.45, -0.15, 0.0) * season.z;
   tint = mix(vec3(1.0), tint, 0.85 + 0.15 * wxPatches(P.xy)) * (1.0 - 0.15 * season.z);
   c = toScreen(clamp(c * mix(vec3(1.0), tint, clamp(grass * 1.6, 0.0, 1.0)), 0.0, 1.0));

   vec4 lies = landCover(P.xy);
   if (lies.w > 0.01)
   {
      // autumn's leaves
      vec2 at = P.xy * 7.0 + 0.4 * vec2(landNoise(P.xy * 3.0), landNoise(P.yx * 3.0));
      ivec2 k = ivec2(floor(at));
      float hue = phCell(k, 3u), here = step(phCell(k, 4u), lies.w * 0.75) * (1.0 - smoothstep(0.32, 0.5, length(at - vec2(k) - 0.5)));
      vec3 leaf = mix(mix(vec3(0.45, 0.16, 0.08), vec3(0.62, 0.33, 0.1), smoothstep(0.2, 0.5, hue)), vec3(0.72, 0.55, 0.18), smoothstep(0.6, 0.9, hue));
      c = mix(c, leaf, first ? mix(lies.w * 0.45, here, 1.0 - smoothstep(0.03, 0.14, pixelWide)) : lies.w * 0.45);
   }
   float wet = min(lies.z, 1.0);
   if (wet > 0.0)
   {
      // puddles: in hollows first, more of them the wetter it is
      float level = mix(0.95, 0.1, clamp(lies.z - 0.45, 0.0, 1.0));
      float puddle = smoothstep(level, level + 0.12, landFbm(P.xy / 4.0) + 0.55) * smoothstep(0.95, 0.99, N.z) * (1.0 - 0.7 * grass) * min(wet * 2.0, 1.0);
      puddle = max(puddle, smoothstep(1.25, 1.55, lies.z + 0.1 * landNoise(P.xy * 1.3)) * smoothstep(0.93, 0.98, N.z));
      c *= mix(1.0, 0.72, wet);
      rough = mix(mix(rough, 0.45, wet * 0.8), 0.03, puddle);
      c = mix(c, c * vec3(0.55, 0.57, 0.6), puddle);
      vec3 still = vec3(0.0, 0.0, 1.0);
      if (landIce.z > 0.0 && first && puddle > 0.02)
         still = landRipples(P.xy, t);
      N = normalize(mix(N, still, puddle));
   }
   if (lies.x > 0.003)
   {
      // Snow. A little of it only fills the ground's small hollows; it lies thinner where it's steep and has a ragged edge
      float edge = landNoise(P.xy * 1.1) * 0.5 + landNoise(P.xy * 4.3) * 0.3 + grain * 0.7;
      float snow = smoothstep(0.03, 0.16, lies.x * (1.0 + 0.5 * edge) - 0.05 * (edge + 1.0) * (0.4 + grass)) * smoothstep(0.38, 0.6, N.z + edge * 0.1);
      vec3 white = vec3(0.86, 0.88, 0.92) * (1.0 + 0.03 * edge);
      c = mix(c, white, snow);
      rough = mix(rough, 0.55, snow);
      N = normalize(mix(N, Ng, snow * 0.5));
   }
   if (first && t < 90.0 && !far)
      landMarks(P.xy, pixelWide, N, c);
   if (dot(N, d) > 0.0) N = Ng;
}
