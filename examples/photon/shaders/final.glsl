// The final picture: the scene, the air in front of it, the clouds, lightning, rain and snow, then the screen's colours.
out vec4 pixel;
uniform sampler2D lightTex;
uniform sampler2D guideTex;
uniform sampler2D albedoTex;
uniform sampler2D cloudTex;
uniform int demodulated;      // the light was divided by the colour
uniform int cloudsOn;
uniform vec2 passSize;        // the window
uniform vec4 bolt;            // lightning: x its direction, y which shape, z how bright
uniform vec4 look;            // x exposure, y the wind's lean, z how much the rain and snow hide
uniform float airScale;       // how much air there is in front of things (1: as it is)

// A layer of rain or snow, on a pipe of radius r around the camera
float falling(vec3 d, float r, uint seed, float amount, bool snow, float pixelAngle)
{
   float flat2 = length(d.xy);
   if (flat2 < 0.25)
      return 0.0;
   float height = d.z / flat2 * r + camEye.z;
   float columns = floor(6.2831853 * r / (snow ? 0.22 : 0.16));
   float around = atan(d.x, d.y) / 6.2831853 + 0.5;
   around += (height * look.y + (snow ? 0.25 * sin(phTime * 0.7 + height * 0.8 + float(seed)) : 0.0)) / (6.2831853 * r);
   float x = around * columns, column = floor(x);
   int wrapped = int(mod(column, columns));
   float h = phCell(ivec2(wrapped, 0), seed);
   float speed = snow ? 1.1 + 0.6 * h : 8.0 + 2.5 * h, cell = snow ? 0.3 : 1.7;
   float y = (height + phTime * speed) / cell + h * 37.0, row = floor(y);
   if (phCell(ivec2(wrapped, int(row)), seed + 1u) > amount)
      return 0.0;
   float ox = 0.25 + 0.5 * phCell(ivec2(wrapped, int(row)), seed + 2u);
   vec2 at = vec2((x - column - ox) * 6.2831853 * r / columns, (y - row - 0.5) * cell);     // metres
   float thin = snow ? 0.011 : 0.0022, seen = max(thin, pixelAngle * r * 0.75);
   float edge = clamp((flat2 - 0.25) * 5.0, 0.0, 1.0) * thin / seen;
   if (snow)
      return edge * smoothstep(seen, seen * 0.3, length(at));
   return edge * smoothstep(seen, 0.0, abs(at.x)) * smoothstep(0.38, 0.0, abs(at.y));
}

float boltLight(vec3 d)
{
   float e = asin(clamp(d.z, -1.0, 1.0));
   if (e < 0.0 || e > 0.5)
      return 0.0;
   // a line down from the clouds, kinked at several sizes
   float side = 0.0, size = 0.05;
   uint seed = uint(bolt.y);
   for (int i = 0; i < 5; i++)
   {
      float k = e * float(8 << i), f = fract(k);
      side += mix(phCell(ivec2(int(k), i), seed), phCell(ivec2(int(k) + 1, i), seed), f) * size - size * 0.5;
      size *= 0.55;
   }
   float a = atan(d.x, d.y) - bolt.x;
   a = abs(mod(a + 3.14159265, 6.2831853) - 3.14159265 - side);
   return (exp(-a * a * 1.5e6) * 30.0 + 0.35 * exp(-a * 60.0)) * smoothstep(0.5, 0.42, e);
}

vec4 cloudsHere(vec2 uv, float dist)
{
   // The clouds are drawn at half the size: take the nearest four, those that saw something as far as this pixel
   vec2 size = vec2(textureSize(cloudTex, 0)), p = uv * size - 0.5, f = fract(p);
   vec4 sum = vec4(0.0);
   float all = 0.0;
   for (int i = 0; i < 4; i++)
   {
      ivec2 c = ivec2(i & 1, i >> 1), q = clamp(ivec2(floor(p)) + c, ivec2(0), ivec2(size) - 1);
      float dq = textureLod(guideTex, (vec2(q) + 0.5) / size, 0.0).w;
      float w = (c.x == 1 ? f.x : 1.0 - f.x) * (c.y == 1 ? f.y : 1.0 - f.y);
      w *= (dq < 0.0) == (dist < 0.0) ? 1.0 : 1e-4;
      sum += texelFetch(cloudTex, q, 0) * w;
      all += w;
   }
   return sum / max(all, 1e-6);
}

