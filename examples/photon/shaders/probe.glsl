// The light at the camera, for everything lit: the light in charge, the whole sky's, and the sky low down.
out vec4 pixel;
uniform vec4 weatherLight;   // x how much of the sun's light the weather leaves, y the same for the sky's
void main()
{
   int which = int(gl_FragCoord.x);
   vec3 c = vec3(0.0);
   if (which == 0)
   {
      bool sun = dot(lightDir.xyz, atmoSun.xyz) > 0.999;
      c = (sun ? atmoSunColor.rgb : atmoMoonColor.rgb) * atmoTransmittance(atmoPlanet.z, lightDir.z) * weatherLight.x;
   }
   else if (which == 1)
   {
      // even in the cosine to up: the mean is the light on the ground
      for (int i = 0; i < 8; i++)
         for (int j = 0; j < 16; j++)
         {
            float u = (float(i) + 0.5) / 8.0, a = (float(j) + 0.5) / 16.0 * 2.0 * ATMO_PI;
            c += SKY_VIEW(atmoSkyViewUV(vec3(sqrt(u) * vec2(sin(a), cos(a)), sqrt(1.0 - u)))).rgb;
         }
      c = c / 128.0 * weatherLight.y;
   }
   else
   {
      for (int j = 0; j < 16; j++)
      {
         float a = (float(j) + 0.5) / 16.0 * 2.0 * ATMO_PI;
         c += SKY_VIEW(atmoSkyViewUV(vec3(sin(a) * 0.9997, cos(a) * 0.9997, 0.026))).rgb;
      }
      c = c / 16.0;
      float grey = dot(c, vec3(0.2126, 0.7152, 0.0722));
      c = mix(c, vec3(grey) * vec3(0.95, 1.0, 1.05), wx.x) * weatherLight.y;
   }
   pixel = vec4(c + wx.w * vec3(0.5, 0.55, 0.7) * (which == 0 ? 0.0 : 1.0), 1.0);
}
