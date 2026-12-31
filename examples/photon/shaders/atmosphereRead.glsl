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
// From TorquePhoton 3da6681e2, Templates/BaseGame/game/core/postFX/scripts/Atmosphere/atmosphereRead.hlsl.
// photon.bm joins the files, so the #include lines are gone.


// The physical atmosphere's lookup tables, as anything reading them needs
// them (ScatterSky's Physical mode; PhysicalAtmosphere in C++ sets these).
// HLSL and GLSL alike (hlslCompat): float3, lerp, saturate.
//
// Units: kilometres, the planet's centre at the origin, z up; the camera on
// the z axis, atmoPlanet.z from the centre. Light is per unit of the sun's
// illuminance scaled so a white surface the sun lights straight on shows its
// colour (Torque's sun colour), so the sky's radiance carries pi.

#ifndef ATMOSPHERE_READ_HLSL
#define ATMOSPHERE_READ_HLSL

#define ATMO_PI 3.14159265
#define ATMO_TRANSMITTANCE_W 256.0
#define ATMO_TRANSMITTANCE_H 64.0
#define ATMO_MULTISCATTER_N 32.0
#define ATMO_SKYVIEW_W 256.0
#define ATMO_SKYVIEW_H 128.0

// x: the ground's radius, y: the atmosphere's top, z: the camera's distance
// from the centre (km); w: kilometres a world unit, for aerial perspective
uniform float4 atmoPlanet;

// [0, 1] onto a table's texel centres, and back
float atmoToTexel(float x, float n) { return 0.5 / n + x * (1.0 - 1.0 / n); }
float atmoFromTexel(float u, float n) { return saturate((u - 0.5 / n) / (1.0 - 1.0 / n)); }

// How far below level the ground's edge is from the camera (radians, <= 0)
float atmoHorizonElevation()
{
   return -acos(clamp(atmoPlanet.x / atmoPlanet.z, 0.0, 1.0));
}

// The sky view table: all round the camera, its azimuth across (from +y,
// toward +x), up to down (the zenith at the top), half above the ground's
// edge and half below, packed toward that edge where the sky changes most.
float2 atmoSkyViewUV(float3 dir)
{
   float elev = asin(clamp(dir.z, -1.0, 1.0));
   float eh = atmoHorizonElevation();
   float v;
   if (elev >= eh)
      v = 0.5 - 0.5 * sqrt(saturate((elev - eh) / (0.5 * ATMO_PI - eh)));
   else
      v = 0.5 + 0.5 * sqrt(saturate((eh - elev) / (eh + 0.5 * ATMO_PI)));
   float u = atan2(dir.x, dir.y) / (2.0 * ATMO_PI) + 0.5;
   return float2(atmoToTexel(u, ATMO_SKYVIEW_W), atmoToTexel(v, ATMO_SKYVIEW_H));
}

float3 atmoSkyViewDir(float2 uv)
{
   float u = atmoFromTexel(uv.x, ATMO_SKYVIEW_W);
   float v = atmoFromTexel(uv.y, ATMO_SKYVIEW_H);
   float eh = atmoHorizonElevation();
   float elev;
   if (v < 0.5)
   {
      float s = 1.0 - 2.0 * v;
      elev = eh + s * s * (0.5 * ATMO_PI - eh);
   }
   else
   {
      float s = 2.0 * v - 1.0;
      elev = eh - s * s * (eh + 0.5 * ATMO_PI);
   }
   float az = (u - 0.5) * 2.0 * ATMO_PI;
   float c = cos(elev);
   return float3(sin(az) * c, cos(az) * c, sin(elev));
}

#endif
