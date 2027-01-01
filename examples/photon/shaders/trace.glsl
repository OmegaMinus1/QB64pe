// The ray tracer and the path tracer.
//
// The scene is a tree of boxes with triangles and balls in it (built by photon.bm), read from buffer textures. The
// choice of bounce directions, the weights, the limits and the firefly clamp follow TorquePhoton's path tracer
// (core/postFX/scripts/RT/rtPathTraceC.hlsl, Copyright (c) 2026 Matthew A Motsinger). That one asks the graphics
// card's ray tracing hardware for its hits; finding them here, glass, the lights, the random numbers and keeping
// the picture while the camera moves are written for this library.
//
//   traceMode 1  ray tracing: soft shadows, reflections, glass and one bounce of light, a new picture each frame
//   traceMode 2  path tracing: light bounces on and on, and the picture gets cleaner while nothing changes
layout(location = 0) out vec4 outAccum;    // the average light, w its samples
layout(location = 1) out vec4 outGuide;    // the first hit's normal, w its distance (-1 the sky)
layout(location = 2) out vec4 outAlbedo;   // its colour

#ifndef LAND                    // land.glsl has them already
uniform vec2 passSize;
uniform vec4 season;           // see weatherMaterial.glsl
vec3 toLinear(vec3 c) { return pow(max(c, 0.0), vec3(2.2)); }
vec3 toScreen(vec3 c) { return pow(max(c, 0.0), vec3(1.0 / 2.2)); }
#endif
uniform samplerBuffer nodeTex;    // 2 each: low corner, first child or thing; high corner, how many things (0: a branch)
uniform samplerBuffer thingTex;   // 6 each: corner a, material; b - a, kind; c - a, smooth; the three normals, colour
                                  // kind: 1 a ball, 2 glass, 4 moves, 8 can be seen through
                                  // smooth: 1 has normals, 2 a corner's colour is its place on pictures instead
uniform samplerBuffer beforeTex;  // 3 each: the triangles which move, in the last frame
uniform samplerBuffer matTex;     // 7 each: colour, roughness; glow, metal; second colour, checker size; glass, leafy, is there
                                  // more, how much it glows; alpha, 1 cut out or 2 blended, cutoff, bumps; its pictures:
                                  // colour, normals, surface, shade; the one for its glow, how much shade, metres of a picture
uniform sampler2DArray pictureTex;
uniform int sheerThere;           // are there things of kind 8?
uniform sampler2D oldAccumTex;
uniform sampler2D oldGuideTex;
uniform sampler2D oldAlbedoTex;
uniform int traceMode;
uniform int nodeCount;
uniform int groundMat;         // the endless ground's material, -1 for none
uniform int samplesPerFrame;
uniform int maxBounces;
uniform float clampAt;         // the brightest a bounce may add
uniform float historyCap;      // how many samples the average keeps
uniform int cameraStill;
uniform int sceneMoves;        // something else than the camera does
uniform int lampCount;
uniform vec4 lamps[16];        // glowing balls: centre, radius
uniform vec4 lampColors[16];
uniform vec4 snowCover;        // x how much, y the snow line, z how wet things are

const float FAR = 1e9;
const float PI = 3.14159265;

//--- Random numbers -----------------------------------------------------------
// Each dimension steps by the fractional part of its own prime's square root, from a place of the pixel's own. That
// spreads a pixel's samples more evenly than chance does. Later bounces use plain random numbers.
const uint STEPS[32] = uint[32](
   0x6A09E667u, 0xBB67AE85u, 0x3C6EF372u, 0xA54FF53Au, 0x510E527Fu, 0x9B05688Cu, 0x1F83D9ABu, 0x5BE0CD19u,
   0xCBBB9D5Du, 0x629A292Au, 0x9159015Au, 0x152FECD8u, 0x67332667u, 0x8EB44A87u, 0xDB0C2E0Du, 0x47B5481Du,
   0xAE5F9156u, 0xCF6C85D3u, 0x2F73477Du, 0x6D1826CAu, 0x8B43D457u, 0xE360B596u, 0x1C456002u, 0x6F196331u,
   0xD94EBEB1u, 0x0CC4A611u, 0x261DC1F2u, 0x5815A7BEu, 0x70B7ED67u, 0xA1513C69u, 0x44F93635u, 0x720DCDFDu);
uint rPixel, rSample;
float rnd(int dim)
{
   if (dim < 32)
      return phUnit(phMix2(rPixel, uint(dim)) + rSample * STEPS[dim]);
   return phUnit(phMix2(rPixel, phMix2(rSample, uint(dim))));
}

