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
// From TorquePhoton 3da6681e2, Templates/BaseGame/game/core/postFX/scripts/Clouds/cloudsCommon.hlsl.
// photon.bm joins the files, so the #include lines are gone.

// The clouds themselves, for VolumetricClouds' passes (cloudsP.hlsl and
// gl/cloudsP.glsl include it; it's written to read as both).
//
// The layer is a shell between two heights over a world of radius
// cloudLayer.z, centred below the camera, so it curves down to the horizon.
// Its density at a point: where the weather map (R) says clouds gather,
// with the sky's coverage; a height profile from flat layers to tall heaps
// (the weather map's G and the cloud type); the shape noise (Perlin-Worley
// eroded by its Worley octaves), and at the edges the detail noise wears
// wisps away. Each noise drifts with the wind, the tops sheared downwind.
//
// Light: the sun, through the cloud toward it (a few steps, longer as they
// go), with three octaves of scattering (each through less of the cloud,
// less sharply forward, the way light that's scattered many times gets
// further), a two-lobed phase (forward for the silver lining, a little
// back), darker edges facing the sun (the "powder" effect), and the sky's
// light, bluer at the bases.
//
// The includer defines CLOUD_SAMPLE_SHAPE(uv), CLOUD_SAMPLE_DETAIL(uv) and
// CLOUD_SAMPLE_WEATHER(uv) (float4 at mip 0).


// The noise atlases (VolumetricClouds::_makeNoise): slices of 128^3 and
// 32^3 tiling volumes, 16 and 8 across, each slice with a border.
#define CLOUD_SHAPE_N 128.0
#define CLOUD_SHAPE_COLS 16.0
#define CLOUD_SHAPE_ATLAS float2(2080.0, 1040.0)
#define CLOUD_DETAIL_N 32.0
#define CLOUD_DETAIL_COLS 8.0
#define CLOUD_DETAIL_ATLAS float2(272.0, 136.0)

float cloudRemap(float v, float lo, float hi, float newLo, float newHi)
{
   return newLo + (v - lo) / max(hi - lo, 1e-4) * (newHi - newLo);
}

// The atlas position of @a xy (0-1) in slice @a slice.
float2 cloudSliceUV(float2 xy, float slice, float n, float cols, float2 atlas)
{
   float tile = n + 2.0;
   float row = floor(slice / cols);
   float col = slice - row * cols;
   return (float2(col, row) * tile + 1.0 + xy * n) / atlas;
}

// The noise and all that reads it, for the passes that have the noise
// (not the temporal pass).
#ifdef CLOUD_SAMPLE_SHAPE
float4 cloudShapeNoise(float3 p)
{
   p = frac(p);
   float z = p.z * CLOUD_SHAPE_N - 0.5;
   float s0 = floor(z);
   float f = z - s0;
   float sa = s0 < 0.0 ? CLOUD_SHAPE_N - 1.0 : s0;
   float sb = s0 + 1.0 >= CLOUD_SHAPE_N ? 0.0 : s0 + 1.0;
   float4 a = CLOUD_SAMPLE_SHAPE(cloudSliceUV(p.xy, sa, CLOUD_SHAPE_N, CLOUD_SHAPE_COLS, CLOUD_SHAPE_ATLAS));
   float4 b = CLOUD_SAMPLE_SHAPE(cloudSliceUV(p.xy, sb, CLOUD_SHAPE_N, CLOUD_SHAPE_COLS, CLOUD_SHAPE_ATLAS));
   return lerp(a, b, f);
}

float3 cloudDetailNoise(float3 p)
{
   p = frac(p);
   float z = p.z * CLOUD_DETAIL_N - 0.5;
   float s0 = floor(z);
   float f = z - s0;
   float sa = s0 < 0.0 ? CLOUD_DETAIL_N - 1.0 : s0;
   float sb = s0 + 1.0 >= CLOUD_DETAIL_N ? 0.0 : s0 + 1.0;
   float4 a = CLOUD_SAMPLE_DETAIL(cloudSliceUV(p.xy, sa, CLOUD_DETAIL_N, CLOUD_DETAIL_COLS, CLOUD_DETAIL_ATLAS));
   float4 b = CLOUD_SAMPLE_DETAIL(cloudSliceUV(p.xy, sb, CLOUD_DETAIL_N, CLOUD_DETAIL_COLS, CLOUD_DETAIL_ATLAS));
   return lerp(a, b, f).rgb;
}

#endif // CLOUD_SAMPLE_SHAPE

