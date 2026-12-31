// disc: draw the sun itself. Rays bounced off rough things leave it out, as its light is added for them already.
vec3 phSky(vec3 dir, bool disc)
{
   if (!disc && dot(dir, atmoSun.xyz) > atmoSun.w)
      return SKY_VIEW(atmoSkyViewUV(dir)).rgb;
   vec3 c = physicalSky(dir);
   float m = dot(dir, atmoMoon.xyz);
   if (disc && m > 0.99996 && dir.z > 0.0)
   {
      // a ball lit from the side
      vec3 r = normalize(cross(atmoMoon.xyz, vec3(0.0, 0.0, 1.0))), u = cross(r, atmoMoon.xyz);
      vec2 q = vec2(dot(dir, r), dot(dir, u)) / sqrt(1.0 - 0.99996 * 0.99996);
      float z = sqrt(max(1.0 - dot(q, q), 0.0));
      float mare = 0.75 + 0.25 * sin(q.x * 5.0 + sin(q.y * 4.0) * 1.5) * sin(q.y * 6.0 + 1.0);
      c += atmoMoonColor.rgb * 18.0 * mare * smoothstep(0.0, 0.3, z) * atmoTransmittance(atmoPlanet.z, dir.z) * (1.0 - wx.x);
   }
   return c;
}