//--- Finding what a ray meets --------------------------------------------------
bool glassBlocks = false;    // for shadow rays: glass stops them
bool sheerOnly = false;      // the hardware's walk only looks for what can be seen through
float dice = 2.0;            // a shadow ray gets by that where less of it is there than this number, chosen by chance
bool landToo = false;        // the hardware's walk looks for the ground, too
int landFound = 0;           // and this is what it met of it, as landWalk says it
// The pictures of a material repeat every so many metres. Each corner has its place on them, in millimetres, in one number
// (see phMap in photon.bm). Balls have theirs as a globe has.
const float PICTURE = 1024.0;     // pixels
vec2 unpackPlace(float w)
{
   uint n = floatBitsToUint(w);
   n = n >= 0x80000000u ? n - 0x01800000u : n - 0x00800000u;
   return vec2(float(n & 65535u), float(n >> 16)) * 0.001;
}
// Where thing i was hit on its pictures, and which way their right side and their top are. False if it has no place there.
bool placeOn(int i, vec2 uv, vec3 P, float metres, out vec2 at, out vec3 right, out vec3 top)
{
   vec4 a = texelFetch(thingTex, i * 6), b = texelFetch(thingTex, i * 6 + 1), c = texelFetch(thingTex, i * 6 + 2);
   if ((int(b.w) & 1) == 1)
   {
      vec3 n = normalize(P - a.xyz);
      float girth = max(floor(6.2831853 * b.x / metres + 0.5), 1.0) * metres;      // a whole number of them, or there is a seam
      at = vec2((atan(n.y, n.x) + c.y) / 6.2831853 * girth, asin(clamp(n.z, -1.0, 1.0)) * b.x);
      right = normalize(vec3(-n.y, n.x + 1e-6, 0.0));
      top = cross(n, right);
      return true;
   }
   if (c.w < 1.5)
      return false;
   vec2 pa = unpackPlace(texelFetch(thingTex, i * 6 + 3).w);
   vec2 pb = unpackPlace(texelFetch(thingTex, i * 6 + 4).w) - pa, pc = unpackPlace(texelFetch(thingTex, i * 6 + 5).w) - pa;
   at = pa + pb * uv.x + pc * uv.y;
   float turned = pb.x * pc.y - pb.y * pc.x < 0.0 ? -1.0 : 1.0;
   right = normalize((b.xyz * pc.y - c.xyz * pb.y) * turned + vec3(1e-9));
   top = normalize((c.xyz * pb.x - b.xyz * pc.x) * turned + vec3(1e-9));
   return true;
}
vec4 pictureAt(float which, vec2 at, float blur) { return textureLod(pictureTex, vec3(at, which - 1.0), blur); }

// How much of a material is there, with m4 its fifth row and alpha what its picture says, too
float alphaOf(vec4 m4, float alpha)
{
   return m4.y < 0.5 ? 1.0 : m4.y < 1.5 ? step(m4.z, alpha * m4.x) : clamp(alpha * m4.x, 0.0, 1.0);
}

// How much of thing i is there where a ray meets it, for those of kind 8. The same as in closest, but no more than shadows
// need: a second look at everything placeOn does would make the whole tracer a third slower. Balls have no holes here.
float sheerAt(int i, vec4 a, bool ball, vec2 uv)
{
   int m = int(a.w) * 7;
   vec4 m4 = texelFetch(matTex, m + 4);
   float alpha = 1.0, colors = texelFetch(matTex, m + 5).x;
   if (colors > 0.0 && !ball)
   {
      vec2 pa = unpackPlace(texelFetch(thingTex, i * 6 + 3).w);
      vec2 pb = unpackPlace(texelFetch(thingTex, i * 6 + 4).w) - pa, pc = unpackPlace(texelFetch(thingTex, i * 6 + 5).w) - pa;
      vec2 at = (pa + pb * uv.x + pc * uv.y) / texelFetch(matTex, m + 6).z;
      alpha = pictureAt(colors, vec2(at.x, -at.y), 1.0).a;
   }
   return alphaOf(m4, alpha);
}
#ifndef HARDWARE             // metaltrace.h has its own walk
float boxEntry(int node, vec3 o, vec3 inv, float tMax)
{
   vec3 a = (texelFetch(nodeTex, node * 2).xyz - o) * inv;
   vec3 b = (texelFetch(nodeTex, node * 2 + 1).xyz - o) * inv;
   vec3 lo = min(a, b), hi = max(a, b);
   float t0 = max(max(lo.x, lo.y), max(lo.z, 0.0));
   float t1 = min(min(hi.x, hi.y), min(hi.z, tMax));
   return t0 <= t1 * 1.0000004 ? t0 : FAR;
}

