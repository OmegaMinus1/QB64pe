// Fits the boxes of the tree around the triangles which have moved. The boxes are done in groups, the innermost first.
layout(local_size_x = 64) in;
layout(std430, binding = 0) readonly buffer List { int list[]; };
layout(std430, binding = 1) readonly buffer Things { vec4 things[]; };
layout(std430, binding = 2) coherent buffer Nodes { vec4 nodes[]; };    // 2 each, see trace.glsl
uniform int firstNode;
uniform int howMany;
void main()
{
   uint i = gl_GlobalInvocationID.x;
   if (i >= uint(howMany))
      return;
   int n = list[firstNode + int(i)] * 2;
   int first = int(nodes[n].w), count = int(nodes[n + 1].w);
   vec3 lo = vec3(1e30), hi = vec3(-1e30);
   if (count == 0)
   {
      lo = min(nodes[first * 2].xyz, nodes[first * 2 + 2].xyz);
      hi = max(nodes[first * 2 + 1].xyz, nodes[first * 2 + 3].xyz);
   }
   for (int t = first; t < first + count; t++)
   {
      vec3 a = things[t * 6].xyz, b = a + things[t * 6 + 1].xyz, c = a + things[t * 6 + 2].xyz;
      lo = min(lo, min(a, min(b, c)));
      hi = max(hi, max(a, max(b, c)));
   }
   nodes[n].xyz = lo;
   nodes[n + 1].xyz = hi;
}
