// Photon's tracer (../shaders/trace.glsl) for Metal, finding hits in two ways: with the search tree in the shader, as
// OpenGL has to, and with the graphics card's ray tracing hardware. Everything else is the same code, so the difference
// in time is the difference between the two. Copyright (c) 2026 Matthew A Motsinger. MIT License, see ../SOURCES.md.
//
// Not here: the sky's and clouds' textures (a plain gradient takes their place), seasons, snow and rain.
#include <metal_stdlib>
#include <metal_raytracing>
using namespace metal;
using namespace metal::raytracing;

constant bool HARDWARE [[function_constant(0)]];
constant bool PATHS [[function_constant(1)]];      // path tracing
constant bool MOVING [[function_constant(2)]];     // the characters' corners come from the skinning

constant float FAR = 1e9;
constant float PI = 3.14159265;

struct Thing { float4 a, b, c, n[3]; };
struct Node { float4 lo, hi; };
struct Material { float4 m0, m1, m2, m3, more[3]; };
struct Moved { packed_float3 pos; float pad0; packed_float3 normal; float pad1; };
struct Uniforms
{
   float4 eye, forward, right, up;
   float4 light, sun, sky, horizon;
   uint width, height, frame, samples;
   int bounces, groundMat, lampCount, firstMover;
   float history;
   float pad[3];
};
typedef intersector<triangle_data, instancing> Finder;
struct Scene
{
   constant Uniforms &u;
   device const Thing *things;
   device const Node *nodes;
   device const Material *mats;
   device const float4 *lamps, *lampColors;
   instance_acceleration_structure tree;
   intersection_function_table<triangle_data, instancing> table;
   device const uint *firstOf;     // for each instance: where its list of things starts
   device const uint *thingOf;
   device const int4 *which;
   device const Moved *moved;
};

//--- Skinning, as skin.glsl -----------------------------------------------------
struct Corner { packed_float3 pos; uint first; packed_float3 normal; uint count; };
kernel void skin(device const Corner *corners [[buffer(0)]], device const uint2 *influences [[buffer(1)]], device const float4 *bones [[buffer(2)]],
                 device Moved *out [[buffer(3)]], constant uint4 &layout [[buffer(4)]], uint i [[thread_position_in_grid]])
{
   uint v = i + layout.y, first = corners[v].first + layout.z;
   float4 p = float4(float3(corners[v].pos), 1.0);
   float3 n = corners[v].normal, op = 0.0, on = 0.0;
   for (uint k = 0; k < corners[v].count; k++)
   {
      uint2 inf = influences[first + k];
      uint b = (inf.x + layout.w) * 3;
      float w = as_type<float>(inf.y);
      op += float3(dot(bones[b], p), dot(bones[b + 1], p), dot(bones[b + 2], p)) * w;
      on += float3(dot(bones[b].xyz, n), dot(bones[b + 1].xyz, n), dot(bones[b + 2].xyz, n)) * w;
   }
   out[v].pos = op;
   out[v].normal = normalize(on);
}

//--- Random numbers, as common.glsl and trace.glsl --------------------------------
constant uint STEPS[32] = {
   0x6A09E667u, 0xBB67AE85u, 0x3C6EF372u, 0xA54FF53Au, 0x510E527Fu, 0x9B05688Cu, 0x1F83D9ABu, 0x5BE0CD19u,
   0xCBBB9D5Du, 0x629A292Au, 0x9159015Au, 0x152FECD8u, 0x67332667u, 0x8EB44A87u, 0xDB0C2E0Du, 0x47B5481Du,
   0xAE5F9156u, 0xCF6C85D3u, 0x2F73477Du, 0x6D1826CAu, 0x8B43D457u, 0xE360B596u, 0x1C456002u, 0x6F196331u,
   0xD94EBEB1u, 0x0CC4A611u, 0x261DC1F2u, 0x5815A7BEu, 0x70B7ED67u, 0xA1513C69u, 0x44F93635u, 0x720DCDFDu};