// Does the ray meet a thing nearer than t?
bool meets(int i, vec3 o, vec3 d, float tMin, inout float t, inout vec2 uv, bool shadow)
{
   vec4 a = texelFetch(thingTex, i * 6), b = texelFetch(thingTex, i * 6 + 1);
   int kind = int(b.w);
   if (shadow && (kind & 2) != 0 && !glassBlocks)
      return false;                 // glass lets light by
   if ((kind & 1) == 1)
   {
      vec3 m = o - a.xyz;
      float h = dot(m, d);
      vec3 off = m - h * d;         // (steadier for small balls far away than the usual formula)
      float disc = b.x * b.x - dot(off, off);
      if (disc < 0.0)
         return false;
      float s = sqrt(disc), n = -h - s;
      if (n <= tMin) n = -h + s;
      if (n <= tMin || n >= t)
         return false;
      if (shadow && (kind & 8) != 0 && sheerAt(i, a, true, uv) < dice)
         return false;
      t = n;
      return true;
   }
   vec3 e2 = texelFetch(thingTex, i * 6 + 2).xyz;
   vec3 p = cross(d, e2);
   float det = dot(b.xyz, p);
   if (abs(det) < 1e-12)
      return false;
   vec3 s = (o - a.xyz) / det;
   float u = dot(s, p);
   vec3 q = cross(s, b.xyz);
   float v = dot(d, q), n = dot(e2, q);
   if (u < 0.0 || v < 0.0 || u + v > 1.0 || n <= tMin || n >= t)
      return false;
   if (shadow && (kind & 8) != 0 && sheerAt(i, a, false, vec2(u, v)) < dice)
      return false;
   t = n;
   uv = vec2(u, v);
   return true;
}

