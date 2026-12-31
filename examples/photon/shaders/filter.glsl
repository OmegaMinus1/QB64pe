// The denoiser: PASS_DEMOD divides the light by the surface's colour (so texture stays sharp) and holds stray bright
// pixels down, then PASS_ATROUS blurs in steps that get wider, never across an edge. After TorquePhoton's
// rtPathTraceFilterC.hlsl (Copyright (c) 2026 Matthew A Motsinger), without its parts for hair, weapons and water.
//
// Reading textures is what takes time here. So the first pass packs the normal and the distance into a small texture,
// and a step looks at 9 pixels: 25 took three times as long, and blurred more than was good for the picture.
#ifdef PASS_DEMOD
layout(location = 0) out vec4 pixel;
layout(location = 1) out vec4 outShape;    // the normal, as long as the distance is far; 0 the sky
#else
out vec4 pixel;
#endif
uniform sampler2D lightTex;
uniform sampler2D guideTex;
uniform sampler2D shapeTex;
uniform sampler2D albedoTex;
uniform int stepSize;
uniform vec2 passSize;

float luma(vec3 c) { return dot(c, vec3(0.2126, 0.7152, 0.0722)); }
ivec2 inView(ivec2 p) { return clamp(p, ivec2(0), ivec2(passSize) - 1); }

#ifdef PASS_DEMOD
vec3 lightAt(ivec2 p, float far)
{
   vec3 c = texelFetch(lightTex, p, 0).rgb;
   return far < 0.0 ? c : c / max(texelFetch(albedoTex, p, 0).rgb, 0.02);
}

void main()
{
   ivec2 tp = ivec2(gl_FragCoord.xy);
   vec4 g = texelFetch(guideTex, tp, 0);
   float samples = texelFetch(lightTex, tp, 0).a;
   vec3 d = lightAt(tp, g.w);
   if (g.w >= 0.0 && samples < 256.0)
   {
      // held to the third brightest of its neighbours, and a little more
      float l = luma(d);
      float top[3] = float[3](0.0, 0.0, 0.0);
      for (int i = 0; i < 9 && l > top[2] * 1.2; i++)
      {
         if (i == 4)
            continue;
         ivec2 q = inView(tp + ivec2(i % 3, i / 3) - 1);
         float ln = luma(lightAt(q, texelFetch(guideTex, q, 0).w));
         for (int k = 0; k < 3; k++)
         {
            float t = top[k];
            top[k] = max(t, ln);
            ln = min(t, ln);
         }
      }
      if (l > top[2] * 1.2)
         d *= top[2] * 1.2 / l;
   }
   pixel = vec4(clamp(d, 0.0, 16384.0), max(samples, 1.0));
   outShape = vec4(g.w < 0.0 ? vec3(0.0) : g.xyz * clamp(g.w, 1e-3, 6e4), 0.0);
}
#else
void main()
{
   ivec2 tp = ivec2(gl_FragCoord.xy), size = ivec2(passSize);
   vec4 c = texelFetch(lightTex, tp, 0);
   vec3 g = texelFetch(shapeTex, tp, 0).xyz;
   float far = length(g);
   if (far == 0.0)
   {
      pixel = c;
      return;
   }
   g /= far;
   vec4 a = texelFetch(albedoTex, tp, 0);
   float lc = luma(c.rgb);
   // Pixels with few samples accept more difference, and first look at the mean right around them
   float sigma = 0.8 / sqrt(sqrt(c.a));
   float young = clamp((64.0 - c.a) / 32.0, 0.0, 1.0);
   if (young > 0.0)
      sigma = max(sigma, 4.0 / c.a);
   if (young > 0.0 && stepSize == 1)
   {
      float mean = lc, n = 1.0;
      for (int k = 0; k < 9; k++)
      {
         if (k == 4)
            continue;
         ivec2 q = inView(tp + ivec2(k % 3, k / 3) - 1);
         vec3 gq = texelFetch(shapeTex, q, 0).xyz;
         float fq = length(gq);
         if (abs(fq - far) > 0.02 * far || dot(g, gq) < 0.7 * fq)
            continue;
         float w = exp(-dot(abs(a - texelFetch(albedoTex, q, 0)), vec4(4.0, 4.0, 4.0, 30.0)));
         mean += w * luma(texelFetch(lightTex, q, 0).rgb);
         n += w;
      }
      lc = mix(lc, mean / n, young);
   }
   float perFar = 1.0 / (0.02 * far * float(stepSize) + 0.001);
   vec3 sum = vec3(0.0);
   float wsum = 0.0;
   for (int y = -1; y <= 1; y++)
      for (int x = -1; x <= 1; x++)
      {
         ivec2 q = tp + ivec2(x, y) * stepSize;
         if (any(lessThan(q, ivec2(0))) || any(greaterThanEqual(q, size)))
            continue;
         vec3 gq = texelFetch(shapeTex, q, 0).xyz;
         float fq = length(gq);
         if (fq == 0.0)
            continue;
         float wn = clamp(dot(g, gq) / fq, 0.0, 1.0);
         wn *= wn; wn *= wn; wn *= wn;      // to the power of 64
         wn *= wn; wn *= wn; wn *= wn;
         vec4 cq = texelFetch(lightTex, q, 0);
         float lq = luma(cq.rgb);
         float unlike = abs(far - fq) * perFar + abs(lc - lq) / (sigma * (lc + lq) * 0.5 + 1e-3) +
                        dot(abs(a - texelFetch(albedoTex, q, 0)), vec4(4.0, 4.0, 4.0, 30.0));
         float w = (x == 0 ? 1.0 : 0.5) * (y == 0 ? 1.0 : 0.5) * wn * exp(-unlike) * cq.a;
         sum += cq.rgb * w;
         wsum += w;
      }
   pixel = vec4(wsum > 0.0 ? sum / wsum : c.rgb, c.a);
}
#endif
