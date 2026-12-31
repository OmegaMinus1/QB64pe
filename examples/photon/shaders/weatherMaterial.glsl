//-----------------------------------------------------------------------------
// Copyright (c) 2026 Matthew A Motsinger
//
// Permission is hereby granted, free of charge, to any person obtaining a copy
// of this software and associated documentation files (the "Software"), to
// deal in the Software without restriction, including without limitation the
// rights to use, copy, modify, merge, publish, distribute, sublicense, and/or
// sell copies of the Software, and to permit persons to whom the Software is
// furnished to do so, subject to the following conditions:
//
// The above copyright notice and this permission notice shall be included in
// all copies or substantial portions of the Software.
//
// THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
// IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
// FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
// AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
// LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING
// FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS
// IN THE SOFTWARE.
//-----------------------------------------------------------------------------
// From TorquePhoton 3da6681e2, Templates/BaseGame/game/core/rendering/shaders/weatherMaterial.hlsl.
// photon.bm joins the files, so the #include lines are gone.

// The weather on materials (WeatherState), onto the deferred pass's targets: albedo (gamma, as the material wrote
// it) and the material info (r flags, g ao, b roughness, a metalness). RT/rtScene.hlsl rtWeatherSurface traces the
// same, with the same numbers.
//  - seasonTint (MFT_SeasonTint): the season's colours on what is green. season: x spring, y autumn, z winter
//    (each 0 .. 1; summer is none of them), w 1 while a WeatherState drives it.
//  - materialSnow and applyMaterialSnow (MFT_SnowCover): snow lying on what faces up, over the terrain's snow line
//    (terrain/snowCover.hlsl), with a ragged edge. cover: x how much lies (0 .. 1), y the snow line (world z, m).
// p: the world position (m), w the vertex normal's world z. red: 0 .. 1, how far autumn turns it red in patches
// (leaves; grass only goes gold).

#ifndef _WEATHER_MATERIAL_HLSL_
#define _WEATHER_MATERIAL_HLSL_

// Patches tens of metres across, -1 .. 1
float wxPatches(float2 p)
{
   return sin(p.x * 0.045 + sin(p.y * 0.031) * 2.0) * sin(p.y * 0.052 - p.x * 0.017);
}

float3 seasonTint(float3 c, float4 season, float3 p, float red)
{
   if (season.w <= 0.0)
      return c;
   // How leafy: green standing over red and blue (bark, rock, sand, dry grass and flowers keep theirs)
   float leafy = smoothstep(0.0, 0.06, c.g - max(c.r, c.b));
   float lum = dot(c, float3(0.299, 0.587, 0.114));
   float v = wxPatches(p.xy) * 0.5 + 0.5;
   // Each a hue at the same lightness: fresh yellow green, orange gold or orange red, brown or grey
   float3 spring = lum * float3(0.62, 1.32, 0.38) * 1.1;
   float3 autumn = lum * lerp(float3(1.62, 0.84, 0.2), float3(2.3, 0.52, 0.14), smoothstep(0.35, 0.75, v) * red);
   float3 winter = lum * lerp(float3(1.24, 0.95, 0.7), float3(1.0, 1.0, 1.0), v) * 0.8;
   float3 t = c;
   t = lerp(t, spring, season.x * 0.55);
   t = lerp(t, autumn, season.y * 0.95);
   t = lerp(t, winter, season.z * 0.8);
   return lerp(c, saturate(t), leafy);
}

float materialSnow(float4 p, float4 cover)
{
   if (cover.x <= 0.0)
      return 0.0;
   // The terrain's ragged snow line, and a ragged edge a few tens of cm across on the slopes
   float r = sin(p.x * 0.021 + sin(p.y * 0.013) * 2.0) * sin(p.y * 0.019 - p.x * 0.007) * 6.0
                 + sin(p.x * 0.17 + p.y * 0.11) * 1.2;
   float high = smoothstep(cover.y - 2.0, cover.y + 2.0, p.z + r);
   float edge = (sin(p.x * 2.3 + sin(p.y * 1.7) * 1.5) * sin(p.y * 2.1 - p.z * 1.3)
                    + sin(p.x * 7.1 + p.y * 5.3 + p.z * 3.7) * 0.35) * 0.09;
   return cover.x * high * smoothstep(0.42, 0.72, p.w + edge);
}