uint mix1(uint x)
{
   x = (x ^ (x >> 16)) * 0x9D3B4E65u;
   x = (x ^ (x >> 13)) * 0x5BD1C7A3u;
   x = (x ^ (x >> 17)) * 0xE61F29B5u;
   return x ^ (x >> 15);
}
uint mix2(uint a, uint b) { return mix1(a + 0x7F4A7C15u * mix1(b + 0x1B873593u)); }
float unit(uint h) { return float(h >> 8) * (1.0 / 16777216.0); }
struct Random
{
   uint pixel, sample;
   float get(int dim) const
   {
      return dim < 32 ? unit(mix2(pixel, uint(dim)) + sample * STEPS[dim]) : unit(mix2(pixel, mix2(sample, uint(dim))));
   }
};

//--- Finding hits in the shader, as trace.glsl --------------------------------------
float boxEntry(device const Node &n, float3 o, float3 inv, float tMax)
{
   float3 a = (n.lo.xyz - o) * inv, b = (n.hi.xyz - o) * inv, lo = min(a, b), hi = max(a, b);
   float t0 = max(max(lo.x, lo.y), max(lo.z, 0.0)), t1 = min(min(hi.x, hi.y), min(hi.z, tMax));
   return t0 <= t1 * 1.0000004 ? t0 : FAR;
}
bool meetsBall(float4 a, float r, float3 o, float3 d, float tMin, thread float &t)
{
   float3 m = o - a.xyz;
   float h = dot(m, d);
   float3 off = m - h * d;
   float disc = r * r - dot(off, off);
   if (disc < 0.0)
      return false;
   float s = sqrt(disc), n = -h - s;
   if (n <= tMin) n = -h + s;
   if (n <= tMin || n >= t)
      return false;
   t = n;
   return true;
}
bool meets(device const Thing &thing, float3 o, float3 d, thread float &t, thread float2 &uv, bool shadow, bool glassBlocks)
{
   int kind = int(thing.b.w);
   if (shadow && (kind & 2) != 0 && !glassBlocks)
      return false;
   if (kind & 1)
      return meetsBall(thing.a, thing.b.x, o, d, 0.0, t);
   float3 e1 = thing.b.xyz, e2 = thing.c.xyz, p = cross(d, e2);
   float det = dot(e1, p);
   if (abs(det) < 1e-12)
      return false;
   float3 s = (o - thing.a.xyz) / det;
   float u = dot(s, p);
   float3 q = cross(s, e1);
   float v = dot(d, q), n = dot(e2, q);
   if (u < 0.0 || v < 0.0 || u + v > 1.0 || n <= 0.0 || n >= t)
      return false;
   t = n;
   uv = float2(u, v);
   return true;
}
int walk(thread const Scene &s, float3 o, float3 d, thread float &t, thread float2 &uv, bool shadow, bool glassBlocks)
{
   int found = -1;
   float3 inv = 1.0 / select(d, float3(1e-9), abs(d) < 1e-9);
   int later[40];
   float laterT[40];
   int sp = 0, node = 0;
   if (boxEntry(s.nodes[0], o, inv, t) >= FAR)
      return found;
   for (int guard = 0; guard < 2048; guard++)
   {
      int first = int(s.nodes[node].lo.w), count = int(s.nodes[node].hi.w);
      if (count > 0)
      {
         for (int i = first; i < first + count; i++)
            if (meets(s.things[i], o, d, t, uv, shadow, glassBlocks))
            {
               found = i;
               if (shadow)
                  return found;
            }
      }
      else
      {
         float a = boxEntry(s.nodes[first], o, inv, t), b = boxEntry(s.nodes[first + 1], o, inv, t);
         int near = a <= b ? first : first + 1;
         if (max(a, b) < FAR && sp < 40)
         {
            later[sp] = first + first + 1 - near;
            laterT[sp++] = max(a, b);
         }
         if (min(a, b) < FAR)
         {
            node = near;
            continue;
         }
      }
      bool more = false;
      while (sp > 0 && !more)
      {
         node = later[--sp];
         more = laterT[sp] < t;
      }
      if (!more)
         break;
   }
   return found;
}

