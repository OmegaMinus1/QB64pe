// Shared by all passes: the camera, random numbers, and the light probe.

uniform vec4 camEye;       // xyz the camera (metres, z up)
uniform vec4 camForward;   // xyz, w the far distance
uniform vec4 camRight;     // xyz, w half the view's width at distance 1
uniform vec4 camUp;        // xyz, w half its height
uniform vec4 oldEye;       // the same for the last frame
uniform vec4 oldForward;
uniform vec4 oldRight;
uniform vec4 oldUp;
uniform int frameIndex;
uniform float phTime;      // seconds

// The direction through a point of the view (0 to 1, y up)
vec3 phRay(vec2 uv)
{
   vec2 s = uv * 2.0 - 1.0;
   return normalize(camForward.xyz + camRight.xyz * (s.x * camRight.w) + camUp.xyz * (s.y * camUp.w));
}

// Where the last frame's view had a point; false behind it or outside
bool phPrevUV(vec3 p, out vec2 uv)
{
   vec3 v = p - oldEye.xyz;
   float z = dot(v, oldForward.xyz);
   uv = vec2(-1.0);
   if (z <= 1e-3)
      return false;
   uv = 0.5 + 0.5 * vec2(dot(v, oldRight.xyz) / (z * oldRight.w), dot(v, oldUp.xyz) / (z * oldUp.w));
   return all(greaterThanEqual(uv, vec2(0.0))) && all(lessThan(uv, vec2(1.0)));
}

// Mixes the bits of a number: multiplies by odd numbers, folding the upper half down
uint phMix(uint x)
{
   x = (x ^ (x >> 16)) * 0x9D3B4E65u;
   x = (x ^ (x >> 13)) * 0x5BD1C7A3u;
   x = (x ^ (x >> 17)) * 0xE61F29B5u;
   return x ^ (x >> 15);
}

uint phMix2(uint a, uint b) { return phMix(a + 0x7F4A7C15u * phMix(b + 0x1B873593u)); }

float phUnit(uint h) { return float(h >> 8) * (1.0 / 16777216.0); }

// 0 to 1 for a whole-numbered place
float phCell(ivec2 p, uint seed) { return phUnit(phMix2(uint(p.x), phMix2(uint(p.y), seed))); }

// A pixel's offset, another one each frame, spread evenly over the frames
float cloudJitter(vec2 pixel, float frame)
{
   return fract(phCell(ivec2(pixel), 77u) + frame * 0.61803399);
}

// The light probe: a small texture with the light at the camera, see probe.glsl
uniform sampler2D probeTex;
vec3 phSunLight() { return texelFetch(probeTex, ivec2(0, 0), 0).rgb; }   // the sun's (or moon's) light on the ground
vec3 phSkyLight() { return texelFetch(probeTex, ivec2(1, 0), 0).rgb; }   // the whole sky's on the ground
vec3 phHorizon()  { return texelFetch(probeTex, ivec2(2, 0), 0).rgb; }   // the sky low down

uniform vec4 lightDir;     // xyz toward the light in charge (sun or moon), w 1 when it is up
uniform vec4 wx;           // x overcast, y rain, z snowfall, w lightning's flash
