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


// Moves the corners of a character with its bones, on the graphics card: one thread a corner.
// From TorquePhoton's skinBufC.hlsl, with this library's buffers and without tangents and morphed poses.

layout(local_size_x = 64) in;

struct Corner { vec3 pos; uint first; vec3 normal; uint count; };
layout(std430, binding = 0) readonly buffer Corners { Corner corners[]; };
layout(std430, binding = 1) readonly buffer Influences { uvec2 influences[]; };   // which bone, and its share as a float's bits
layout(std430, binding = 2) readonly buffer Bones { vec4 bones[]; };              // 3 each: the rows of its matrix, or a dual quaternion
layout(std430, binding = 3) writeonly buffer Skinned { vec4 skinned[]; };         // 2 each: position, normal

uniform ivec4 skinLayout;   // corner count, first corner, first influence, first bone
uniform int skinDualQuat;

void main()
{
   uint v = gl_GlobalInvocationID.x;
   if (v >= uint(skinLayout.x))
      return;
   v += uint(skinLayout.y);

   vec3 pos = corners[v].pos, nrm = corners[v].normal;
   uint first = corners[v].first + uint(skinLayout.z), count = corners[v].count;
   vec3 outPos = pos, outNrm = nrm;
   if (count > 0u && skinDualQuat != 0)
   {
      // dual quaternions, each turned to the first one's side, then normalized
      vec4 real = vec4(0.0), dual = vec4(0.0), firstReal = vec4(0.0);
      float scale = 0.0;
      for (uint i = 0u; i < count; i++)
      {
         uvec2 inf = influences[first + i];
         uint bone = (inf.x + uint(skinLayout.w)) * 3u;
         float w = uintBitsToFloat(inf.y);
         vec4 r = bones[bone];
         if (i == 0u)
            firstReal = r;
         float side = dot(r, firstReal) < 0.0 ? -w : w;
         real += r * side;
         dual += bones[bone + 1u] * side;
         scale += bones[bone + 2u].x * w;
      }
      float len = max(length(real), 1e-8);
      real /= len;
      dual /= len;
      vec3 t = 2.0 * (real.w * dual.xyz - dual.w * real.xyz + cross(real.xyz, dual.xyz));
      vec3 p = pos * scale;
      float flip = scale < 0.0 ? -1.0 : 1.0;
      outPos = p + 2.0 * cross(real.xyz, cross(real.xyz, p) + real.w * p) + t;
      outNrm = (nrm + 2.0 * cross(real.xyz, cross(real.xyz, nrm) + real.w * nrm)) * flip;
   }
   else if (count > 0u)
   {
      // the bone matrices, blended by the weights
      outPos = vec3(0.0);
      outNrm = vec3(0.0);
      for (uint i = 0u; i < count; i++)
      {
         uvec2 inf = influences[first + i];
         uint bone = (inf.x + uint(skinLayout.w)) * 3u;
         float w = uintBitsToFloat(inf.y);
         vec4 r0 = bones[bone], r1 = bones[bone + 1u], r2 = bones[bone + 2u];
         vec4 p = vec4(pos, 1.0);
         outPos += vec3(dot(r0, p), dot(r1, p), dot(r2, p)) * w;
         outNrm += vec3(dot(r0.xyz, nrm), dot(r1.xyz, nrm), dot(r2.xyz, nrm)) * w;
      }
   }
   float nl = length(outNrm);
   if (nl > 0.0)
      outNrm /= nl;
   skinned[v * 2u] = vec4(outPos, 0.0);
   skinned[v * 2u + 1u] = vec4(outNrm, 0.0);
}
