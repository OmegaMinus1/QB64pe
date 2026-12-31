// The sky for the scene: stars and the moon added to physicalSky, and the clouds for rays other than the camera's
uniform sampler2D cloudShadowTex;
uniform sampler2D cloudSkyTex;
uniform int cloudsOn;

vec3 phStars(vec3 dir)
{
   if (dir.z <= 0.0) // the ground
      return vec3(0.0);
   vec3 p = dir * 90.0;
   ivec3 c = ivec3(floor(p));
   uint h = phMix2(uint(c.x), phMix2(uint(c.y), phMix(uint(c.z))));
   if ((h & 15u) != 0u)
      return vec3(0.0);
   vec3 at = 0.25 + 0.5 * vec3(phUnit(phMix(h + 1u)), phUnit(phMix(h + 2u)), phUnit(phMix(h + 3u)));
   float size = phUnit(phMix(h + 4u));
   float d = length(cross(normalize(vec3(c) + at), dir)) * 90.0;
   vec3 tint = mix(vec3(1.0, 0.82, 0.65), vec3(0.7, 0.82, 1.0), phUnit(phMix(h + 5u)));
   return tint * (size * size * size * 0.5 + 0.03) * exp(-d * d * 220.0);
}
#define NIGHT_SKY(dir) vec4(phStars(dir), 1.0)