//--- Finding hits with the hardware ---------------------------------------------------
struct BoxHit { bool accept [[accept_intersection]]; float distance [[distance]]; };
[[intersection(bounding_box, triangle_data, instancing)]]
BoxHit ballHit(float3 o [[origin]], float3 d [[direction]], float tMin [[min_distance]], float tMax [[max_distance]],
               uint i [[primitive_id]], device const float4 *balls [[buffer(0)]])
{
   BoxHit r;
   r.distance = tMax;
   r.accept = meetsBall(balls[i], balls[i].w, o, d, tMin, r.distance);
   return r;
}
[[intersection(bounding_box, triangle_data, instancing)]]
BoxHit glassHit(float3 o [[origin]], float3 d [[direction]], float tMin [[min_distance]], float tMax [[max_distance]],
               uint i [[primitive_id]], device const float4 *balls [[buffer(1)]])
{
   BoxHit r;
   r.distance = tMax;
   r.accept = meetsBall(balls[i], balls[i].w, o, d, tMin, r.distance);
   return r;
}

int find(thread const Scene &s, float3 o, float3 d, thread float &t, thread float2 &uv, bool shadow, bool glassBlocks)
{
   uv = 0.0;
   if (!HARDWARE)
      return walk(s, o, d, t, uv, shadow, glassBlocks);
   Finder f;
   f.accept_any_intersection(shadow);
   f.assume_geometry_type(geometry_type::triangle | geometry_type::bounding_box);
   ray r(o, d, 0.0, t);
   auto hit = f.intersect(r, s.tree, shadow && !glassBlocks ? 1 : 3, s.table);     // glass has 2 as its mask
   if (hit.type == intersection_type::none)
      return -1;
   t = hit.distance;
   if (hit.type == intersection_type::triangle)
      uv = hit.triangle_barycentric_coord;
   return shadow ? 0 : int(s.thingOf[s.firstOf[hit.instance_id] + hit.primitive_id]);
}

bool blocked(thread const Scene &s, float3 o, float3 d, float dist, bool glassBlocks)
{
   if (s.u.groundMat >= 0 && d.z < 0.0 && o.z > 0.0 && -o.z / d.z < dist)
      return true;
   float2 uv;
   float t = dist;
   return find(s, o, d, t, uv, true, glassBlocks) >= 0;
}

//--- Surfaces, light and paths, as trace.glsl --------------------------------------------
struct Surface { float3 P, N, Ng; bool inside; float3 color, glow; float rough, metal, glass; int lamp; };
float3 unpackColor(float w)
{
   uint c = uint(max(w - 1.0, 0.0));
   return float3(c & 255u, (c >> 8) & 255u, (c >> 16) & 255u) / 255.0;
}
bool closest(thread const Scene &scene, float3 o, float3 d, bool first, thread float &t, thread Surface &s)
{
   float2 uv;
   t = FAR;
   int i = find(scene, o, d, t, uv, false, false), m;
   float3 painted = -1.0;
   s.lamp = -1;
   if (scene.u.groundMat >= 0 && d.z < 0.0 && o.z > 0.0 && -o.z / d.z < t)
   {
      t = -o.z / d.z;
      m = scene.u.groundMat;
      s.P = float3((o + d * t).xy, 0.0);
      s.Ng = s.N = float3(0.0, 0.0, 1.0);
      s.inside = false;
   }
   else if (i < 0)
      return false;
   else
   {
      Thing g = scene.things[i];
      m = int(g.a.w);
      s.P = o + d * t;
      if (int(g.b.w) & 1)
      {
         s.Ng = s.N = normalize(s.P - g.a.xyz);
         s.P = g.a.xyz + s.N * g.b.x;
         s.lamp = int(g.b.y);
      }
      else
      {
         if (MOVING && i >= scene.u.firstMover)
         {
            int4 w = scene.which[i - scene.u.firstMover];
            float3 a = scene.moved[w.x].pos;
            g.a.xyz = a;
            g.b.xyz = scene.moved[w.y].pos - a;
            g.c.xyz = scene.moved[w.z].pos - a;
            for (int k = 0; k < 3; k++)
               g.n[k].xyz = scene.moved[w[k]].normal;
         }
         s.Ng = normalize(cross(g.b.xyz, g.c.xyz));
         s.P = g.a.xyz + g.b.xyz * uv.x + g.c.xyz * uv.y;
         s.N = s.Ng;
         if (g.c.w == 1.0)
         {
            s.N = normalize(g.n[0].xyz * (1.0 - uv.x - uv.y) + g.n[1].xyz * uv.x + g.n[2].xyz * uv.y);
            if (g.n[0].w > 0.0)
               painted = unpackColor(g.n[0].w) * (1.0 - uv.x - uv.y) + unpackColor(g.n[1].w) * uv.x + unpackColor(g.n[2].w) * uv.y;
         }
      }
      s.inside = dot(s.Ng, d) > 0.0;
      if (s.inside) s.Ng = -s.Ng;
      if (dot(s.N, s.Ng) < 0.0) s.N = -s.N;
   }
   Material mat = scene.mats[m];
   float3 c = painted.x >= 0.0 ? painted * mat.m0.rgb : mat.m0.rgb;
   s.rough = mat.m0.w;
   s.glow = mat.m1.rgb;
   s.metal = mat.m1.w;
   s.glass = mat.m3.x;
   if (mat.m2.w > 0.0)
   {
      float3 q = (s.P + s.Ng * 0.01) / mat.m2.w;
      int3 k = int3(floor(q));
      float fine = first ? t * scene.u.right.w / float(scene.u.width) / (mat.m2.w * max(dot(s.Ng, -d), 0.02)) : 0.2;
      c = mix(c, mat.m2.rgb, mix(float((k.x + k.y + k.z) & 1), 0.5, clamp(fine * 3.0 - 0.5, 0.0, 1.0)));
   }
   s.color = pow(max(c, 0.0), 2.2);
   return true;
}

