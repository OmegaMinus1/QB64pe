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
// From TorquePhoton 3da6681e2, Templates/BaseGame/game/core/postFX/scripts/Atmosphere/atmosphereCommon.hlsl.
// photon.bm joins the files, so the #include lines are gone.


// The physical atmosphere: its air, haze and ozone, the transmittance and
// multiple scattering tables, and a march gathering the light scattered
// toward the eye (Hillaire 2020, "A Scalable and Production Ready Sky and
// Atmosphere Rendering Technique"). HLSL and GLSL alike.
//
// Before including it, define ATMO_SAMPLE_TRANSMITTANCE(uv) and (for the
// march) ATMO_SAMPLE_MULTISCATTER(uv), each giving a float4.

#ifndef ATMOSPHERE_COMMON_HLSL
#define ATMOSPHERE_COMMON_HLSL


uniform float4 atmoRayleigh;   // scattering a km (rgb); w: scale height (km)
uniform float4 atmoMie;        // scattering, absorption a km; scale height (km); g
uniform float4 atmoOzone;      // absorption a km (rgb), in a layer 25 km up, 30 km thick
uniform float4 atmoGround;     // the ground's albedo (rgb); w: the scattered light's scale (pi times skyIntensity)
uniform float4 atmoSun;        // toward the sun (xyz); w: cosine of its angular radius
uniform float4 atmoSunColor;   // its illuminance (rgb); w: the disk's brightness
uniform float4 atmoMoon;       // toward the moon (xyz)
uniform float4 atmoMoonColor;  // its illuminance (rgb; 0: none)

float atmoRayleighPhase(float c)
{
   return 3.0 / (16.0 * ATMO_PI) * (1.0 + c * c);
}

// Cornette-Shanks
float atmoMiePhase(float c, float g)
{
   float g2 = g * g;
   return 3.0 / (8.0 * ATMO_PI) * (1.0 - g2) * (1.0 + c * c) /
          ((2.0 + g2) * pow(max(1.0 + g2 - 2.0 * g * c, 1e-4), 1.5));
}

// The air at height h (km): what scatters (the air's, the haze's) and all
// that takes light out
void atmoMedium(float h, out float3 scatterR, out float scatterM, out float3 extinction)
{
   h = max(h, 0.0);
   float dR = exp(-h / atmoRayleigh.w);
   float dM = exp(-h / atmoMie.z);
   float dO = max(0.0, 1.0 - abs(h - 25.0) / 15.0);
   scatterR = atmoRayleigh.rgb * dR;
   scatterM = atmoMie.x * dM;
   extinction = scatterR + (atmoMie.x + atmoMie.y) * dM + atmoOzone.rgb * dO;
}

// Where a ray from o (inside the sphere's top, or above it) along unit d
// meets a sphere of radius r round the origin first ahead: -1 for nowhere
float atmoRayToSphere(float3 o, float3 d, float r)
{
   float b = dot(o, d);
   float c = dot(o, o) - r * r;
   float disc = b * b - c;
   if (disc < 0.0)
      return -1.0;
   float s = sqrt(disc);
   float t0 = -b - s;
   float t1 = -b + s;
   if (t0 > 0.0)
      return t0;
   if (t1 > 0.0)
      return t1;
   return -1.0;
}

// How far a ray from p goes in the air: to the ground (ground true) or out
// the top
float atmoRayLength(float3 p, float3 d, out bool ground)
{
   float tG = atmoRayToSphere(p, d, atmoPlanet.x);
   float tT = atmoRayToSphere(p, d, atmoPlanet.y);
   ground = tG > 0.0;
   return ground ? tG : max(tT, 0.0);
}

// The transmittance table (Bruneton's mapping): across, from straight up to
// the ground's edge; up, from the ground to the top.
float2 atmoTransmittanceUV(float r, float mu)
{
   float R = atmoPlanet.x;
   float top = atmoPlanet.y;
   float H = sqrt(top * top - R * R);
   float rho = sqrt(max(r * r - R * R, 0.0));
   float d = max(0.0, -r * mu + sqrt(max(r * r * (mu * mu - 1.0) + top * top, 0.0)));
   float dMin = top - r;
   float dMax = rho + H;
   float x = (d - dMin) / max(dMax - dMin, 1e-4);
   return float2(atmoToTexel(saturate(x), ATMO_TRANSMITTANCE_W), atmoToTexel(saturate(rho / H), ATMO_TRANSMITTANCE_H));
}

