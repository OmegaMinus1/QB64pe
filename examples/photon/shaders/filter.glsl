// The denoiser: PASS_DEMOD divides the light by the surface's colour (so texture stays sharp) and holds stray bright
// pixels down, then PASS_ATROUS blurs in steps that get wider, never across an edge. After TorquePhoton's
// rtPathTraceFilterC.hlsl (Copyright (c) 2026 Matthew A Motsinger), without its parts for hair, weapons and water.
out vec4 pixel;
uniform sampler2D lightTex;
uniform sampler2D guideTex;
uniform sampler2D albedoTex;
uniform int stepSize;
uniform vec2 passSize;

float luma(vec3 c) { return dot(c, vec3(0.2126, 0.7152, 0.0722)); }
vec3 albedoOf(ivec2 p) { return max(texelFetch(albedoTex, p, 0).rgb, 0.02); }
ivec2 inView(ivec2 p) { return clamp(p, ivec2(0), ivec2(passSize) - 1); }

void main()
{
   ivec2 tp = ivec2(gl_FragCoord.xy);
   vec4 c = texelFetch(lightTex, tp, 0);
   vec4 g = texelFetch(guideTex, tp, 0);
#ifdef PASS_DEMOD
   vec3 d = g.w < 0.0 ? c.rgb : c.rgb / albedoOf(tp);
   if (g.w >= 0.0 && c.a < 256.0)
   {
      // held to the third brightest of its neighbours, and a little more
      float top[3] = float[3](0.0, 0.0, 0.0);
      for (int i = 0; i < 9; i++)
      {
         if (i == 4)
            continue;
         ivec2 q = inView(tp + ivec2(i % 3, i / 3) - 1);
         vec3 n = texelFetch(lightTex, q, 0).rgb;
         float ln = luma(texelFetch(guideTex, q, 0).w < 0.0 ? n : n / albedoOf(q));
         for (int k = 0; k < 3; k++)
         {
            float t = top[k];
            top[k] = max(t, ln);
            ln = min(t, ln);
         }
      }
      float l = luma(d);
      if (l > top[2] * 1.2 && l > 0.0)
         d *= top[2] * 1.2 / l;
   }
   pixel = vec4(clamp(d, 0.0, 16384.0), max(c.a, 1.0));
#else
   const float kernel[5] = float[5](1.0 / 16.0, 1.0 / 4.0, 3.0 / 8.0, 1.0 / 4.0, 1.0 / 16.0);
   if (g.w < 0.0)
   {
      pixel = c;
      return;
   }
   vec4 a = texelFetch(albedoTex, tp, 0);
   float lc = luma(c.rgb);
   // Pixels with few samples accept more difference, and look at the mean right around them
   float sigma = 0.8 / sqrt(sqrt(c.a));
   float young = clamp((64.0 - c.a) / 32.0, 0.0, 1.0);
   if (young > 0.0)
   {
      sigma = max(sigma, 4.0 / c.a);
      float mean = lc, n = 1.0;
      for (int k = 0; k < 9; k++)
      {
         ivec2 q = inView(tp + ivec2(k % 3, k / 3) - 1);
         vec4 gq = texelFetch(guideTex, q, 0);
         if (k == 4 || gq.w < 0.0 || abs(gq.w - g.w) > 0.02 * g.w || dot(g.xyz, gq.xyz) < 0.7)
            continue;
         vec4 da = abs(a - texelFetch(albedoTex, q, 0));
         float w = exp(-4.0 * (da.x + da.y + da.z) - 30.0 * da.w);
         mean += w * luma(texelFetch(lightTex, q, 0).rgb);
         n += w;
      }
      lc = mix(lc, mean / n, young);
   }
   vec3 sum = vec3(0.0);
   float wsum = 0.0;
   for (int y = -2; y <= 2; y++)
      for (int x = -2; x <= 2; x++)
      {
         ivec2 q = tp + ivec2(x, y) * stepSize;
         if (any(lessThan(q, ivec2(0))) || any(greaterThanEqual(q, ivec2(passSize))))
            continue;
         vec4 gq = texelFetch(guideTex, q, 0);
         if (gq.w < 0.0)
            continue;
         vec4 cq = texelFetch(lightTex, q, 0);
         float wn = pow(clamp(dot(g.xyz, gq.xyz), 0.0, 1.0), 64.0);
         float wd = exp(-abs(g.w - gq.w) / (0.02 * g.w * float(stepSize) + 0.001));
         float lq = luma(cq.rgb);
         float wl = exp(-abs(lc - lq) / (sigma * (lc + lq) * 0.5 + 1e-3));
         vec4 da = abs(a - texelFetch(albedoTex, q, 0));
         float w = kernel[x + 2] * kernel[y + 2] * wn * wd * wl * exp(-4.0 * (da.x + da.y + da.z) - 30.0 * da.w) * cq.a;
         sum += cq.rgb * w;
         wsum += w;
      }
   pixel = vec4(wsum > 0.0 ? sum / wsum : c.rgb, c.a);
#endif
}