float ggx(float nh, float a) { float k = nh * nh * (a * a - 1.0) + 1.0; return a * a / (PI * k * k); }
float smith(float nv, float nl, float a)
{
   float a2 = a * a;
   return 0.5 / max(nl * sqrt(nv * nv * (1.0 - a2) + a2) + nv * sqrt(nl * nl * (1.0 - a2) + a2), 1e-6);
}
float3 fresnel(float3 f0, float c) { return f0 + (1.0 - f0) * pow(1.0 - c, 5.0); }
void sides(float3 n, thread float3 &t, thread float3 &b)
{
   t = normalize(abs(n.z) < 0.9 ? cross(float3(0.0, 0.0, 1.0), n) : cross(float3(1.0, 0.0, 0.0), n));
   b = cross(n, t);
}
struct Lobe { float a, pSpec; float3 f0; };
Lobe lobeOf(thread const Surface &s)
{
   Lobe l;
   float r = s.rough * 0.92 + 0.04;
   l.a = r * r;
   l.f0 = mix(float3(0.04), s.color, s.metal);
   l.pSpec = clamp(mix(0.15, 0.9, s.metal) + (1.0 - r) * 0.3, 0.1, 0.95);
   return l;
}
float3 turn(thread const Surface &s, Lobe l, float3 V, float3 L, thread float &pdf)
{
   float3 H = normalize(V + L);
   float nl = dot(s.N, L), nv = clamp(dot(s.N, V), 1e-3, 1.0);
   pdf = 0.0;
   if (nl <= 0.0 || dot(s.Ng, L) <= 0.0)
      return 0.0;
   float nh = clamp(dot(s.N, H), 0.0, 1.0), hv = clamp(dot(H, V), 1e-4, 1.0), d = ggx(nh, l.a);
   float3 F = fresnel(l.f0, hv);
   pdf = (1.0 - l.pSpec) * nl / PI + l.pSpec * d * nh / (4.0 * hv);
   return (s.color * (1.0 - s.metal) * (1.0 - F) / PI + F * (d * smith(nv, nl, l.a))) * nl;
}
float luminance(float3 c) { return dot(c, float3(0.2126, 0.7152, 0.0722)); }
float3 clampLight(float3 c, int bounce) { float l = luminance(c); return bounce == 0 || l <= 12.0 ? c : c * (12.0 / l); }
float3 inCone(float3 c, float cosMax, float u1, float u2)
{
   float3 t, b;
   sides(c, t, b);
   float ct = 1.0 - u1 * (1.0 - cosMax), st = sqrt(max(1.0 - ct * ct, 0.0)), phi = 2.0 * PI * u2;
   return normalize(c * ct + t * (st * cos(phi)) + b * (st * sin(phi)));
}
float ballCone(float4 lamp, float3 P)
{
   float3 to = lamp.xyz - P;
   float s2 = clamp(lamp.w * lamp.w / dot(to, to), 0.0, 0.9999);
   return s2 / (1.0 + sqrt(1.0 - s2));
}
float3 skyAt(thread const Scene &s, float3 d)
{
   return mix(s.u.horizon.rgb, s.u.sky.rgb * 0.7, pow(clamp(d.z, 0.0, 1.0), 0.45));
}