int walk(vec3 o, vec3 d, float tMin, inout float t, out vec2 uv, bool shadow)
{
   int found = -1;
   uv = vec2(0.0);
   if (nodeCount == 0)
      return found;
   vec3 inv = 1.0 / mix(d, vec3(1e-9), lessThan(abs(d), vec3(1e-9)));
   int later[40];
   float laterT[40];
   int sp = 0, node = 0;
   if (boxEntry(0, o, inv, t) >= FAR)
      return found;
   for (int guard = 0; guard < 2048; guard++)
   {
      int first = int(texelFetch(nodeTex, node * 2).w), count = int(texelFetch(nodeTex, node * 2 + 1).w);
      if (count > 0)
      {
         for (int i = first; i < first + count; i++)
            if (meets(i, o, d, tMin, t, uv, shadow))
            {
               found = i;
               if (shadow)
                  return found;
            }
      }
      else
      {
         float a = boxEntry(first, o, inv, t), b = boxEntry(first + 1, o, inv, t);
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
#endif

bool blocked(vec3 o, vec3 d, float dist)
{
   vec2 uv;
   float t = dist;
#ifdef LAND
#ifndef HARDWARE
   if (landWalk(o, d, t) != 0)
      return true;
#endif
#endif
   if (groundMat >= 0 && d.z < 0.0 && o.z > 0.0 && -o.z / d.z < dist)
      return true;
#ifdef LAND
   landToo = landShape.w > 0.0;
#endif
   bool met = walk(o, d, 0.0, t, uv, true) >= 0;
   landToo = false;
#ifdef HARDWARE
   if (!met && sheerThere != 0)
   {
      float from = 0.0;
      sheerOnly = true;
      for (int k = 0; k < 6 && !met; k++)
      {
         t = dist;
         int i = walk(o, d, from, t, uv, false);
         if (i < 0)
            break;
         vec4 a = texelFetch(thingTex, i * 6);
         met = sheerAt(i, a, (int(texelFetch(thingTex, i * 6 + 1).w) & 1) == 1, uv) >= dice;
         from = t + 0.001 + t * 2e-6;
      }
      sheerOnly = false;
   }
#endif
   return met;
}

// Can rain and snow fall here? first: the camera sees it, at distance t
bool underSky(vec3 P, bool first, float t)
{
   vec2 uv;
   float up = FAR;
#ifdef LAND
   // over a whole landscape only what is close is worth another ray, and the ground is never above
   if (landShape.w > 0.0 && (!first || t > 150.0))
      return true;
   if (landShape.w > 0.0)
      up = 30.0;
#endif
   dice = 2.0;                      // all of it lets snow by, as glass does
   return walk(P, vec3(0.0, 0.0, 1.0), 0.0, up, uv, true) < 0;
}

//--- What is there -------------------------------------------------------------
struct Surface
{
   vec3 P, N, Ng;       // where, the normal, the flat one: both toward the ray
   bool inside;         // seen from behind
   vec3 color, glow;
   float rough, metal, glass;
   float alpha, shade;  // how much of it is there, and how much of the light around gets to it
   int lamp;            // which lamp, or -1
};

// A corner's own colour, 1 + three bytes in one number
vec3 unpackColor(float w)
{
   uint c = uint(max(w - 1.0, 0.0));
   return vec3(c & 255u, (c >> 8) & 255u, (c >> 16) & 255u) / 255.0;
}

// How far what the camera sees has moved since the last frame
vec3 hasMoved;
bool isMover;      // it's part of something which can
bool guided;       // what the camera sees is already known, though the ray went on through it

// from: how far along the ray it begins
bool closest(vec3 o, vec3 d, float from, bool first, out float t, out Surface s)
{
   vec2 uv;
   t = FAR;
#ifdef LAND
#ifdef HARDWARE
   landToo = landShape.w > 0.0;
#else
   int land = landWalk(o, d, t);
#endif
#endif
   int i = walk(o, d, from, t, uv, false);
#ifdef LAND
#ifdef HARDWARE
   int land = landToo ? landFound : 0;
   if (landToo && landSea(o, d, t))
   {
      land = 5;
      i = -1;
   }
   landToo = false;
#endif
#endif
   int m;
   bool ground = false;
   float hue = 0.0;          // a tree's own, 1 to 2
   vec3 painted = vec3(-1.0);
   s.lamp = -1;
   s.alpha = s.shade = 1.0;
   if (first && !guided)
   {
      hasMoved = vec3(0.0);
      isMover = false;
   }
#ifdef LAND
   if (i < 0 && land != 0)
   {
      vec3 look;
      landSurface(o, d, t, land, first, s.P, s.N, s.Ng, look, s.rough);
      s.color = toLinear(look);
      s.glow = vec3(0.0);
      s.metal = s.glass = 0.0;
      s.inside = false;
      return true;
   }
#endif
   if (groundMat >= 0 && d.z < 0.0 && o.z > 0.0 && -o.z / d.z < t)
   {
      t = -o.z / d.z;
      i = 0;
      ground = true;
      m = groundMat;
      s.P = vec3((o + d * t).xy, 0.0);
      s.Ng = s.N = vec3(0.0, 0.0, 1.0);
      s.inside = false;
   }
   else if (i < 0)
      return false;
   else
   {
      vec4 a = texelFetch(thingTex, i * 6), b = texelFetch(thingTex, i * 6 + 1), c = texelFetch(thingTex, i * 6 + 2);
      m = int(a.w);
      s.P = o + d * t;
      if ((int(b.w) & 1) == 1)
      {
         s.Ng = s.N = normalize(s.P - a.xyz);
         s.P = a.xyz + s.N * b.x;
         s.lamp = int(b.y);
         hue = texelFetch(thingTex, i * 6 + 2).x;
      }
      else
      {
         s.Ng = normalize(cross(b.xyz, c.xyz));
         s.P = a.xyz + b.xyz * uv.x + c.xyz * uv.y;
         s.N = s.Ng;
         if (c.w > 0.0)
         {
            vec4 n0 = texelFetch(thingTex, i * 6 + 3), n1 = texelFetch(thingTex, i * 6 + 4), n2 = texelFetch(thingTex, i * 6 + 5);
            if (c.w != 2.0)
               s.N = normalize(n0.xyz * (1.0 - uv.x - uv.y) + n1.xyz * uv.x + n2.xyz * uv.y);
            if (c.w < 1.5 && n0.w > 0.0)
               painted = unpackColor(n0.w) * (1.0 - uv.x - uv.y) + unpackColor(n1.w) * uv.x + unpackColor(n2.w) * uv.y;
         }
         if (first && !guided && sceneMoves != 0 && (int(b.w) & 4) != 0)
         {
            vec3 a0 = texelFetch(beforeTex, i * 3).xyz;
            isMover = true;
            hasMoved = s.P - (a0 + texelFetch(beforeTex, i * 3 + 1).xyz * uv.x + texelFetch(beforeTex, i * 3 + 2).xyz * uv.y);
         }
      }
      s.inside = dot(s.Ng, d) > 0.0;
      if (s.inside) s.Ng = -s.Ng;
      if (dot(s.N, s.Ng) < 0.0) s.N = -s.N;
   }

   m *= 7;
   vec4 m0 = texelFetch(matTex, m), m1 = texelFetch(matTex, m + 1);
   vec4 m2 = texelFetch(matTex, m + 2), m3 = texelFetch(matTex, m + 3);
   vec3 c = painted.x >= 0.0 ? painted * m0.rgb : m0.rgb;
   s.rough = m0.w;
   s.glow = m1.rgb * m3.w;
   s.metal = m1.w;
   s.glass = m3.x;
   if (m2.w > 0.0)
   {
      // a checkerboard, melting into its mean where the squares get smaller than a pixel
      vec3 q = (s.P + s.Ng * 0.01) / m2.w;
      ivec3 k = ivec3(floor(q));
      float fine = first ? t * camRight.w / passSize.x / (m2.w * max(dot(s.Ng, -d), 0.02)) : 0.2;
      float two = float((k.x + k.y + k.z) & 1);
      c = mix(c, m2.rgb, mix(two, 0.5, clamp(fine * 3.0 - 0.5, 0.0, 1.0)));
   }
   if (m3.z > 0.0)
   {
      vec4 m4 = texelFetch(matTex, m + 4), m5 = texelFetch(matTex, m + 5), m6 = texelFetch(matTex, m + 6);
      vec2 at = s.P.xy;
      vec3 right = vec3(1.0, 0.0, 0.0), top = vec3(0.0, 1.0, 0.0);
      float alpha = 1.0;
      if (dot(m5, vec4(1.0)) + m6.x > 0.0 && (ground || placeOn(i, uv, s.P, m6.z, at, right, top)))
      {
         // the farther away, the smaller the copy of the picture that's read
         float wide = first ? t * camRight.w * 2.0 / passSize.x / sqrt(max(abs(dot(s.Ng, d)), 0.02)) : 0.004 + t * 0.01;
         float blur = max(log2(wide / m6.z * PICTURE) - 0.4, 0.0);
         at = vec2(at.x, -at.y) / m6.z;
         if (m5.x > 0.0)
         {
            vec4 p = pictureAt(m5.x, at, blur);
            c *= p.rgb;
            alpha = p.a;
         }
         if (m5.y > 0.0)
         {
            vec3 n = pictureAt(m5.y, at, blur).xyz * 2.0 - 1.0;
            s.N = normalize((right * n.x + top * n.y) * m4.w + s.N * max(n.z, 0.05));
         }
         if (m5.z > 0.0)
         {
            vec4 p = pictureAt(m5.z, at, blur);
            s.rough *= p.g;
            s.metal *= p.b;
         }
         if (m5.w > 0.0)
            s.shade = 1.0 + m6.y * (pictureAt(m5.w, at, blur).r - 1.0);
         if (m6.x > 0.0)
            s.glow *= toLinear(pictureAt(m6.x, at, blur).rgb);
      }
      s.alpha = alphaOf(m4, alpha);
   }
#ifdef LAND
   vec4 cover = snowCover;
   float open = 0.0;
   if (landShape.w > 0.0)
   {
      vec4 lies = landCover(s.P.xy);
      open = lies.y;
      cover = vec4(open, 0.0, min(lies.z, 1.0) * (1.0 - smoothstep(0.0, 0.2, open)), 0.0);
   }
   if (m3.y > 0.5 && hue > 0.0)
      c = landLeaves(c, season, hue - 1.0);
   else
#else
   vec4 cover = snowCover;
#endif
   if (m3.y > 0.0)
      c = seasonTint(c, season, s.P, m3.y);

   // Snow and wet, on what the sky can reach
   if (s.glass <= 0.0 && s.lamp < 0 && (cover.x > 0.0 || cover.z > 0.0) && s.Ng.z > 0.2 && underSky(s.P + s.Ng * 0.01, first, t))
   {
      float wet = cover.z * smoothstep(0.2, 0.9, s.Ng.z);
      // puddles where the ground would dip
      float dip = sin(s.P.x * 0.9 + sin(s.P.y * 0.7) * 1.7) * sin(s.P.y * 1.1 - s.P.x * 0.4) + 0.4 * sin(s.P.x * 3.1 + s.P.y * 2.3);
      float puddle = wet * smoothstep(0.25, 0.6, dip - 1.0 + wet) * smoothstep(0.97, 0.995, s.Ng.z);
      c = mix(c, c * 0.72, wet * (1.0 - s.metal));
      s.rough = mix(mix(s.rough, min(s.rough, 0.35), wet * 0.8), 0.02, puddle);
      s.N = normalize(mix(s.N, s.Ng, puddle));
#ifdef LAND
      float snow = landShape.w > 0.0 ? landThingSnow(s.P, s.Ng.z, open) : materialSnow(vec4(s.P, s.Ng.z), cover);
#else
      float snow = materialSnow(vec4(s.P, s.Ng.z), cover);
#endif
      vec4 white = vec4(0.86, 0.88, 0.92, 0.55);
      c = mix(c, white.rgb, snow);
      s.rough = mix(s.rough, white.a, snow);
      s.metal *= 1.0 - snow;
   }
   s.color = toLinear(c);
   return true;
}

//--- How surfaces turn light ---------------------------------------------------
// The usual microfacet model: GGX, Smith's shadowing and Schlick's Fresnel
float ggx(float nh, float a)
{
   float k = nh * nh * (a * a - 1.0) + 1.0;
   return a * a / (PI * k * k);
}
float smith(float nv, float nl, float a)
{
   float a2 = a * a;
   return 0.5 / max(nl * sqrt(nv * nv * (1.0 - a2) + a2) + nv * sqrt(nl * nl * (1.0 - a2) + a2), 1e-6);
}
vec3 fresnel(vec3 f0, float c) { return f0 + (1.0 - f0) * pow(1.0 - c, 5.0); }

void sides(vec3 n, out vec3 t, out vec3 b)
{
   t = normalize(abs(n.z) < 0.9 ? cross(vec3(0.0, 0.0, 1.0), n) : cross(vec3(1.0, 0.0, 0.0), n));
   b = cross(n, t);
}

struct Lobe { float a, pSpec; vec3 f0; };
Lobe lobeOf(Surface s)
{
   Lobe l;
   float r = s.rough * 0.92 + 0.04;
   l.a = r * r;
   l.f0 = mix(vec3(0.04), s.color, s.metal);
   l.pSpec = clamp(mix(0.15, 0.9, s.metal) + (1.0 - r) * 0.3, 0.1, 0.95);
   return l;
}

// How much of the light from L goes to V (times its cosine), and how likely a bounce goes that way
vec3 turn(Surface s, Lobe l, vec3 V, vec3 L, out float pdf)
{
   vec3 H = normalize(V + L);
   float nl = dot(s.N, L), nv = clamp(dot(s.N, V), 1e-3, 1.0);
   pdf = 0.0;
   if (nl <= 0.0 || dot(s.Ng, L) <= 0.0)
      return vec3(0.0);
   float nh = clamp(dot(s.N, H), 0.0, 1.0), hv = clamp(dot(H, V), 1e-4, 1.0);
   float d = ggx(nh, l.a);
   vec3 F = fresnel(l.f0, hv);
   pdf = (1.0 - l.pSpec) * nl / PI + l.pSpec * d * nh / (4.0 * hv);
   return (s.color * (1.0 - s.metal) * (1.0 - F) / PI + F * (d * smith(nv, nl, l.a))) * nl;
}

float luminance(vec3 c) { return dot(c, vec3(0.2126, 0.7152, 0.0722)); }
vec3 clampLight(vec3 c, int bounce)
{
   float l = luminance(c);
   return bounce == 0 || clampAt <= 0.0 || l <= clampAt ? c : c * (clampAt / l);
}

// A direction in a cone round c
vec3 inCone(vec3 c, float cosMax, float u1, float u2)
{
   vec3 t, b;
   sides(c, t, b);
   float ct = 1.0 - u1 * (1.0 - cosMax), st = sqrt(max(1.0 - ct * ct, 0.0)), phi = 2.0 * PI * u2;
   return normalize(c * ct + t * (st * cos(phi)) + b * (st * sin(phi)));
}

// 1 - the cosine of the cone a ball fills
float ballCone(vec4 lamp, vec3 P)
{
   vec3 to = lamp.xyz - P;
   float s2 = clamp(lamp.w * lamp.w / dot(to, to), 0.0, 0.9999);
   return s2 / (1.0 + sqrt(1.0 - s2));
}

vec3 directLight(Surface s, Lobe l, vec3 V, int dim)
{
   vec3 sum = vec3(0.0);
   float pdf;
   vec3 from = s.P + s.Ng * (0.002 + 2e-6 * length(s.P - camEye.xyz) + 1e-6 * length(s.P));
   if (lightDir.w > 0.0)
   {
      // a place in the sun's disc, wider for softer shadows as the sky closes in
      vec3 L = inCone(lightDir.xyz, mix(0.99996, 0.985, wx.x), rnd(dim), rnd(dim + 1));
      vec3 f = turn(s, l, V, L, pdf) * PI * phSunLight() * lightDir.w;
      if (cloudsOn != 0)
         f *= cloudShadowAt(s.P);
      dice = rnd(1000 + dim);
      if (max(f.x, max(f.y, f.z)) > 1e-5 && !blocked(from, L, FAR))
         sum += f;
   }
   if (lampCount > 0)
   {
      // One of the lamps, by chance. A bounce may find it too: both are weighed by how likely each was.
      int i = min(int(rnd(dim + 2) * float(lampCount)), lampCount - 1);
      vec3 to = lamps[i].xyz - s.P;
      if (dot(to, to) > lamps[i].w * lamps[i].w * 1.001)
      {
         float cone = ballCone(lamps[i], s.P);
         vec3 L = inCone(normalize(to), 1.0 - cone, rnd(dim + 3), rnd(dim + 4));
         vec3 f = turn(s, l, V, L, pdf);
         float here = 1.0 / (2.0 * PI * max(cone, 1e-7) * float(lampCount));
         if (max(f.x, max(f.y, f.z)) > 0.0)
         {
            // where the ray meets the ball
            float h = dot(to, L), d = h - sqrt(max(lamps[i].w * lamps[i].w - (dot(to, to) - h * h), 0.0));
            // Path tracing finds the way through glass by itself, so it mustn't count here, too
            glassBlocks = traceMode == 2;
            dice = rnd(1001 + dim);
            if (!blocked(from, L, d - 0.01))
               sum += f * lampColors[i].rgb / here * (traceMode == 2 ? here / (here + pdf) : 1.0);
            glassBlocks = false;
         }
      }
   }
   return sum;
}

//--- One path ------------------------------------------------------------------
// albedo.a: how much the first thing glows, which the denoiser keeps apart
vec3 path(vec3 o, vec3 d, out vec4 guide, out vec4 albedo)
{
   vec3 thr = vec3(1.0), rad = vec3(0.0);
   float pdf = -1.0;           // how likely the last bounce was; -1: a mirror or glass, or the camera
   float from = 0.0;           // how far this ray has already gone, through what it can be seen through
   bool first = true;          // the camera sees straight what comes next
   int diffuse = 0;
   guide = vec4(0.0, 0.0, 0.0, -1.0);
   albedo = vec4(1.0, 1.0, 1.0, 0.0);
   int solid = 0;
   guided = false;
   for (int bounce = 0; bounce <= maxBounces + 6; bounce++)
   {
      float t;
      Surface s;
      int dim = 2 + bounce * 10, later = first ? 0 : 1;
      if (!closest(o, d, from, first, t, s))
      {
         vec3 sky = phSky(d, pdf < 0.0 && solid == 0);
         if (guided && cloudsOn != 0)
         {
            vec4 c = cloudSkyAt(d);
            sky = sky * c.a + c.rgb;
         }
         rad += clampLight(thr * sky, later);
         break;
      }
      bool through = s.alpha < 1.0 && rnd(dim + 9) >= s.alpha;
      if (!guided && (!through || s.alpha > 0.0))
      {
         guided = true;
         guide = vec4(s.N, t);
         albedo.a = log2(1.0 + luminance(s.lamp >= 0 ? lampColors[s.lamp].rgb : s.glow));
      }
      if (through)
      {
         from = t + 0.001 + t * 2e-6;
         continue;
      }
      vec3 V = -d;

      // What glows. A lamp was already lit from the last place, by its share.
      if (s.lamp >= 0)
      {
         float w = 1.0;
         if (pdf >= 0.0)
         {
            float other = 1.0 / (2.0 * PI * max(ballCone(lamps[s.lamp], o), 1e-7) * float(lampCount));
            w = traceMode == 2 ? pdf / (pdf + other) : 0.0;
         }
         else if (traceMode == 1 && solid > 0)
            w = 0.0;
         rad += clampLight(thr * lampColors[s.lamp].rgb * w, later);
         break;
      }
      rad += clampLight(thr * s.glow, later);

      float eps = 0.002 + t * 2e-6 + 1e-6 * length(s.P);
      if (s.glass > 0.0)
      {
         // Glass: a mirror or straight through, bent, by chance as Fresnel has it
         float eta = s.inside ? s.glass : 1.0 / s.glass;
         float c = clamp(dot(V, s.N), 0.0, 1.0);
         float r0 = (s.glass - 1.0) / (s.glass + 1.0);
         r0 *= r0;
         vec3 R = refract(d, s.N, eta);
         bool total = dot(R, R) < 1e-6;
         float ct = s.inside && !total ? abs(dot(R, s.N)) : c;
         float F = total ? 1.0 : r0 + (1.0 - r0) * pow(1.0 - ct, 5.0);
         if (s.inside)
            thr *= exp(-(1.0 - s.color) * t * 1.5);      // coloured glass, darker the thicker
         if (rnd(dim) < F)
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
         from = 0.0;
         first = false;
         continue;
      }

      Lobe l = lobeOf(s);
      if (first)
         albedo.rgb = mix(s.color, l.f0, s.metal);
      rad += clampLight(thr * directLight(s, l, V, dim + 4), later);
      if (solid++ >= maxBounces)
      {
         // Ray tracing stops here: the rest of the light is the sky's mean, as if some of it were in the way
         if (traceMode == 1)
         {
            vec3 mirrored = SKY_VIEW(atmoSkyViewUV(reflect(d, s.N))).rgb;
            rad += clampLight(thr * s.shade * mix(s.color * phSkyLight() * (0.3 + 0.3 * s.N.z), l.f0 * mirrored * 0.7, s.metal), later);
         }
         break;
      }

      // Where it goes on to: the shiny lobe or the dull one
      vec3 tx, ty, L;
      sides(s.N, tx, ty);
      float u1 = rnd(dim + 1), phi = 2.0 * PI * rnd(dim + 2);
      if (rnd(dim) < l.pSpec)
      {
         float ct = sqrt((1.0 - u1) / (1.0 + (l.a * l.a - 1.0) * u1)), st = sqrt(max(1.0 - ct * ct, 0.0));
         L = reflect(d, normalize(tx * (st * cos(phi)) + ty * (st * sin(phi)) + s.N * ct));
      }
      else
         L = normalize(tx * (sqrt(u1) * cos(phi)) + ty * (sqrt(u1) * sin(phi)) + s.N * sqrt(1.0 - u1));
      vec3 f = turn(s, l, V, L, pdf);
      if (pdf <= 1e-6)
         break;
      thr *= f / pdf * s.shade;
      if (solid > 2)
      {
         // Dim paths end early by chance, and the rest weigh more
         float q = clamp(max(thr.x, max(thr.y, thr.z)), 0.05, 0.95);
         if (rnd(dim + 3) > q)
            break;
         thr /= q;
      }
      o = s.P + s.Ng * eps;
      d = L;
      from = 0.0;
      first = false;
   }
   if (!(luminance(rad) >= 0.0 && luminance(rad) < 1e6))
      rad = vec3(0.0);          // one broken number would stay in the average for good
   return rad;
}

void main()
{
   cloudLight();
   ivec2 at = ivec2(gl_FragCoord.xy);
   rPixel = phMix2(uint(at.x), uint(at.y));
   hasMoved = vec3(0.0);
   isMover = false;
   vec3 light = vec3(0.0);
   vec4 albedo = vec4(0.0);
   vec4 guide = vec4(0.0);
   for (int i = 0; i < samplesPerFrame; i++)
   {
      rSample = uint(frameIndex * samplesPerFrame + i);
      vec4 g;
      vec4 a;
      vec3 kept = hasMoved;
      bool keptMover = isMover;
      light += path(camEye.xyz, phRay((vec2(at) + vec2(rnd(0), rnd(1))) / passSize), g, a);
      albedo += a;
      if (i == 0)
         guide = g;
      else
      {
         hasMoved = kept;
         isMover = keptMover;
      }
   }
   light /= float(samplesPerFrame);
   albedo /= float(samplesPerFrame);

   // What this pixel gathered before
   vec4 old = vec4(0.0);
   vec4 oldAlbedo = vec4(0.0);
   if (historyCap > 0.0)
   {
      // If only birds and the like move (2), all goes on gathering but where one of them is, or was
      if (cameraStill != 0 && (sceneMoves == 0 || (sceneMoves == 2 && !isMover && fract(texelFetch(oldAccumTex, at, 0).w) < 0.1)))
      {
         old = texelFetch(oldAccumTex, at, 0);
         oldAlbedo = texelFetch(oldAlbedoTex, at, 0);
         if (old.w > 0.0)
            guide = texelFetch(oldGuideTex, at, 0);
      }
      else if (guide.w > 0.0)
      {
         // Where the camera saw this place in the last frame, if it did
         vec3 P = camEye.xyz + phRay((vec2(at) + 0.5) / passSize) * guide.w - hasMoved;
         vec2 uv;
         if (phPrevUV(P, uv))
         {
            float far = distance(P, oldEye.xyz), sum = 0.0;
            vec2 p = uv * passSize - 0.5, f = fract(p);
            for (int i = 0; i < 4; i++)
            {
               ivec2 c = ivec2(i & 1, i >> 1), q = clamp(ivec2(floor(p)) + c, ivec2(0), ivec2(passSize) - 1);
               vec4 g = texelFetch(oldGuideTex, q, 0);
               float w = (c.x == 1 ? f.x : 1.0 - f.x) * (c.y == 1 ? f.y : 1.0 - f.y);
               if (g.w < 0.0 || abs(g.w - far) > 0.02 * far + 0.02 || dot(g.xyz, guide.xyz) < 0.8)
                  continue;
               // An arm is too near to the body to tell them apart by distance, but not by colour
               vec4 was = texelFetch(oldAlbedoTex, q, 0);
               if (isMover && dot(abs(was.rgb - albedo.rgb), vec3(1.0)) > 0.25)
                  continue;
               old += texelFetch(oldAccumTex, q, 0) * w;
               oldAlbedo += was * w;
               sum += w;
            }
            if (sum > 0.05) { old /= sum; old.w += 0.01; oldAlbedo /= sum; }
            else old = vec4(0.0);
         }
      }
   }
   float n = min(floor(old.w), historyCap), now = float(samplesPerFrame);
   outAccum = vec4((old.rgb * n + light * now) / (n + now), n + now + (isMover ? 0.25 : 0.0));
   outAlbedo = (oldAlbedo * n + albedo * now) / (n + now);
   outGuide = guide;
}