// The scene, enlarged to the window. Colour and light are joined before they are mixed, or edges would get a rim.
vec3 sceneHere(vec2 uv)
{
   ivec2 size = textureSize(lightTex, 0);
   vec2 p = uv * vec2(size) - 0.5, f = fract(p);
   vec4 sum = vec4(0.0);
   for (int i = 0; i < 4; i++)
   {
      ivec2 c = ivec2(i & 1, i >> 1), q = clamp(ivec2(floor(p)) + c, ivec2(0), size - 1);
      float w = (c.x == 1 ? f.x : 1.0 - f.x) * (c.y == 1 ? f.y : 1.0 - f.y);
      if (w < 0.001)
         continue;
      vec3 l = texelFetch(lightTex, q, 0).rgb;
      if (demodulated != 0 && texelFetch(guideTex, q, 0).w >= 0.0)
         l *= max(texelFetch(albedoTex, q, 0).rgb, 0.02);
      w /= 1.0 + look.x * max(l.r, max(l.g, l.b));      // so a lamp's edge stays smooth
      sum += vec4(l, 1.0) * w;
   }
   return sum.rgb / max(sum.a, 1e-6);
}

void main()
{
   vec2 uv = gl_FragCoord.xy / passSize;
   vec3 d = phRay(uv);
   vec3 c = sceneHere(uv);
   float dist = texelFetch(guideTex, min(ivec2(uv * vec2(textureSize(guideTex, 0))), textureSize(guideTex, 0) - 1), 0).w;
   if (dist >= 0.0)
   {
      vec3 T;
      float far = min(dist, 200000.0) * atmoPlanet.w * airScale;
      vec3 L = atmoScatter(vec3(0.0, 0.0, atmoPlanet.z), d, far, int(min(4.0 + dist * 0.001, 10.0)), false, T);     // near things need fewer steps
      c = c * T + L;
   }
   float reach = dist < 0.0 ? 4000.0 / max(d.z * 8.0 + 0.3, 0.3) : dist;
   if (cloudsOn != 0)
   {
      vec4 cl = cloudsHere(uv, dist);
      c = c * cl.a + cl.rgb;
   }
   float wetAir = max(wx.y, wx.z);
   if (wetAir > 0.0)
   {
      vec3 veil = phHorizon() * 0.9 + wx.w * vec3(0.2);
      c = mix(c, veil, 1.0 - exp(-reach * look.z * wetAir));
      if (bolt.z > 0.0 && dist < 0.0)
         c += boltLight(d) * bolt.z * vec3(0.75, 0.8, 1.0);
      float drops = 0.0, flakes = 0.0, angle = 2.0 * camRight.w / passSize.x;
      for (int i = 0; i < 6; i++)
      {
         float r = 1.6 * pow(1.75, float(i));
         if (dist >= 0.0 && dist < r)
            break;
         if (wx.y > 0.0) drops += falling(d, r, uint(i * 16 + 3), wx.y * 0.8, false, angle);
         if (wx.z > 0.0) flakes += falling(d, r, uint(i * 16 + 9), wx.z * 0.55, true, angle);
      }
      c = mix(c, phHorizon() * 1.6 + 0.02, clamp(drops * 0.55, 0.0, 0.7));
      c = mix(c, phHorizon() * 1.5 + phSkyLight() * 0.5 + 0.01, clamp(flakes, 0.0, 0.95));
   }

   c = 1.0 - exp(-max(c, 0.0) * look.x);
   c = pow(c, vec3(1.0 / 2.2));
   pixel = vec4(c + (phCell(ivec2(gl_FragCoord.xy), uint(frameIndex)) - 0.5) / 255.0, 1.0);
}
