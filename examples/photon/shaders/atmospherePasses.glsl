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
// From TorquePhoton 3da6681e2, Templates/BaseGame/game/core/postFX/scripts/Atmosphere/atmospherePasses.hlsl.
// photon.bm joins the files, so the #include lines are gone.


// PhysicalAtmosphere's table passes, each a pixel shader over a quad
// (atmosphereP.hlsl, gl/atmosphereP.glsl): one of
//  ATMO_PASS_TRANSMITTANCE  what gets through from each height each way to space
//  ATMO_PASS_MULTISCATTER   light scattered more than once (Hillaire's psi)
//  ATMO_PASS_SKYVIEW        the sky all round the camera, this frame


float4 atmoPass(float2 uv)
{
#if defined(ATMO_PASS_TRANSMITTANCE)
   float r;
   float mu;
   atmoTransmittanceRMu(uv, r, mu);
   float3 p = float3(0.0, 0.0, r);
   float3 d = float3(sqrt(max(0.0, 1.0 - mu * mu)), 0.0, mu);
   float tMax = max(atmoRayToSphere(p, d, atmoPlanet.y), 0.0);
   float3 depth = float3(0.0, 0.0, 0.0);
   for (int i = 0; i < 40; i++)
   {
      float3 q = p + d * ((float(i) + 0.5) / 40.0 * tMax);
      float3 sR;
      float sM;
      float3 ext;
      atmoMedium(length(q) - atmoPlanet.x, sR, sM, ext);
      depth += ext;
   }
   return float4(exp(-depth * (tMax / 40.0)), 1.0);

#elif defined(ATMO_PASS_MULTISCATTER)
   float mu = atmoFromTexel(uv.x, ATMO_MULTISCATTER_N) * 2.0 - 1.0;
   float h = atmoFromTexel(uv.y, ATMO_MULTISCATTER_N) * (atmoPlanet.y - atmoPlanet.x);
   float3 p = float3(0.0, 0.0, atmoPlanet.x + max(h, 0.01));
   float3 sun = float3(sqrt(max(0.0, 1.0 - mu * mu)), 0.0, mu);
   float3 L2 = float3(0.0, 0.0, 0.0);
   float3 fms = float3(0.0, 0.0, 0.0);
   // 64 ways evenly over the sphere, light gathered as though every
   // scattering were the same every way
   for (int a = 0; a < 8; a++)
   {
      for (int b = 0; b < 8; b++)
      {
         float cosT = 1.0 - 2.0 * (float(a) + 0.5) / 8.0;
         float sinT = sqrt(max(0.0, 1.0 - cosT * cosT));
         float phi = 2.0 * ATMO_PI * (float(b) + 0.5) / 8.0;
         float3 d = float3(sinT * cos(phi), sinT * sin(phi), cosT);
         bool ground;
         float tMax = atmoRayLength(p, d, ground);
         float dt = tMax / 20.0;
         float3 T = float3(1.0, 1.0, 1.0);
         float3 L = float3(0.0, 0.0, 0.0);
         float3 F = float3(0.0, 0.0, 0.0);
         for (int i = 0; i < 20; i++)
         {
            float3 q = p + d * ((float(i) + 0.5) * dt);
            float r = length(q);
            float3 sR;
            float sM;
            float3 ext;
            atmoMedium(r - atmoPlanet.x, sR, sM, ext);
            float3 sS = sR + float3(sM, sM, sM);
            float3 stepT = exp(-ext * dt);
            float3 extSafe = max(ext, float3(1e-7, 1e-7, 1e-7));
            float3 S = atmoTransmittance(r, dot(q / r, sun)) * sS / (4.0 * ATMO_PI);
            L += T * (S - S * stepT) / extSafe;
            F += T * (sS - sS * stepT) / extSafe;
            T *= stepT;
         }
         if (ground)
         {
            float3 q = p + d * tMax;
            float r = length(q);
            float muG = dot(q / r, sun);
            L += T * atmoTransmittance(r, muG) * saturate(muG) * atmoGround.rgb / ATMO_PI;
         }
         L2 += L;
         fms += F;
      }
   }
   L2 /= 64.0;
   fms /= 64.0;
   return float4(L2 / max(float3(1.0, 1.0, 1.0) - fms, float3(1e-3, 1e-3, 1e-3)), 1.0);

#elif defined(ATMO_PASS_SKYVIEW)
   float3 d = atmoSkyViewDir(uv);
   float3 p = float3(0.0, 0.0, atmoPlanet.z);
   bool ground;
   float tMax = atmoRayLength(p, d, ground);
   float3 T;
   float3 L = atmoScatter(p, d, tMax, 30, ground, T);
   return float4(L, dot(T, float3(0.3333, 0.3333, 0.3334)));
#else
   return float4(0.0, 0.0, 0.0, 1.0);
#endif
}
