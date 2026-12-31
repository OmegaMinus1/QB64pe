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
// From TorquePhoton 3da6681e2, Templates/BaseGame/game/core/postFX/scripts/Clouds/cloudsRead.hlsl.
// photon.bm joins the files, so the #include lines are gone.

// Reading VolumetricClouds' two maps, for lighting outside the cloud passes.
// HLSL and GLSL alike (GLSL includes it after hlslCompat.glsl).
//
//  #cloudShadow  how much sunlight gets through the clouds over the ground
//                around the camera: cloudShadowAt(world position)
//  #cloudSky     the clouds seen from the camera, every direction above the
//                horizon: rgb their light, a how much of the sky behind
//                shows through: cloudSkyAt(direction)
//
// The includer defines CLOUD_SAMPLE_SHADOW(uv) (returning a float4 whose r
// is the map's) and CLOUD_SAMPLE_SKY(uv) (horizontal wrap), whichever it
// calls, and sets the constants below (VolumetricClouds::setShaderConsts).

#ifndef CLOUDS_READ_H
#define CLOUDS_READ_H

#ifndef CLOUD_CONSTS_DECLARED
#define CLOUD_CONSTS_DECLARED
uniform float4 cloudLayer;       // x base height, y top height, z the world's radius, w max distance
uniform float4 cloudShape;       // x 1/shape repeat, y 1/detail repeat, z 1/weather repeat, w detail strength
uniform float4 cloudCover;       // x coverage, y extinction per metre, z cloud type, w rain
uniform float4 cloudWind;        // xy shape drift, zw detail drift (repeats)
uniform float4 cloudWind2;       // xy weather drift, z frame index, w top shear (shape repeats)
uniform float4 cloudSunDir;      // xyz toward the sun, w 1 when it's up
uniform float4 cloudSunColor;    // rgb sunlight, w silver lining
uniform float4 cloudAmbient;     // rgb sky light on the tops, w the wind's direction (radians, from +y toward +x)
uniform float4 cloudAmbientLow;  // rgb on the bases
uniform float4 cloudMarch;       // x steps, y light steps, z shadow strength, w ambient scale
uniform float4 cloudShadowMap;   // xy centre, z 1/extent, w 1 when the map holds a shadow
uniform float4 cloudHaze;        // rgb the haze far clouds fade into, w metres to 63% of it
#endif

#define CLOUD_PI 3.14159265

#ifdef CLOUD_SAMPLE_SHADOW
// The share of sunlight that reaches @a p through the clouds (1 none stopped).
float cloudShadowAt(float3 p)
{
   if (cloudShadowMap.w <= 0.0 || cloudSunDir.z <= 0.02)
      return 1.0;
   // Where the sun's ray through p crosses the clouds' base.
   float3 q = p + cloudSunDir.xyz * ((cloudLayer.x - p.z) / max(cloudSunDir.z, 0.05));
   float2 uv = (q.xy - cloudShadowMap.xy) * cloudShadowMap.z + 0.5;
   float edge = saturate(min(min(uv.x, 1.0 - uv.x), min(uv.y, 1.0 - uv.y)) * 10.0);
   if (edge <= 0.0)
      return 1.0;
   return lerp(1.0, CLOUD_SAMPLE_SHADOW(uv).r, edge);
}
#endif

// #cloudSky's texel for a direction: u around (from +y toward +x), v from
// the zenith (0) to the horizon (1).
float2 cloudSkyUV(float3 dir)
{
   float az = atan2(dir.x, dir.y);
   float el = acos(clamp(dir.z, -1.0, 1.0));
   return float2(az / (2.0 * CLOUD_PI) + 0.5, saturate(el / (0.5 * CLOUD_PI)));
}

#ifdef CLOUD_SAMPLE_SKY
// The clouds along @a dir from the camera: rgb their light, a how much of
// what's behind them shows. Below the horizon, none.
float4 cloudSkyAt(float3 dir)
{
   if (dir.z <= 0.0)
      return float4(0.0, 0.0, 0.0, 1.0);
   return CLOUD_SAMPLE_SKY(cloudSkyUV(dir));
}
#endif

#endif // CLOUDS_READ_H
