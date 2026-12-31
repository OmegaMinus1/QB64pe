// Puts the corners skin.glsl has moved into their triangles, where the tracer reads them. Where the triangle was in the
// last frame is kept, so the light gathered there can follow it.
layout(local_size_x = 64) in;
layout(std430, binding = 0) readonly buffer Skinned { vec4 skinned[]; };
layout(std430, binding = 1) readonly buffer Which { ivec4 which[]; };   // three corners, and the triangle's place
layout(std430, binding = 2) buffer Things { vec4 things[]; };           // 6 each, see trace.glsl
layout(std430, binding = 3) writeonly buffer Before { vec4 before[]; }; // 3 each
uniform int howMany;
void main()
{
   uint i = gl_GlobalInvocationID.x;
   if (i >= uint(howMany))
      return;
   ivec4 w = which[i];
   int t = w.w * 6;
   for (int k = 0; k < 3; k++)
   {
      before[w.w * 3 + k] = things[t + k];
      things[t + 3 + k].xyz = skinned[w[k] * 2 + 1].xyz;
   }
   vec3 a = skinned[w.x * 2].xyz;
   things[t].xyz = a;
   things[t + 1].xyz = skinned[w.y * 2].xyz - a;
   things[t + 2].xyz = skinned[w.z * 2].xyz - a;
}