void atmoTransmittanceRMu(float2 uv, out float r, out float mu)
{
   float R = atmoPlanet.x;
   float top = atmoPlanet.y;
   float H = sqrt(top * top - R * R);
   float rho = H * atmoFromTexel(uv.y, ATMO_TRANSMITTANCE_H);
   r = sqrt(rho * rho + R * R);
   float dMin = top - r;
   float dMax = rho + H;
   float d = dMin + atmoFromTexel(uv.x, ATMO_TRANSMITTANCE_W) * (dMax - dMin);
   mu = d < 1e-4 ? 1.0 : (H * H - rho * rho - d * d) / (2.0 * r * d);
   mu = clamp(mu, -1.0, 1.0);
}

// What gets through from radius r along cosine mu (from up) out to space:
// none into the ground
float3 atmoTransmittance(float r, float mu)
{
   float R = atmoPlanet.x;
   float s = R / max(r, R);
   float muHorizon = -sqrt(max(0.0, 1.0 - s * s));
   if (mu < muHorizon)
      return float3(0.0, 0.0, 0.0);
   return ATMO_SAMPLE_TRANSMITTANCE(atmoTransmittanceUV(r, mu)).rgb;
}

#ifdef ATMO_SAMPLE_MULTISCATTER

// Light scattered more than once, a unit of the light's illuminance with
// the light at cosine mu from up (Hillaire's psi)
float3 atmoMultiScatter(float r, float mu)
{
   float h = saturate((r - atmoPlanet.x) / (atmoPlanet.y - atmoPlanet.x));
   float2 uv = float2(atmoToTexel(mu * 0.5 + 0.5, ATMO_MULTISCATTER_N), atmoToTexel(h, ATMO_MULTISCATTER_N));
   return ATMO_SAMPLE_MULTISCATTER(uv).rgb;
}

// The light scattered toward p along d from as far as tMax (km), the sun's
// and the moon's, once and more; the transmittance over it. ground: the
// ray ends on the ground, which adds what it reflects.
float3 atmoScatter(float3 p, float3 d, float tMax, int steps, bool ground, out float3 transmittance)
{
   float3 L = float3(0.0, 0.0, 0.0);
   float3 T = float3(1.0, 1.0, 1.0);
   float cSun = dot(d, atmoSun.xyz);
   float cMoon = dot(d, atmoMoon.xyz);
   float pRSun = atmoRayleighPhase(cSun);
   float pMSun = atmoMiePhase(cSun, atmoMie.w);
   float pRMoon = atmoRayleighPhase(cMoon);
   float pMMoon = atmoMiePhase(cMoon, atmoMie.w);
   bool moon = dot(atmoMoonColor.rgb, float3(1.0, 1.0, 1.0)) > 0.0;
   float tPrev = 0.0;
   for (int i = 0; i < steps; i++)
   {
      // denser near the eye, where the air is thickest
      float f = (float(i) + 1.0) / float(steps);
      float t = tMax * f * f;
      float dt = t - tPrev;
      float3 q = p + d * (tPrev + 0.5 * dt);
      tPrev = t;
      float r = length(q);
      float3 up = q / r;
      float3 sR;
      float sM;
      float3 ext;
      atmoMedium(r - atmoPlanet.x, sR, sM, ext);

      float muSun = dot(up, atmoSun.xyz);
      float3 S = atmoSunColor.rgb * (atmoTransmittance(r, muSun) * (sR * pRSun + sM * pMSun) +
                                     atmoMultiScatter(r, muSun) * (sR + sM));
      if (moon)
      {
         float muMoon = dot(up, atmoMoon.xyz);
         S += atmoMoonColor.rgb * (atmoTransmittance(r, muMoon) * (sR * pRMoon + sM * pMMoon) +
                                   atmoMultiScatter(r, muMoon) * (sR + sM));
      }
      float3 stepT = exp(-ext * dt);
      L += T * (S - S * stepT) / max(ext, float3(1e-7, 1e-7, 1e-7));
      T *= stepT;
   }
   if (ground)
   {
      float3 q = p + d * tMax;
      float r = length(q);
      float3 up = q / r;
      float muSun = dot(up, atmoSun.xyz);
      float muMoon = dot(up, atmoMoon.xyz);
      float3 lit = atmoSunColor.rgb * atmoTransmittance(r, muSun) * saturate(muSun) +
                   atmoMoonColor.rgb * atmoTransmittance(r, muMoon) * saturate(muMoon);
      L += T * lit * atmoGround.rgb / ATMO_PI;
   }
   transmittance = T;
   return L * atmoGround.w;
}

#endif // ATMO_SAMPLE_MULTISCATTER

#endif