// Two random numbers for a cell. (Not TorquePhoton's, whose formula was published by others.)
float2 wxHash2(float2 g)
{
   int2 c = int2(g);
   return float2(phCell(c, 41u), phCell(c, 42u));
}

// Sea ice (WeatherState seaIce). ice: x how much of the sea has frozen (0 .. 1), y snow lying on it (0 .. 1).
// p: world xy (m); depth: the water's depth under that point (m). Shallow water freezes first, so the ice grows
// out from the shore, its edge broken into floes (cells about 7 m across, each freezing at its own depth).
// Gives x how much ice (0 .. 1, soft over a few cm at the edge), y a crack between floes (0 .. 1), z the floe's
// own shade (0 .. 1).
float4 seaIceAt(float2 p, float depth, float4 ice)
{
   if (ice.x <= 0.0)
      return float4(0.0, 0.0, 0.0, 0.0);
   // Warped, so the cracks wander rather than run straight between cells
   float2 q = p + float2(sin(p.y * 0.23 + sin(p.x * 0.11) * 2.0), sin(p.x * 0.19 - sin(p.y * 0.13) * 2.0)) * 2.2;
   // Floes about 9 m across: f1 the nearest cell's centre, f2 the next; small cracks within them, 3 m
   float f1 = 8.0, f2 = 8.0, id = 0.0, idB = 0.0;
   float2 c = q / 9.0;
   float2 ci = floor(c);
   for (int y = -1; y <= 1; y++)
      for (int x = -1; x <= 1; x++)
      {
         float2 g = ci + float2(x, y);
         float2 h = wxHash2(g);
         float d = distance(c, g + 0.1 + 0.8 * h);
         if (d < f1) { f2 = f1; f1 = d; idB = id; id = h.x; }
         else if (d < f2) { f2 = d; idB = h.x; }
      }
   float s1 = 8.0, s2 = 8.0;
   float2 cs = q / 3.0;
   float2 csi = floor(cs);
   for (int y2 = -1; y2 <= 1; y2++)
      for (int x2 = -1; x2 <= 1; x2++)
      {
         float2 g = csi + float2(x2, y2);
         float d = distance(cs, g + 0.1 + 0.8 * wxHash2(g + 17.0));
         if (d < s1) { s2 = s1; s1 = d; }
         else if (d < s2) s2 = d;
      }
   // How far out it has frozen: the depth over (depth + 4 m), 0 at the shore and nearing 1 far out; each floe
   // freezes a little sooner or later than the next, and the patches move the line in and out.
   float u = depth / (depth + 4.0);
   float reach = ice.x * 1.3 - 0.15 + (id - 0.5) * 0.3 + wxPatches(p) * 0.05;
   float cover = smoothstep(0.0, 0.015, reach - u);
   // The cracks: between floes each its own width and depth (some refrozen, faint), the small ones fainter still
   float pairK = frac((id + idB) * 7.31);
   float big = (1.0 - smoothstep(0.0, 0.02 + 0.04 * pairK, f2 - f1)) * (0.35 + 0.65 * pairK);
   float small = (1.0 - smoothstep(0.0, 0.025, s2 - s1)) * 0.3 * smoothstep(0.3, 0.7, frac(id * 13.7 + s1));
   // The floe's own shade, mottled within
   float mottle = sin(p.x * 0.9 + sin(p.y * 0.7) * 1.5) * sin(p.y * 1.1 - p.x * 0.35) * 0.18
                      + sin(p.x * 3.1 + p.y * 2.3) * 0.06;
   // Where the ice broke up round them (w): a band some 0.7 m either side of the big cracks, less round the small
   float zone = max((1.0 - smoothstep(0.0, 0.07 + 0.05 * pairK, f2 - f1)) * (0.45 + 0.55 * pairK),
                          (1.0 - smoothstep(0.0, 0.12, s2 - s1)) * 0.5 * smoothstep(0.3, 0.7, frac(id * 13.7 + s1)));
   return float4(cover, saturate(max(big, small)), saturate(id * 0.75 + 0.12 + mottle), zone);
}

// The ice's colour (sRGB): blue-white, each floe its own shade, dark along the cracks, white under snow.
float3 seaIceColour(float3 at, float4 ice)
{
   float3 c = lerp(float3(0.44, 0.57, 0.66), float3(0.62, 0.72, 0.79), at.z);
   c *= 1.0 - at.y * 0.6;
   return lerp(c, float3(0.93, 0.95, 0.98), saturate(ice.y) * (1.0 - at.y * 0.7));
}

#endif
