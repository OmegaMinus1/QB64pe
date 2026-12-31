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
// From TorquePhoton 3da6681e2, Templates/BaseGame/game/core/postFX/scripts/Clouds/cloudsPasses.hlsl.
// photon.bm joins the files, so the #include lines are gone.

// VolumetricClouds' passes (VolumetricCloudsPostEffect), shared by
// cloudsP.hlsl and gl/cloudsP.glsl, one each by its define:
//
//  CLOUD_PASS_SHADOW    #cloudShadow: the share of sunlight through the
//                       layer over the ground around the camera
//  CLOUD_PASS_SKY       #cloudSky: the clouds seen from the camera, each
//                       direction above the horizon (lat-long)
//  CLOUD_PASS_MARCH     the clouds on screen, at half the view's size, each
//                       frame's steps starting somewhere else in the step
//  CLOUD_PASS_TEMPORAL  blended with last frame's, found where the layer
//                       was (or the ground, in front of it), clamped to the
//                       spread around the pixel so nothing trails
//
// The wrappers define CLOUD_MUL(m, v), and for the march and the temporal
// pass CLOUD_SCENE_DEPTH(uv) (the deferred buffer's linear depth); the
// temporal pass also CLOUD_LOAD_MARCH(pixel) and CLOUD_SAMPLE_HISTORY(uv).


// The camera and its rays are in common.glsl
#define cloudEye camEye
#define cloudCamera camForward
#define cloudRayDir(uv) phRay(uv)
uniform float4 cloudView;           // the view in the deferred buffer: x y w h, pixels
uniform float4 cloudDeferredSize;   // the deferred buffer: w h 1/w 1/h
uniform float4 cloudMarchSize;      // the march's: w h 1/w 1/h
uniform float4 cloudParams;         // x 1 when the history is last frame's, y how much of this frame a pixel takes

#if defined(CLOUD_PASS_MARCH) || defined(CLOUD_PASS_TEMPORAL)
// How far along @a dir the scene is at march pixel @a pixel (huge for the sky).
float cloudSceneDistance(float2 pixel, float3 dir)
{
   // The full size pixel the march pixel stands for (the composite reads the same).
   float2 full = cloudView.xy + min(floor(pixel) * 2.0, cloudView.zw - 1.0) + 0.5;
   float depth = CLOUD_SCENE_DEPTH(full * cloudDeferredSize.zw);
   if (depth >= 0.9999)
      return 1e9;
   return depth * cloudCamera.w / max(dot(dir, cloudCamera.xyz), 1e-3);
}
#endif

#ifdef CLOUD_PASS_SHADOW
float4 cloudPass(float2 pixel, float2 uv)
{
   float3 centre = cloudCentre(cloudEye.xyz);
   float2 xy = cloudShadowMap.xy + (uv - 0.5) / cloudShadowMap.z;
   float s = cloudShadowRay(float3(xy, cloudLayer.x + 1.0), centre);
   return float4(s, s, s, 1.0);
}
#endif

#ifdef CLOUD_PASS_SKY
float4 cloudPass(float2 pixel, float2 uv)
{
   float az = (uv.x - 0.5) * 2.0 * CLOUD_PI;
   float el = uv.y * 0.5 * CLOUD_PI;
   float3 dir = float3(sin(el) * sin(az), sin(el) * cos(az), max(cos(el), 0.0));
   dir = normalize(dir + float3(0.0, 0.0, 0.002));
   return cloudMarchRay(cloudEye.xyz, dir, 1e9, 32.0, 0.5, true);
}
#endif

#ifdef CLOUD_PASS_MARCH
float4 cloudPass(float2 pixel, float2 uv)
{
   float3 dir = cloudRayDir(pixel * cloudMarchSize.zw);
   float maxT = cloudSceneDistance(pixel, dir);
   float4 c = cloudMarchRay(cloudEye.xyz, dir, maxT, cloudMarch.x, cloudJitter(floor(pixel), cloudWind2.z), true);
   // A NaN would stay in the history for good.
   if (!(c.r >= 0.0 && c.g >= 0.0 && c.b >= 0.0 && c.a >= 0.0))
      c = float4(0.0, 0.0, 0.0, 1.0);
   return c;
}
#endif

#ifdef CLOUD_PASS_TEMPORAL
float4 cloudPass(float2 pixel, float2 uv)
{
   float2 ip = floor(pixel);
   float4 cur = CLOUD_LOAD_MARCH(ip);
   if (cloudParams.x <= 0.0)
      return cur;

   // Where the layer (or the ground in front of it) was last frame.
   float3 dir = cloudRayDir(pixel * cloudMarchSize.zw);
   float3 centre = cloudCentre(cloudEye.xyz);
   float2 seg = cloudSegment(cloudEye.xyz, dir, centre);
   float dist = seg.y > seg.x ? 0.5 * (max(seg.x, 0.0) + seg.y) : 20000.0;
   dist = min(dist, cloudSceneDistance(pixel, dir));
   float2 prevUV;
   if (!phPrevUV(cloudEye.xyz + dir * dist, prevUV))
      return cur;
   if (prevUV.x < 0.0 || prevUV.y < 0.0 || prevUV.x > 1.0 || prevUV.y > 1.0)
      return cur;

   // The spread around the pixel this frame.
   float4 lo = cur;
   float4 hi = cur;
   for (int y = -1; y <= 1; y++)
   {
      for (int x = -1; x <= 1; x++)
      {
         float2 q = clamp(ip + float2(float(x), float(y)), float2(0.0, 0.0), cloudMarchSize.xy - 1.0);
         float4 c = CLOUD_LOAD_MARCH(q);
         lo = min(lo, c);
         hi = max(hi, c);
      }
   }
   // The march is noisy frame to frame by design: widen the box a little
   // so the history isn't thrown away for that.
   float4 pad = (hi - lo) * 0.25;
   float4 hist = clamp(CLOUD_SAMPLE_HISTORY(prevUV), lo - pad, hi + pad);
   return lerp(hist, cur, cloudParams.y);
}
#endif