float3 directLight(thread const Scene &scene, thread const Random &r, thread const Surface &s, Lobe l, float3 V, int dim)
{
   float3 sum = 0.0;
   float pdf;
   float3 from = s.P + s.Ng * (0.002 + 2e-6 * length(s.P - scene.u.eye.xyz) + 1e-6 * length(s.P));
   {
      float3 L = inCone(scene.u.light.xyz, 0.99996, r.get(dim), r.get(dim + 1));
      float3 f = turn(s, l, V, L, pdf) * PI * scene.u.sun.rgb;
      if (max(f.x, max(f.y, f.z)) > 1e-5 && !blocked(scene, from, L, FAR, false))
         sum += f;
   }
   int count = scene.u.lampCount;
   if (count > 0)
   {
      int i = min(int(r.get(dim + 2) * float(count)), count - 1);
      float4 lamp = scene.lamps[i];
      float3 to = lamp.xyz - s.P;
      if (dot(to, to) > lamp.w * lamp.w * 1.001)
      {
         float cone = ballCone(lamp, s.P);
         float3 L = inCone(normalize(to), 1.0 - cone, r.get(dim + 3), r.get(dim + 4));
         float3 f = turn(s, l, V, L, pdf);
         float here = 1.0 / (2.0 * PI * max(cone, 1e-7) * float(count));
         if (max(f.x, max(f.y, f.z)) > 0.0)
         {
            float h = dot(to, L), d = h - sqrt(max(lamp.w * lamp.w - (dot(to, to) - h * h), 0.0));
            if (!blocked(scene, from, L, d - 0.01, PATHS))
               sum += f * scene.lampColors[i].rgb / here * (PATHS ? here / (here + pdf) : 1.0);
         }
      }
   }
   return sum;
}

float3 path(thread const Scene &scene, thread const Random &r, float3 o, float3 d, thread float4 &guide, thread float4 &albedo)
{
   float3 thr = 1.0, rad = 0.0;
   float pdf = -1.0;
   int solid = 0, maxBounces = scene.u.bounces, lampCount = scene.u.lampCount;
   guide = float4(0.0, 0.0, 0.0, -1.0);
   albedo = float4(1.0, 1.0, 1.0, 0.0);
   for (int bounce = 0; bounce <= maxBounces + 6; bounce++)
   {
      float t;
      Surface s;
      int dim = 2 + bounce * 10;
      if (!closest(scene, o, d, bounce == 0, t, s))
      {
         rad += clampLight(thr * skyAt(scene, d), bounce);
         break;
      }
      if (bounce == 0)
      {
         guide = float4(s.N, t);
         albedo.a = log2(1.0 + luminance(s.lamp >= 0 ? scene.lampColors[s.lamp].rgb : s.glow));
      }
      float3 V = -d;
      if (s.lamp >= 0)
      {
         float w = 1.0;
         if (pdf >= 0.0)
            w = PATHS ? pdf / (pdf + 1.0 / (2.0 * PI * max(ballCone(scene.lamps[s.lamp], o), 1e-7) * float(lampCount))) : 0.0;
         else if (!PATHS && solid > 0)
            w = 0.0;
         rad += clampLight(thr * scene.lampColors[s.lamp].rgb * w, bounce);
         break;
      }
      rad += clampLight(thr * s.glow, bounce);
      float eps = 0.002 + t * 2e-6 + 1e-6 * length(s.P);
      if (s.glass > 0.0)
      {
         float eta = s.inside ? s.glass : 1.0 / s.glass, c = clamp(dot(V, s.N), 0.0, 1.0);
         float r0 = (s.glass - 1.0) / (s.glass + 1.0);
         r0 *= r0;
         float3 R = refract(d, s.N, eta);
         bool total = dot(R, R) < 1e-6;
         float ct = s.inside && !total ? abs(dot(R, s.N)) : c;
         float F = total ? 1.0 : r0 + (1.0 - r0) * pow(1.0 - ct, 5.0);
         if (s.inside)
            thr *= exp(-(1.0 - s.color) * t * 1.5);
         if (r.get(dim) < F)
         {
            d = reflect(d, s.N);
            o = s.P + s.Ng * eps;
         }
         else
         {
            d = normalize(R);
            o = s.P - s.Ng * eps;
         }
         pdf = -1.0;
         continue;
      }
      Lobe l = lobeOf(s);
      if (solid == 0 && bounce == 0)
         albedo.rgb = mix(s.color, l.f0, s.metal);
      rad += clampLight(thr * directLight(scene, r, s, l, V, dim + 4), bounce);
      if (solid++ >= maxBounces)
      {
         if (!PATHS)
            rad += clampLight(thr * mix(s.color * scene.u.sky.rgb * (0.3 + 0.3 * s.N.z), l.f0 * skyAt(scene, reflect(d, s.N)) * 0.7, s.metal), bounce);
         break;
      }
      float3 tx, ty, L;
      sides(s.N, tx, ty);
      float u1 = r.get(dim + 1), phi = 2.0 * PI * r.get(dim + 2);
      if (r.get(dim) < l.pSpec)
      {
         float ct = sqrt((1.0 - u1) / (1.0 + (l.a * l.a - 1.0) * u1)), st = sqrt(max(1.0 - ct * ct, 0.0));
         L = reflect(d, normalize(tx * (st * cos(phi)) + ty * (st * sin(phi)) + s.N * ct));
      }
      else
         L = normalize(tx * (sqrt(u1) * cos(phi)) + ty * (sqrt(u1) * sin(phi)) + s.N * sqrt(1.0 - u1));
      float3 f = turn(s, l, V, L, pdf);
      if (pdf <= 1e-6)
         break;
      thr *= f / pdf;
      if (solid > 2)
      {
         float q = clamp(max(thr.x, max(thr.y, thr.z)), 0.05, 0.95);
         if (r.get(dim + 3) > q)
            break;
         thr /= q;
      }
      o = s.P + s.Ng * eps;
      d = L;
   }
   if (!(luminance(rad) >= 0.0 && luminance(rad) < 1e6))
      rad = 0.0;
   return rad;
}