// The roots of the ray o + t d (d unit) with the sphere at @a c, radius @a r;
// false when it misses.
bool cloudSphere(float3 o, float3 d, float3 c, float r, out float t0, out float t1)
{
   float3 oc = o - c;
   float b = dot(oc, d);
   float h = b * b - (dot(oc, oc) - r * r);
   t0 = -1.0;
   t1 = -1.0;
   if (h < 0.0)
      return false;
   h = sqrt(h);
   t0 = -b - h;
   t1 = -b + h;
   return true;
}

// The world's centre, below @a eye.
float3 cloudCentre(float3 eye)
{
   return float3(eye.x, eye.y, -cloudLayer.z);
}

// Where the ray from @a o along @a d is in the layer: x from, y to (y <= x:
// nowhere). The first stretch only: looking down through it from above,
// what's below it is the ground's.
float2 cloudSegment(float3 o, float3 d, float3 centre)
{
   float rb = cloudLayer.z + cloudLayer.x;
   float rt = cloudLayer.z + cloudLayer.y;
   float r = length(o - centre);
   float b0, b1, t0, t1;
   bool hitBase = cloudSphere(o, d, centre, rb, b0, b1);
   bool hitTop = cloudSphere(o, d, centre, rt, t0, t1);
   if (r < rb)
      return float2(b1, t1);
   if (r < rt)
      return float2(0.0, (hitBase && b0 > 0.0) ? b0 : t1);
   if (!hitTop || t0 < 0.0)
      return float2(0.0, -1.0);
   return float2(t0, (hitBase && b0 > 0.0) ? b0 : t1);
}

#ifdef CLOUD_SAMPLE_SHAPE
// The cloud's extinction per metre at @a p, and how far up the layer it is
// (0 base .. 1 top). Without @a detail, the shapes alone (for light and
// shadows: cheaper, and soft is right there).
float cloudDensity(float3 p, float3 centre, bool detail, out float h)
{
   float rb = cloudLayer.z + cloudLayer.x;
   float above = length(p - centre) - rb;
   h = saturate(above / max(cloudLayer.y - cloudLayer.x, 1.0));

   // The drifts are subtracted: a cloud is where its noise is sampled, so taking the drift off the sample point
   // carries the clouds along it, downwind (windDirection is the way the wind blows toward).
   float4 wx = CLOUD_SAMPLE_WEATHER(p.xy * cloudShape.z - cloudWind2.xy);
   // The weather map's clouds, filling in as the coverage rises.
   float cov = saturate(wx.r + cloudCover.x * 2.0 - 1.0);
   cov = cov * cov * (3.0 - 2.0 * cov);
   if (cov <= 0.001)
      return 0.0;

   // Height: rounded bases; flat layers stop low, heaps go to the top.
   float type = saturate(lerp(cloudCover.z, wx.g, 0.5));
   float top = lerp(0.25, 1.0, type);
   float profile = saturate(h / 0.07) * (1.0 - smoothstep(top * 0.5, top, h));
   if (profile <= 0.0)
      return 0.0;

   // The shapes, sheared downwind with height.
   float2 windDir = float2(sin(cloudAmbient.w), cos(cloudAmbient.w));
   float3 sp = float3(p.xy * cloudShape.x - cloudWind.xy - windDir * (cloudWind2.w * h), above * cloudShape.x);
   float4 n = cloudShapeNoise(sp);
   float fbm = n.g * 0.625 + n.b * 0.25 + n.a * 0.125;
   float base = saturate(cloudRemap(n.r, fbm - 1.0, 1.0, 0.0, 1.0)) * profile;
   float c = saturate(cloudRemap(base, 1.0 - cov, 1.0, 0.0, 1.0)) * cov;
   if (c <= 0.0)
      return 0.0;

   if (detail)
   {
      float3 dn = cloudDetailNoise(float3(p.xy * cloudShape.y - cloudWind.zw, above * cloudShape.y));
      float dfbm = dn.r * 0.625 + dn.g * 0.25 + dn.b * 0.125;
      // Wispy low down, billowing higher.
      float wear = lerp(dfbm, 1.0 - dfbm, saturate(h * 5.0));
      c = saturate(cloudRemap(c, wear * cloudShape.w, 1.0, 0.0, 1.0));
   }
   return c * cloudCover.y;
}

float cloudHG(float cosT, float g)
{
   float g2 = g * g;
   return (1.0 - g2) / (4.0 * CLOUD_PI * pow(max(1.0 + g2 - 2.0 * g * cosT, 1e-4), 1.5));
}

