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
// From TorquePhoton 3da6681e2, Templates/BaseGame/game/core/postFX/scripts/Atmosphere/physicalSky.hlsl.
// photon.bm joins the files, so the #include lines are gone.


// ScatterSky's Physical mode: the sky, shared by physicalSkyP.hlsl and
// gl/physicalSkyP.glsl, which define SKY_VIEW(uv), NIGHT_SKY(dir) and
// ATMO_SAMPLE_TRANSMITTANCE(uv) first.


uniform float4 nightColor;   // the night sky without a cubemap
uniform float4 skyNight;     // x: how much night shows, y: the cubemap (1) or nightColor (0)
uniform float4 weather;      // xyz: the overcast sky's grey; w: how much of it (0 with VolumetricClouds)
uniform float4 flash;        // rgb: lightning's flash on the sky

float3 physicalSky(float3 dir)
{
   dir = normalize(dir);
   float4 sky = SKY_VIEW(atmoSkyViewUV(dir));
   float3 col = sky.rgb;

   // The sun's disk, darker to its limb, dimmed by the air in front
   float c = dot(dir, atmoSun.xyz);
   if (c > atmoSun.w)
   {
      float sinR = sqrt(max(1.0 - atmoSun.w * atmoSun.w, 1e-8));
      float x = saturate(sqrt(max(1.0 - c * c, 0.0)) / sinR);
      float limb = 1.0 - 0.6 * (1.0 - sqrt(max(1.0 - x * x, 0.0)));
      float edge = saturate((1.0 - x) * 8.0);
      col += atmoSunColor.rgb * atmoSunColor.w * limb * edge * atmoTransmittance(atmoPlanet.z, dir.z) * (1.0 - weather.w);
   }

   // Stars, or the night's colour, through the air
   float3 night = lerp(nightColor.rgb, NIGHT_SKY(dir).rgb, skyNight.y);
   col += night * skyNight.x * sky.a;

   col = lerp(col, weather.rgb, weather.w * 0.92);
   col += flash.rgb;
   return col;
}
