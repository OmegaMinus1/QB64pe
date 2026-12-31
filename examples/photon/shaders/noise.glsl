// The clouds' noise, made once on the graphics card: tiling Perlin and Worley noise. The recipe (which octaves and
// how they are mixed) is TorquePhoton's (Engine/source/environment/volumetricClouds.cpp, Copyright (c) 2026
// Matthew A Motsinger), which makes it on the processor. The random numbers are this library's.
// PASS_SHAPE and PASS_DETAIL draw volumes as slices side by side, each with a border of its opposite edges.
out vec4 pixel;

uint nHash(ivec3 p, int period, uint seed)
{
   p = ((p % period) + period) % period;
   return phMix2(uint(p.x), phMix2(uint(p.y), phMix2(uint(p.z), seed)));
}

float nCorner(ivec3 i, ivec3 c, vec3 f, int period, uint seed)
{
   // a direction toward the middle of one of the 12 edges of a cube
   uint h = nHash(i + c, period, seed);
   vec3 v = f - vec3(c);
   float a = (h & 1u) == 0u ? 1.0 : -1.0;
   float b = (h & 2u) == 0u ? 1.0 : -1.0;
   uint axis = (h >> 2) % 3u;
   return axis == 0u ? a * v.x + b * v.y : axis == 1u ? a * v.y + b * v.z : a * v.z + b * v.x;
}

float perlin(vec3 p, int period, uint seed)
{
   ivec3 i = ivec3(floor(p));
   vec3 f = fract(p);
   vec3 u = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
   #define C(x, y, z) nCorner(i, ivec3(x, y, z), f, period, seed)
   return mix(mix(mix(C(0,0,0), C(1,0,0), u.x), mix(C(0,1,0), C(1,1,0), u.x), u.y),
              mix(mix(C(0,0,1), C(1,0,1), u.x), mix(C(0,1,1), C(1,1,1), u.x), u.y), u.z);
}

float perlinFbm(vec3 p, int freq, int octaves, uint seed)
{
   float sum = 0.0, amp = 1.0, norm = 0.0;
   for (int o = 0; o < octaves; o++)
   {
      int f = freq << o;
      sum += perlin(p * float(f), f, seed + uint(o) * 101u) * amp;
      norm += amp;
      amp *= 0.5;
   }
   return clamp(sum / norm * 0.75 + 0.5, 0.0, 1.0);
}

// 1 at a cell's point, falling to 0 a cell away
float worley(vec3 p, int freq, uint seed)
{
   p *= float(freq);
   ivec3 c = ivec3(floor(p));
   float best = 1e9;
   for (int z = -1; z <= 1; z++)
      for (int y = -1; y <= 1; y++)
         for (int x = -1; x <= 1; x++)
         {
            ivec3 n = c + ivec3(x, y, z);
            uint h = nHash(n, freq, seed);
            vec3 d = vec3(n) + vec3(phUnit(h), phUnit(phMix(h + 1u)), phUnit(phMix(h + 2u))) - p;
            best = min(best, dot(d, d));
         }
   return 1.0 - clamp(sqrt(best), 0.0, 1.0);
}

float worleyFbm(vec3 p, int freq, uint seed)
{
   return worley(p, freq, seed) * 0.625 + worley(p, freq * 2, seed + 1u) * 0.25 + worley(p, freq * 4, seed + 2u) * 0.125;
}

// Where in a volume of n slices, cols across, this pixel is
vec3 slicePos(int n, int cols)
{
   ivec2 at = ivec2(gl_FragCoord.xy);
   ivec2 tile = at / (n + 2);
   ivec2 in2 = (at - tile * (n + 2) - 1 + n) % n;
   return (vec3(vec2(in2), float(tile.y * cols + tile.x)) + 0.5) / float(n);
}

void main()
{
#if defined(PASS_SHAPE)
   vec3 p = slicePos(128, 16);
   float w4 = worley(p, 4, 11u), w8 = worley(p, 8, 12u), w16 = worley(p, 16, 13u), w32 = worley(p, 32, 14u), w64 = worley(p, 64, 15u);
   float f4 = w4 * 0.625 + w8 * 0.25 + w16 * 0.125;
   float f8 = w8 * 0.625 + w16 * 0.25 + w32 * 0.125;
   float f16 = w16 * 0.625 + w32 * 0.25 + w64 * 0.125;
   float pn = perlinFbm(p, 4, 4, 7u);
   pixel = vec4(clamp((pn - (f4 - 1.0)) / (1.0 - (f4 - 1.0)), 0.0, 1.0), f4, f8, f16);
#elif defined(PASS_DETAIL)
   vec3 p = slicePos(32, 8);
   pixel = vec4(worleyFbm(p, 2, 21u), worleyFbm(p, 4, 22u), worleyFbm(p, 8, 23u), 1.0);
#else
   // where clouds gather, and their kind
   vec2 uv = gl_FragCoord.xy / 512.0;
   float cover = perlinFbm(vec3(uv, 0.0), 4, 5, 31u);
   float kind = perlinFbm(vec3(uv, 0.5), 2, 3, 41u);
   pixel = vec4(clamp((cover - 0.5) * 1.6 + 0.5, 0.0, 1.0), clamp((kind - 0.5) * 2.0 + 0.5, 0.0, 1.0),
                worley(vec3(uv, 0.25), 8, 51u), 1.0);
#endif
}