// Two lobes, both sharpened by @a k (1, less for light scattered more).
float cloudPhase(float cosT, float k)
{
   float forward = 0.35 + 0.35 * cloudSunColor.w;
   return lerp(cloudHG(cosT, -0.25 * k), cloudHG(cosT, 0.8 * k), forward);
}

// The cloud's optical depth from @a p toward the sun.
float cloudLightDepth(float3 p, float3 centre)
{
   float n = cloudMarch.y;
   float reach = min((cloudLayer.y - cloudLayer.x) / max(cloudSunDir.z, 0.2), 2500.0);
   float od = 0.0;
   float prev = 0.0;
   for (int i = 0; i < 12; i++)
   {
      if (float(i) >= n)
         break;
      float s = (float(i) + 1.0) / n;
      float next = reach * s * s;
      float h;
      od += cloudDensity(p + cloudSunDir.xyz * (0.5 * (prev + next)), centre, i < 2, h) * (next - prev);
      prev = next;
   }
   return od;
}

// Sunlight scattered toward the eye at a point @a od deep toward the sun.
float cloudSunTerm(float od, float cosT)
{
   float sum = 0.0;
   float a = 1.0;   // extinction
   float b = 1.0;   // scattering
   float k = 1.0;   // the phase's sharpness
   for (int o = 0; o < 3; o++)
   {
      sum += b * cloudPhase(cosT, k) * exp(-od * a);
      a *= 0.25;
      b *= 0.5;
      k *= 0.5;
   }
   // Edges facing the sun darker: light hasn't scattered in there yet.
   float powder = lerp(1.0, 1.0 - 0.6 * exp(-od * 2.0), saturate(0.5 - 0.5 * cosT));
   // 4 pi: the phase is per steradian; cloud scatters nearly all it stops.
   return sum * powder * 4.0 * CLOUD_PI * 1.4;
}

// The clouds along the ray from @a eye along @a dir (unit), up to @a maxT
// metres, in @a steps steps starting @a jitter (0-1) of a step in. rgb the
// light they send along it, a how much of what's behind shows through.
float4 cloudMarchRay(float3 eye, float3 dir, float maxT, float steps, float jitter, bool lit)
{
   float3 centre = cloudCentre(eye);
   float2 seg = cloudSegment(eye, dir, centre);
   seg.x = max(seg.x, 0.0);
   seg.y = min(seg.y, min(maxT, cloudLayer.w));
   if (seg.y <= seg.x)
      return float4(0.0, 0.0, 0.0, 1.0);

   float dt = (seg.y - seg.x) / steps;
   float cosT = dot(dir, cloudSunDir.xyz);
   float sunUp = cloudSunDir.w;
   float fadeFrom = cloudLayer.w * 0.4;
   float T = 1.0;
   float3 L = float3(0.0, 0.0, 0.0);
   float t = seg.x + dt * jitter;
   for (int i = 0; i < 256; i++)
   {
      if (float(i) >= steps || T < 0.01)
         break;
      float3 p = eye + dir * t;
      float h;
      float d = cloudDensity(p, centre, true, h);
      if (d > 0.0)
      {
         // Far off they thin into the haze.
         d *= 1.0 - smoothstep(fadeFrom, cloudLayer.w, t);
         float3 lum = lerp(cloudAmbientLow.rgb, cloudAmbient.rgb, h);
         if (lit && sunUp > 0.0)
            lum += cloudSunColor.rgb * cloudSunTerm(cloudLightDepth(p, centre), cosT);
         // The air between: far off, the haze's colour.
         lum = lerp(lum, cloudHaze.rgb, 1.0 - exp(-t / max(cloudHaze.w, 1.0)));
         float stepT = exp(-d * dt);
         L += T * lum * (1.0 - stepT);
         T *= stepT;
      }
      t += dt;
   }
   return float4(L, T);
}

// The share of sunlight that gets down through the layer at @a p (on the
// base), the shapes alone, for the shadow map.
float cloudShadowRay(float3 p, float3 centre)
{
   float reach = min((cloudLayer.y - cloudLayer.x) / max(cloudSunDir.z, 0.1), 15000.0);
   float dt = reach / 24.0;
   float od = 0.0;
   for (int i = 0; i < 24; i++)
   {
      float h;
      od += cloudDensity(p + cloudSunDir.xyz * ((float(i) + 0.5) * dt), centre, false, h) * dt;
   }
   return lerp(1.0, exp(-od), cloudMarch.z);
}

#endif // CLOUD_SAMPLE_SHAPE