kernel void trace(uint2 at [[thread_position_in_grid]], constant Uniforms &u [[buffer(0)]], device const Thing *things [[buffer(1)]],
                  device const Node *nodes [[buffer(2)]], device const Material *mats [[buffer(3)]], device const float4 *lamps [[buffer(4)]],
                  device const float4 *lampColors [[buffer(5)]], instance_acceleration_structure tree [[buffer(6)]],
                  intersection_function_table<triangle_data, instancing> table [[buffer(7)]], device const uint *firstOf [[buffer(8)]],
                  device const uint *thingOf [[buffer(9)]], device const int4 *which [[buffer(10)]], device const Moved *moved [[buffer(11)]],
                  texture2d<float, access::read_write> accum [[texture(0)]], texture2d<float, access::write> outGuide [[texture(1)]],
                  texture2d<float, access::write> outAlbedo [[texture(2)]])
{
   Scene scene = {u, things, nodes, mats, lamps, lampColors, tree, table, firstOf, thingOf, which, moved};
   Random r;
   r.pixel = mix2(at.x, u.height - 1 - at.y);
   float3 light = 0.0;
   float4 guide = 0.0, albedo = 0.0;
   for (uint i = 0; i < u.samples; i++)
   {
      r.sample = u.frame * u.samples + i;
      float2 s = (float2(at) + float2(r.get(0), 1.0 - r.get(1))) / float2(u.width, u.height) * 2.0 - 1.0;
      float3 d = normalize(u.forward.xyz + u.right.xyz * (s.x * u.right.w) - u.up.xyz * (s.y * u.up.w));
      float4 g, a;
      light += path(scene, r, u.eye.xyz, d, g, a);
      albedo += a;
      if (i == 0)
         guide = g;
   }
   light /= float(u.samples);
   float4 old = u.history > 0.0 ? accum.read(at) : float4(0.0);
   float n = min(old.w, u.history);
   accum.write(float4((old.rgb * n + light) / (n + 1.0), n + 1.0), at);
   outGuide.write(guide, at);
   outAlbedo.write(albedo / float(u.samples), at);
}
