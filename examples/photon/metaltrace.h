// Ray tracing with the Mac's hardware, for photon.bm. OpenGL can't reach that, but Metal can: this turns Photon's tracer
// (the GLSL of trace.glsl and what it includes) into a Metal compute shader, with only the search for hits replaced, and
// shares its pictures with OpenGL. Elsewhere, and on Macs without the hardware, phmStart returns 0 and OpenGL traces.
//
// Copyright (c) 2026 Matthew A Motsinger. MIT License, see SOURCES.md.
#pragma once
#include <cstdint>

#if defined(__APPLE__) && defined(__aarch64__)
#include <IOSurface/IOSurface.h>
#include <OpenGL/OpenGL.h>
#include <algorithm>
#include <cmath>
#include <cstring>
#include <map>
#include <objc/message.h>
#include <objc/runtime.h>
#include <regex>
#include <set>
#include <sstream>
#include <string>
#include <vector>

extern "C" CGLError CGLTexImageIOSurface2D(CGLContextObj ctx, GLenum target, GLenum internal_format, GLsizei width, GLsizei height, GLenum format, GLenum type,
                                           IOSurfaceRef ioSurface, GLuint plane);
extern "C" id MTLCreateSystemDefaultDevice(void);
extern "C" void *objc_autoreleasePoolPush(void);
extern "C" void objc_autoreleasePoolPop(void *);

namespace phm {

// Metal is written for Objective-C, but this is compiled as C++: call("name:", ...) sends the message
template <class R = id, class... A> R call(id to, const char *name, A... a) {
    return reinterpret_cast<R (*)(id, SEL, A...)>(objc_msgSend)(to, sel_registerName(name), a...);
}
inline id make(const char *type) { return call(call(id(objc_getClass(type)), "alloc"), "init"); }
inline id text(const char *s) { return call(id(objc_getClass("NSString")), "stringWithUTF8String:", s); }
inline void drop(id &o) {
    if (o)
        call<void>(o, "release");
    o = nil;
}
struct Pool {
    void *p = objc_autoreleasePoolPush();
    ~Pool() { objc_autoreleasePoolPop(p); }
};

struct Grid { unsigned long w, h, d; };
struct Region { unsigned long x, y, z, w, h, d; };
struct TreeSizes { unsigned long tree, build, refit; };
struct F4 { float x, y, z, w; };
struct Thing { F4 a, b, c, n[3]; };
struct Instance { float turn[4][3]; uint32_t options, mask, table, tree; };
struct Uniform { std::string type; int slot, many; };
struct Group { // things with a tree of their own
    int kind, actor;  // 1 balls, 2 glass, 8 can be seen through; the character, or -1
    std::vector<uint32_t> things;
    id tree = nil, scratch = nil, desc = nil, shape = nil;
};
struct Piece { id tree = nil, desc = nil, shape = nil; bool changed = false, look = false, shown = false, now = false, much = false; int waits = 0; }; // of the ground
struct Actor { int thing, things, corner, corners, influence, bone; }; // where each of them starts, and how many it has

inline id device, queue, pipeline, skinner, filler, raiser, table, thingsNow, thingsBefore, moved, corners, influences, movers, bones, running[3], mats, land, balls, firstOf, thingOf, over, overDesc, overScratch, timed, surfaceTex[11];
// The ground: the near grid of terrain.bm in 8 x 8 pieces of 128 x 128 cells, then its water, the far grid and its water.
// Only pieces which change have to be made again.
constexpr int AROW = 8, ACROSS = 128, FAR_GROUND = 2 * AROW * AROW, FAR_WATER = FAR_GROUND + 1, PIECES = FAR_WATER + 1, FAR_POINTS = 1048576;
inline Piece pieces[PIECES];
inline id raised, innerCorners, outerCorners, fitScratch;
inline unsigned long outerCount, fitSize;
inline bool overStale;
inline int frame, thingCount, moverCount, textures, dual, passes;
inline bool rebuild, overChanged;
inline std::vector<Thing> things;
inline std::vector<int> which;
inline std::vector<Actor> actors;
inline std::vector<Group> groups;
inline std::vector<uint32_t> firsts;
inline std::map<std::string, Uniform> uniforms;
inline std::vector<F4> values;
inline std::vector<std::string> textureNames, bufferNames;
inline std::string error;
inline double milliseconds;

inline id pictures; // of the materials, in layers
inline void makePictures(int size, int count) {
    id t = call(id(objc_getClass("MTLTextureDescriptor")), "texture2DDescriptorWithPixelFormat:width:height:mipmapped:", 80ul, (unsigned long)size,
                (unsigned long)size, size > 1); // blue, green, red and alpha
    call<void>(t, "setTextureType:", 3ul);
    call<void>(t, "setArrayLength:", (unsigned long)count);
    drop(pictures);
    pictures = call(device, "newTextureWithDescriptor:", t);
}

inline bool failed(const char *what, id e) {
    error = what;
    if (e)
        error += std::string(": ") + call<const char *>(call(e, "localizedDescription"), "UTF8String");
    return false;
}
inline id buffer(const void *p, size_t n) {
    id b = call(device, "newBufferWithLength:options:", (unsigned long)std::max<size_t>(n, 96), 0ul);
    if (p && n)
        memcpy(call<void *>(b, "contents"), p, n);
    return b;
}

//--- From GLSL to Metal -----------------------------------------------------------------------------------------------

// In front of the tracer: GLSL's names, and what tells the hardware where a ray meets a ball
inline const char *const before = R"M(
#include <metal_stdlib>
#include <metal_raytracing>
using namespace metal;
using namespace metal::raytracing;
#define vec2 float2
#define vec3 float3
#define vec4 float4
#define ivec2 int2
#define ivec3 int3
#define lerp mix
#define frac fract
constexpr sampler linearly(filter::linear, s_address::repeat, t_address::clamp_to_edge);
inline float4 textureLod(texture2d<float> t, float2 uv, float lod) { return t.sample(linearly, uv, level(0.0)); }
constexpr sampler tiled(filter::linear, mip_filter::linear, address::repeat);
inline float4 textureLod(texture2d_array<float> t, float3 at, float lod) { return t.sample(tiled, at.xy, uint(at.z + 0.5), level(lod)); }
inline float atan(float y, float x) { return atan2(y, x); }
inline uint floatBitsToUint(float f) { return as_type<uint>(f); }
inline float4 texelFetch(texture2d<float> t, int2 p, int lod) { return t.read(uint2(p)); }
inline float4 texelFetch(device const float4 *b, int i) { return b[i]; }
inline bool2 lessThan(float2 a, float2 b) { return a < b; }
inline bool2 greaterThanEqual(float2 a, float2 b) { return a >= b; }
inline float2 mix(float2 a, float2 b, bool2 c) { return select(a, b, c); }

struct BoxHit { bool accept [[accept_intersection]]; float distance [[distance]]; };
[[intersection(bounding_box, triangle_data, instancing)]]
BoxHit ballHit(float3 o [[origin]], float3 d [[direction]], float tMin [[min_distance]], float tMax [[max_distance]], uint i [[primitive_id]],
               uint instance [[instance_id]], device const float4 *balls [[buffer(0)]], device const uint *firstOf [[buffer(1)]])
{
   float4 ball = balls[firstOf[instance] + i];
   float3 m = o - ball.xyz;
   float h = dot(m, d);
   float3 off = m - h * d;
   float disc = ball.w * ball.w - dot(off, off);
   if (disc < 0.0)
      return {false, tMax};
   float s = sqrt(disc), n = -h - s;
   if (n <= tMin) n = -h + s;
   return {n > tMin && n < tMax, n};
}

// The same as skin.glsl and fill.glsl
struct Corner { packed_float3 pos; uint first; packed_float3 normal; uint count; };
kernel void skin(device const Corner *corners [[buffer(0)]], device const uint2 *influences [[buffer(1)]], device const float4 *bones [[buffer(2)]],
                 device float4 *skinned [[buffer(3)]], constant int *at [[buffer(4)]], uint i [[thread_position_in_grid]])
{
   uint v = i + at[0], first = corners[v].first + at[1], count = corners[v].count;
   float3 pos = corners[v].pos, nrm = corners[v].normal, outPos = pos, outNrm = nrm;
   if (count > 0 && at[3] != 0)
   {
      float4 real = 0.0, dual = 0.0, firstReal = 0.0;
      float scale = 0.0;
      for (uint k = 0; k < count; k++)
      {
         uint2 inf = influences[first + k];
         uint bone = (inf.x + at[2]) * 3;
         float w = as_type<float>(inf.y);
         float4 r = bones[bone];
         if (k == 0)
            firstReal = r;
         float side = dot(r, firstReal) < 0.0 ? -w : w;
         real += r * side;
         dual += bones[bone + 1] * side;
         scale += bones[bone + 2].x * w;
      }
      float len = max(length(real), 1e-8);
      real /= len;
      dual /= len;
      float3 t = 2.0 * (real.w * dual.xyz - dual.w * real.xyz + cross(real.xyz, dual.xyz)), p = pos * scale;
      outPos = p + 2.0 * cross(real.xyz, cross(real.xyz, p) + real.w * p) + t;
      outNrm = (nrm + 2.0 * cross(real.xyz, cross(real.xyz, nrm) + real.w * nrm)) * (scale < 0.0 ? -1.0 : 1.0);
   }
   else if (count > 0)
   {
      outPos = outNrm = 0.0;
      for (uint k = 0; k < count; k++)
      {
         uint2 inf = influences[first + k];
         uint bone = (inf.x + at[2]) * 3;
         float w = as_type<float>(inf.y);
         float4 r0 = bones[bone], r1 = bones[bone + 1], r2 = bones[bone + 2], p = float4(pos, 1.0);
         outPos += float3(dot(r0, p), dot(r1, p), dot(r2, p)) * w;
         outNrm += float3(dot(r0.xyz, nrm), dot(r1.xyz, nrm), dot(r2.xyz, nrm)) * w;
      }
   }
   float nl = length(outNrm);
   skinned[v * 2] = float4(outPos, 0.0);
   skinned[v * 2 + 1] = float4(nl > 0.0 ? outNrm / nl : outNrm, 0.0);
}
kernel void fill(device const float4 *skinned [[buffer(0)]], device const int4 *which [[buffer(1)]], device float4 *things [[buffer(2)]],
                 device float4 *before [[buffer(3)]], uint i [[thread_position_in_grid]])
{
   int4 w = which[i];
   int t = w.w * 6;
   for (int k = 0; k < 3; k++)
   {
      before[w.w * 3 + k] = things[t + k];
      things[t + 3 + k].xyz = skinned[w[k] * 2 + 1].xyz;
   }
   float3 a = skinned[w.x * 2].xyz;
   things[t].xyz = a;
   things[t + 1].xyz = skinned[w.y * 2].xyz - a;
   things[t + 2].xyz = skinned[w.z * 2].xyz - a;
}

// Corners for the ground of terrain.bm, out of its heights or its water's: which one says the far grid, water, and where
// its corners start; from says the first
kernel void raise(device const float4 *land [[buffer(0)]], device packed_float3 *corners [[buffer(1)]], constant int4 &which [[buffer(2)]],
                  constant int2 &from [[buffer(3)]], constant float2 &cells [[buffer(4)]], uint2 at [[thread_position_in_grid]])
{
   bool far = which.x != 0, water = which.y != 0;
   int2 c = int2(at) + from, q;
   int n = far ? 256 : 1024;
   q = min(c, n - 1);
   float4 p = land[(far ? 1048576 : 0) + q.y * n + q.x];
   float2 place = float2(c - n / 2) * (far ? cells.y : cells.x);
   float z = water ? p.y : p.x;
   if (!far && (c.x == 0 || c.y == 0 || c.x == n || c.y == n))
   {
      if (!water)          // the near grid's edge meets the far grid, and lies a little over it
      {
         float2 f = place / cells.y + 128.0;
         int2 g = min(int2(f), 254);
         f -= float2(g);
         int k = 1048576 + g.y * 256 + g.x;
         z = mix(mix(land[k].x, land[k + 1].x, f.x), mix(land[k + 256].x, land[k + 257].x, f.x), f.y);
      }
      place += (float2(c == n) - float2(c == 0)) * 0.02;
   }
   corners[which.z + c.y * (far ? 256 : 1025) + c.x] = float3(place, z);
}
)M";

// In the tracer, in place of its own walk through the scene's boxes
inline const char *const search = R"M(
instance_acceleration_structure tree;
intersection_function_table<triangle_data, instancing> table;
device const uint *firstOf;     // for each tree: where its list of things starts
device const uint *thingOf;
float4 gl_FragCoord;
int walk(float3 o, float3 d, float tMin, thread float &t, thread float2 &uv, bool shadow)
{
   uv = 0.0;
   landFound = 0;
   // glass has 2 as its mask, the ground 4, and what can be seen through 8
   uint mask = nodeCount == 0 ? 0 : sheerOnly ? 8 : !shadow ? 11 : glassBlocks ? 3 : 1;
   if (landToo)
      mask |= 4;
   if (mask == 0)
      return -1;
   intersector<triangle_data, instancing> finder;
   finder.accept_any_intersection(shadow);
   finder.assume_geometry_type(geometry_type::triangle | geometry_type::bounding_box);
   finder.set_triangle_cull_mode(triangle_cull_mode::back);     // only the ground's: what starts just below it may leave
   auto hit = finder.intersect(ray(o, d, tMin, t), tree, mask, table);
   if (hit.type == intersection_type::none)
      return -1;
   t = hit.distance;
   if (hit.type == intersection_type::triangle)
      uv = hit.triangle_barycentric_coord;
   uint first = firstOf[hit.instance_id];
   if (first >= 0x80000000u)
   {
      landFound = int(first & 7u);
      return shadow ? 0 : -1;
   }
   return shadow ? 0 : int(thingOf[first + hit.primitive_id]);
}
)M";

// GLSL's global variables can't be global in Metal, so all of the shader becomes one struct: its uniforms and textures
// are members, and so are its functions, which are free to use them as before.
inline std::string translate(const std::string &glsl) {
    static const std::regex target("\\b(?:in)?out\\s+(\\w+)\\s+(\\w+)");
    std::istringstream lines(glsl);
    std::string line, constants, body, list = "struct Uniforms\n{\n", args, given, set;
    std::set<std::string> defined;
    std::vector<bool> on{true};
    std::vector<std::string> buffers, outs;
    uniforms.clear(), values.clear(), textureNames.clear();
    while (std::getline(lines, line)) {
        if (const auto c = line.find("//"); c != std::string::npos)
            line.resize(c);
        line.resize(line.find_last_not_of(" \t\r") + 1);
        std::istringstream words(line);
        std::string a, b, c;
        words >> a >> b >> c;
        if (a == "#ifdef" || a == "#ifndef") {
            on.push_back(on.back() && (defined.count(b) > 0) == (a == "#ifdef"));
            continue;
        }
        if (a == "#else" || a == "#endif") {
            const bool was = on.back();
            on.pop_back();
            if (a == "#else")
                on.push_back(on.back() && !was);
            continue;
        }
        if (!on.back())
            continue;
        if (a == "#define")
            defined.insert(b.substr(0, b.find('(')));
        if (a == "uniform") {
            std::string name = c.substr(0, c.find_first_of(";["));
            if (uniforms.count(name))
                continue;
            if (b == "sampler2D") {
                const std::string at = std::to_string(textureNames.size());
                body += "texture2d<float> " + name + ";\n";
                args += "   texture2d<float> " + name + " [[texture(" + at + ")]],\n";
                set += ", " + name + "(" + name + "_)", given += ", " + name;
                textureNames.push_back(name);
                uniforms[name] = {"texture", 0, 0};
            } else if (b == "sampler2DArray") {
                body += "texture2d_array<float> " + name + ";\n";
                args += "   texture2d_array<float> " + name + " [[texture(" + std::to_string(textureNames.size()) + ")]],\n";
                set += ", " + name + "(" + name + "_)", given += ", " + name;
                textureNames.push_back(name);
                uniforms[name] = {"texture", 0, 0};
            } else if (b == "samplerBuffer") {
                body += "device const float4 *" + name + ";\n";
                args += "   device const float4 *" + name + " [[buffer(" + std::to_string(buffers.size() + 1) + ")]],\n";
                set += ", " + name + "(" + name + "_)", given += ", " + name;
                buffers.push_back(name);
                uniforms[name] = {"buffer", 0, 0};
            } else {
                const auto open = c.find('[');
                const int many = open == std::string::npos ? 1 : std::stoi(c.substr(open + 1));
                uniforms[name] = {b, (int)values.size(), many};
                values.resize(values.size() + many);
                list += "   alignas(16) " + b + " " + name + (many > 1 ? "[" + std::to_string(many) + "]" : "") + ";\n";
                body += "constant " + b + (many > 1 ? " *" : " &") + name + ";\n";
                set += ", " + name + "(U." + name + ")";
            }
            continue;
        }
        if (line.rfind("const ", 0) == 0) {
            std::string more;
            while (line.find(';') == std::string::npos && std::getline(lines, more))
                line += "\n" + more;
            if (const auto open = line.find("]("); open != std::string::npos) { // T name[n] = T[n](...);
                line = line.substr(0, line.find('=') + 1) + " {" + line.substr(open + 2);
                line.replace(line.rfind(')'), 1, "}");
            }
            constants += "constant " + line.substr(6) + "\n";
            continue;
        }
        if (a.rfind("layout(", 0) == 0) {
            const std::string name = line.substr(line.rfind(' ') + 1, line.rfind(';') - line.rfind(' ') - 1);
            outs.push_back(name);
            body += "vec4 " + name + ";\n";
            continue;
        }
        if (line.rfind("void main()", 0) == 0)
            line = "void run()";
        else if (line.find("out ") != std::string::npos)
            line = std::regex_replace(line, target, "thread $1 &$2");
        body += line + "\n";
    }
    textures = (int)textureNames.size();
    bufferNames = buffers;
    std::string made = args; // the constructor's arguments: the same without their places, named with a _
    made = std::regex_replace(made, std::regex("(\\w+) \\[\\[\\w+\\(\\d+\\)\\]\\]"), "$1_");
    const int n = (int)buffers.size() + 1;
    const auto at = [&](int k) { return " [[buffer(" + std::to_string(n + k) + ")]]"; };
    std::string s = std::string(before) + constants + list + "};\nstruct Tracer\n{\n" + body + search + "Tracer(constant Uniforms &U,\n" + made +
                    "   instance_acceleration_structure tree_, intersection_function_table<triangle_data, instancing> table_, device const uint *firstOf_, "
                    "device const uint *thingOf_)\n   : tree(tree_), table(table_), firstOf(firstOf_), thingOf(thingOf_)" +
                    set + " {}\n};\nkernel void trace(uint2 at [[thread_position_in_grid]], constant Uniforms &U [[buffer(0)]],\n" + args;
    for (size_t i = 0; i < outs.size(); i++)
        s += "   texture2d<float, access::write> to" + std::to_string(i) + " [[texture(" + std::to_string(textures + i) + ")]],\n";
    s += "   instance_acceleration_structure tree" + at(0) + ",\n   intersection_function_table<triangle_data, instancing> table" + at(1) +
         ",\n   device const uint *firstOf" + at(2) + ", device const uint *thingOf" + at(3) + ")\n{\n   Tracer t(U" + given +
         ", tree, table, firstOf, thingOf);\n   t.gl_FragCoord = float4(float2(at) + 0.5, 0.0, 1.0);\n   t.run();\n";
    for (size_t i = 0; i < outs.size(); i++)
        s += "   to" + std::to_string(i) + ".write(t." + outs[i] + ", at);\n";
    return s + "}\n";
}

//--- The scene's trees ------------------------------------------------------------------------------------------------

inline void finishAll() {
    for (id &r : running)
        if (r) {
            call<void>(r, "waitUntilCompleted");
            drop(r);
        }
}
inline void start(id desc, id &tree, id &scratch) { // makes a tree, and room to work on it
    const TreeSizes s = call<TreeSizes>(device, "accelerationStructureSizesWithDescriptor:", desc);
    tree = call(device, "newAccelerationStructureWithSize:", s.tree);
    scratch = call(device, "newBufferWithLength:options:", std::max({s.build, s.refit, 16ul}), 32ul);
}
inline void build(id encoder, id desc, id tree, id scratch) {
    call<void>(encoder, "buildAccelerationStructure:descriptor:scratchBuffer:scratchBufferOffset:", tree, desc, scratch, 0ul);
}
inline void clearTrees() {
    for (Group &g : groups)
        drop(g.tree), drop(g.scratch), drop(g.desc), drop(g.shape);
    groups.clear(), firsts.clear();
    drop(balls), drop(thingOf);
    overChanged = true;
}

inline bool buildTrees() {
    finishAll();
    clearTrees();
    // balls come first, as ballHit has a list of only them
    const int still = thingCount - moverCount;
    for (int kind : {1, 3, 9, 0, 2, 8}) {
        Group g{kind, -1, {}};
        for (int i = 0; i < still; i++)
            if ((int(things[i].b.w) & 11) == kind)
                g.things.push_back(i);
        groups.push_back(g);
    }
    for (size_t a = 0; a < actors.size(); a++)
        for (int kind : {0, 2, 8}) {
            Group g{kind, (int)a, {}};
            for (int i = actors[a].thing; i < actors[a].thing + actors[a].things; i++)
                if ((int(things[i].b.w) & 10) == kind)
                    g.things.push_back(i);
            groups.push_back(g);
        }
    groups.erase(std::remove_if(groups.begin(), groups.end(), [](const Group &g) { return g.things.empty(); }), groups.end());
    if (groups.empty())
        return true;

    std::vector<uint32_t> all;
    std::vector<F4> round;
    id commands = call(queue, "commandBuffer");
    id e = call(commands, "accelerationStructureCommandEncoder");
    for (Group &g : groups) {
        firsts.push_back((uint32_t)all.size());
        all.insert(all.end(), g.things.begin(), g.things.end());
        const char *type = g.kind & 1 ? "MTLAccelerationStructureBoundingBoxGeometryDescriptor" : "MTLAccelerationStructureTriangleGeometryDescriptor";
        g.shape = call(call(id(objc_getClass(type)), "descriptor"), "retain");
        call<void>(g.shape, "setOpaque:", !(g.kind & 1));
        std::vector<float> places;
        std::vector<uint32_t> corners;
        for (uint32_t i : g.things) {
            const Thing &t = things[i];
            const F4 &a = t.a, &b = t.b, &c = t.c;
            if (g.kind & 1) {
                round.push_back({a.x, a.y, a.z, b.x});
                places.insert(places.end(), {a.x - b.x, a.y - b.x, a.z - b.x, a.x + b.x, a.y + b.x, a.z + b.x});
            } else if (g.actor < 0)
                places.insert(places.end(), {a.x, a.y, a.z, a.x + b.x, a.y + b.y, a.z + b.z, a.x + c.x, a.y + c.y, a.z + c.z});
            else
                corners.insert(corners.end(), &which[(i - still) * 4], &which[(i - still) * 4] + 3);
        }
        id data = g.actor < 0 ? buffer(places.data(), places.size() * 4) : buffer(corners.data(), corners.size() * 4);
        if (g.kind & 1) {
            call<void>(g.shape, "setBoundingBoxBuffer:", data);
            call<void>(g.shape, "setBoundingBoxStride:", 24ul);
            call<void>(g.shape, "setBoundingBoxCount:", (unsigned long)g.things.size());
        } else {
            call<void>(g.shape, "setTriangleCount:", (unsigned long)g.things.size());
            call<void>(g.shape, "setVertexBuffer:", g.actor < 0 ? data : moved);
            call<void>(g.shape, "setVertexStride:", g.actor < 0 ? 12ul : 32ul);
            if (g.actor >= 0) {
                call<void>(g.shape, "setIndexBuffer:", data);
                call<void>(g.shape, "setIndexType:", 1ul); // 32 bits
            }
        }
        drop(data);
        g.desc = call(call(id(objc_getClass("MTLPrimitiveAccelerationStructureDescriptor")), "descriptor"), "retain");
        call<void>(g.desc, "setGeometryDescriptors:", call(id(objc_getClass("NSArray")), "arrayWithObject:", g.shape));
        if (g.actor >= 0)
            call<void>(g.desc, "setUsage:", 1ul); // can be fitted again
        start(g.desc, g.tree, g.scratch);
        if (!g.tree)
            return failed("No memory for the scene's tree", nil);
        build(e, g.desc, g.tree, g.scratch);
    }
    call<void>(e, "endEncoding");
    balls = buffer(round.data(), round.size() * 16), thingOf = buffer(all.data(), all.size() * 4);
    call<void>(commands, "commit");
    call<void>(commands, "waitUntilCompleted");
    if (id bad = call(commands, "error"))
        return failed("The scene's tree", bad);
    return true;
}

// The tree over all trees: the things' and the ground's
inline void makeOver() {
    overChanged = false;
    drop(over), drop(overDesc), drop(overScratch), drop(firstOf);
    std::vector<uint32_t> first = firsts;
    std::vector<Instance> instances;
    std::vector<id> trees;
    const auto add = [&](id tree, uint32_t mask, uint32_t options) {
        Instance n = {};
        n.turn[0][0] = n.turn[1][1] = n.turn[2][2] = 1;
        n.options = options, n.mask = mask, n.tree = (uint32_t)trees.size();
        instances.push_back(n), trees.push_back(tree);
    };
    for (const Group &g : groups)
        add(g.tree, g.kind & 10 ? g.kind & 10 : 1, 1); // 1: seen from both sides
    for (int i = 0; i < PIECES; i++)
        if (pieces[i].tree && pieces[i].shown) {
            add(pieces[i].tree, 4, 0);
            first.push_back(0x80000000u + (i < FAR_GROUND ? 1 + i / (AROW * AROW) : 3 + i - FAR_GROUND)); // as landWalk says it
        }
    if (trees.empty())
        return;
    firstOf = buffer(first.data(), first.size() * 4);
    overDesc = call(call(id(objc_getClass("MTLInstanceAccelerationStructureDescriptor")), "descriptor"), "retain");
    call<void>(overDesc, "setInstancedAccelerationStructures:", call(id(objc_getClass("NSArray")), "arrayWithObjects:count:", trees.data(), (unsigned long)trees.size()));
    call<void>(overDesc, "setInstanceCount:", (unsigned long)instances.size());
    id places = buffer(instances.data(), instances.size() * sizeof(Instance));
    call<void>(overDesc, "setInstanceDescriptorBuffer:", places);
    drop(places);
    start(overDesc, over, overScratch);
    if (balls)
        call<void>(table, "setBuffer:offset:atIndex:", balls, 0ul, 0ul);
    call<void>(table, "setBuffer:offset:atIndex:", firstOf, 0ul, 1ul);
}

inline void fitTrees(id commands) { // the characters' trees, to where their corners are now
    id e = call(commands, "accelerationStructureCommandEncoder");
    for (Group &g : groups)
        if (g.actor >= 0)
            call<void>(e, "refitAccelerationStructure:descriptor:destination:scratchBuffer:scratchBufferOffset:", g.tree, g.desc, id(nil), g.scratch, 0ul);
    call<void>(e, "endEncoding");
}

//--- The ground -------------------------------------------------------------------------------------------------------

// Which pieces differ, before new numbers are copied over the old ones
inline void compareGround(const F4 *old, const F4 *now, int from, int to, bool all) {
    for (int k = from; k < std::min(to, FAR_POINTS + 256 * 256);) { // up to 128 points of a row at a time
        const bool far = k >= FAR_POINTS;
        const int end = std::min(to, k / ACROSS * ACROSS + ACROSS), i = k % 1024 / ACROSS, row = k / 1024;
        bool ground = all, water = all, much = all;
        for (int p = k; p < end; p++)
            ground |= old[p].x != now[p].x, water |= old[p].y != now[p].y, much |= std::abs(old[p].x - now[p].x) > .03f;
        if (far) {
            pieces[FAR_GROUND].changed |= ground, pieces[FAR_WATER].changed |= water, pieces[FAR_WATER].look |= ground || water;
            pieces[FAR_GROUND].much = pieces[FAR_WATER].much = true;
            if (ground) // the near grid's edge follows
                for (int a = 0; a < AROW; a++)
                    for (int p : {a, (AROW - 1) * AROW + a, a * AROW, a * AROW + AROW - 1})
                        pieces[p].changed = pieces[p].much = true;
        } else if (ground || water)
            for (int y = std::max(row - 1, 0) / ACROSS; y <= row / ACROSS; y++) // the first of a piece is the last of the one before
                for (int x = k % ACROSS ? i : std::max(i - 1, 0); x <= i; x++) {
                    Piece &over = pieces[AROW * AROW + y * AROW + x];
                    Piece &under = pieces[y * AROW + x];
                    under.changed |= ground, under.now |= ground, under.much |= much;
                    over.changed |= water, over.look = over.much = true;
                }
        k = end;
    }
}

// Is there water above the ground? Without it a piece needs no tree
inline bool isWet(const F4 *p, int piece) {
    const bool far = piece == FAR_WATER;
    const int n = far ? 256 : 1024, many = far ? 256 : ACROSS + 1, q = far ? 0 : piece - AROW * AROW;
    for (int y = q / AROW * ACROSS; y < std::min(n, q / AROW * ACROSS + many); y++)
        for (int x = q % AROW * ACROSS; x < std::min(n, q % AROW * ACROSS + many); x++) {
            const F4 &a = p[(far ? FAR_POINTS : 0) + y * n + x];
            if (a.y > a.x)
                return true;
        }
    return false;
}

// Makes the ground's triangles follow its numbers. Trees are made once, and then only fitted to where their corners went.
inline bool raiseGround(id commands) {
    std::vector<int> todo;
    const F4 *now = call<const F4 *>(land, "contents");
    for (int i = 0; i < PIECES; i++) {
        Piece &p = pieces[i];
        const bool water = i == FAR_WATER || (i >= AROW * AROW && i < FAR_GROUND);
        const bool shown = !water || (p.look ? isWet(now, i) : p.shown);
        overChanged |= shown != p.shown;
        p.shown = shown, p.look = false;
        // Falling snow changes a piece a little in several pictures, then leaves it alone for a while: once is enough
        const bool wait = p.tree && p.now && !p.much && p.waits < 4;
        p.now = false;
        if (wait)
            p.waits++;
        else if (shown && (p.changed || !p.tree)) // a hidden one waits until it's needed
            todo.push_back(i), p.changed = p.much = false, p.waits = 0;
    }
    if (todo.empty())
        return true;

    if (!raised) {
        raised = call(device, "newBufferWithLength:options:", (2ul * 1025 * 1025 + 2 * 256 * 256) * 12, 32ul);
        std::vector<uint32_t> inner, outer;
        const auto cell = [](std::vector<uint32_t> &to, uint32_t a, uint32_t wide) { to.insert(to.end(), {a, a + 1, a + wide, a + 1, a + wide + 1, a + wide}); };
        for (int y = 0; y < ACROSS; y++)
            for (int x = 0; x < ACROSS; x++)
                cell(inner, y * 1025 + x, 1025);
        for (int y = 0; y < 255; y++)
            for (int x = 0; x < 255; x++)
                if (std::min(x, y) < 112 || std::max(x, y) >= 144) // the near grid is there
                    cell(outer, y * 256 + x, 256);
        innerCorners = buffer(inner.data(), inner.size() * 4), outerCorners = buffer(outer.data(), outer.size() * 4);
        outerCount = outer.size() / 3;
    }
    const float *shape = &values[uniforms["landShape"].slot].x;
    id e = call(commands, "computeCommandEncoder");
    call<void>(e, "setComputePipelineState:", raiser);
    call<void>(e, "setBuffer:offset:atIndex:", land, 0ul, 0ul);
    call<void>(e, "setBuffer:offset:atIndex:", raised, 0ul, 1ul);
    call<void>(e, "setBytes:length:atIndex:", (const void *)shape, 8ul, 4ul);
    const auto start = [](int i) { return i < AROW * AROW ? 0 : i < FAR_GROUND ? 1025 * 1025 : 2 * 1025 * 1025 + (i - FAR_GROUND) * 256 * 256; };
    for (int i : todo) {
        const bool far = i >= FAR_GROUND;
        const int which[4] = {far, i == FAR_WATER || (!far && i >= AROW * AROW), start(i), 0};
        const int from[2] = {far ? 0 : i % AROW * ACROSS, far ? 0 : i / AROW % AROW * ACROSS};
        const unsigned long many = far ? 256 : ACROSS + 1;
        call<void>(e, "setBytes:length:atIndex:", (const void *)which, 16ul, 2ul);
        call<void>(e, "setBytes:length:atIndex:", (const void *)from, 8ul, 3ul);
        call<void>(e, "dispatchThreads:threadsPerThreadgroup:", Grid{many, many, 1}, Grid{8, 8, 1});
    }
    call<void>(e, "endEncoding");

    e = call(commands, "accelerationStructureCommandEncoder");
    unsigned long at = 0;
    for (int i : todo) {
        Piece &p = pieces[i];
        const bool far = i >= FAR_GROUND;
        if (!p.tree) {
            p.shape = call(call(id(objc_getClass("MTLAccelerationStructureTriangleGeometryDescriptor")), "descriptor"), "retain");
            call<void>(p.shape, "setOpaque:", true);
            call<void>(p.shape, "setVertexBuffer:", raised);
            call<void>(p.shape, "setVertexBufferOffset:", (start(i) + (far ? 0ul : i / AROW % AROW * ACROSS * 1025 + i % AROW * ACROSS)) * 12ul);
            call<void>(p.shape, "setVertexStride:", 12ul);
            call<void>(p.shape, "setIndexBuffer:", far ? outerCorners : innerCorners);
            call<void>(p.shape, "setIndexType:", 1ul);
            call<void>(p.shape, "setTriangleCount:", far ? outerCount : ACROSS * ACROSS * 2ul);
            p.desc = call(call(id(objc_getClass("MTLPrimitiveAccelerationStructureDescriptor")), "descriptor"), "retain");
            call<void>(p.desc, "setGeometryDescriptors:", call(id(objc_getClass("NSArray")), "arrayWithObject:", p.shape));
            call<void>(p.desc, "setUsage:", 1ul); // can be fitted again
            id scratch = nil;
            phm::start(p.desc, p.tree, scratch);
            if (!p.tree)
                return failed("No memory for the ground's tree", nil);
            build(e, p.desc, p.tree, scratch);
            drop(scratch); // the command keeps it
            overChanged = true;
            continue;
        }
        if (!fitScratch) { // room for all of them at once, so none has to wait
            fitSize = (call<TreeSizes>(device, "accelerationStructureSizesWithDescriptor:", pieces[FAR_GROUND].desc).refit + 255) / 256 * 256;
            fitSize = std::max(fitSize, (call<TreeSizes>(device, "accelerationStructureSizesWithDescriptor:", pieces[0].desc).refit + 255) / 256 * 256);
            fitScratch = call(device, "newBufferWithLength:options:", std::max(fitSize, 256ul) * PIECES, 32ul);
        }
        call<void>(e, "refitAccelerationStructure:descriptor:destination:scratchBuffer:scratchBufferOffset:", p.tree, p.desc, id(nil), fitScratch, fitSize * at++);
    }
    call<void>(e, "endEncoding");
    overStale = true;
    return true;
}

inline void moveActors(id commands) { // bends the characters with their bones, and puts their corners into the triangles
    id e = call(commands, "computeCommandEncoder");
    const auto give = [&](id b, unsigned long at) { call<void>(e, "setBuffer:offset:atIndex:", b, 0ul, at); };
    call<void>(e, "setComputePipelineState:", skinner);
    give(corners, 0), give(influences, 1), give(bones, 2), give(moved, 3);
    for (const Actor &a : actors) {
        const int at[4] = {a.corner, a.influence, a.bone, dual};
        call<void>(e, "setBytes:length:atIndex:", (const void *)at, 16ul, 4ul);
        call<void>(e, "dispatchThreads:threadsPerThreadgroup:", Grid{(unsigned long)a.corners, 1, 1}, Grid{64, 1, 1});
    }
    call<void>(e, "setComputePipelineState:", filler);
    give(moved, 0), give(movers, 1), give(thingsNow, 2), give(thingsBefore, 3);
    for (int i = 0; i < passes; i++)
        call<void>(e, "dispatchThreads:threadsPerThreadgroup:", Grid{(unsigned long)moverCount, 1, 1}, Grid{64, 1, 1});
    call<void>(e, "endEncoding");
}

inline bool prepare(const char *glsl) {
    device = MTLCreateSystemDefaultDevice();
    if (!device || !call<bool>(device, "supportsRaytracing") || !call<bool>(device, "supportsFamily:", 1009l)) // Apple's 9th: M3 and later
        return failed("No ray tracing hardware", nil);
    queue = call(device, "newCommandQueue");
    id e = nil;
    id library = call(device, "newLibraryWithSource:options:error:", text(translate(glsl).c_str()), id(nil), &e);
    if (!library)
        return failed("Metal shader", e);
    id main = call(library, "newFunctionWithName:", text("trace")), hit = call(library, "newFunctionWithName:", text("ballHit"));
    id linked = call(id(objc_getClass("MTLLinkedFunctions")), "linkedFunctions");
    call<void>(linked, "setFunctions:", call(id(objc_getClass("NSArray")), "arrayWithObject:", hit));
    id d = make("MTLComputePipelineDescriptor");
    call<void>(d, "setComputeFunction:", main);
    call<void>(d, "setLinkedFunctions:", linked);
    pipeline = call(device, "newComputePipelineStateWithDescriptor:options:reflection:error:", d, 0ul, (id *)nullptr, &e);
    if (!pipeline)
        return failed("Metal shader", e);
    id t = make("MTLIntersectionFunctionTableDescriptor");
    call<void>(t, "setFunctionCount:", 1ul);
    table = call(pipeline, "newIntersectionFunctionTableWithDescriptor:", t);
    call<void>(table, "setFunction:atIndex:", call(pipeline, "functionHandleWithFunction:", hit), 0ul);
    id skin = call(library, "newFunctionWithName:", text("skin")), fill = call(library, "newFunctionWithName:", text("fill")),
       raise = call(library, "newFunctionWithName:", text("raise"));
    skinner = call(device, "newComputePipelineStateWithFunction:error:", skin, &e);
    filler = call(device, "newComputePipelineStateWithFunction:error:", fill, &e);
    raiser = call(device, "newComputePipelineStateWithFunction:error:", raise, &e);
    if (!skinner || !filler || !raiser)
        return failed("Metal shader", e);
    makePictures(1, 1);
    drop(d), drop(t), drop(main), drop(hit), drop(skin), drop(fill), drop(raise), drop(library);
    return true;
}
} // namespace phm

// Makes everything ready, with the tracer's GLSL. 0 if this computer can't, phmError$ says why.
inline int32_t phmStart(const char *glsl) {
    phm::Pool pool;
    return phm::prepare(glsl) ? -1 : 0;
}
inline const char *phmError() { return phm::error.c_str(); }

// A picture both can use. It becomes the content of the GL_TEXTURE_RECTANGLE bound now. 0 to 4 are what the tracer reads:
// transmittance, sky view, probe, cloud shadow, cloud sky; 5 to 7 and 8 to 10 what it writes: light, guide, albedo.
inline int32_t phmShare(int32_t place, int32_t w, int32_t h, int32_t whole) {
    phm::Pool pool;
    const int32_t bytes = whole ? 16 : 8, format = whole ? 'RGfA' : 'RGhA', row = (int32_t)IOSurfaceAlignProperty(kIOSurfaceBytesPerRow, (size_t)w * bytes);
    const void *keys[] = {kIOSurfaceWidth, kIOSurfaceHeight, kIOSurfaceBytesPerElement, kIOSurfaceBytesPerRow, kIOSurfacePixelFormat};
    const int32_t numbers[] = {w, h, bytes, row, format};
    const void *made[5];
    for (int i = 0; i < 5; i++)
        made[i] = CFNumberCreate(nullptr, kCFNumberSInt32Type, &numbers[i]);
    CFDictionaryRef d = CFDictionaryCreate(nullptr, keys, made, 5, &kCFTypeDictionaryKeyCallBacks, &kCFTypeDictionaryValueCallBacks);
    IOSurfaceRef s = IOSurfaceCreate(d);
    CFRelease(d);
    for (const void *n : made)
        CFRelease(n);
    if (!s)
        return phm::failed("No shared picture", nil);
    id t = phm::call(id(objc_getClass("MTLTextureDescriptor")), "texture2DDescriptorWithPixelFormat:width:height:mipmapped:", whole ? 125ul : 115ul, (unsigned long)w,
                     (unsigned long)h, false);
    phm::call<void>(t, "setUsage:", 3ul);
    phm::drop(phm::surfaceTex[place]);
    phm::surfaceTex[place] = phm::call(phm::device, "newTextureWithDescriptor:iosurface:plane:", t, s, 0ul);
    const CGLError e = CGLTexImageIOSurface2D(CGLGetCurrentContext(), 0x84F5, whole ? 0x8814 : 0x881A, w, h, 0x1908, whole ? 0x1406 : 0x140B, s, 0);
    CFRelease(s);
    if (e != kCGLNoError || !phm::surfaceTex[place])
        return phm::failed("OpenGL and Metal can't share a picture", nil);
    return -1;
}

// A new scene. The last things of it move; phmModel and phmActor say how.
inline void phmScene(uintptr_t thingsAt, int32_t count, int32_t movers, uintptr_t whichAt, int32_t corners, int32_t influences, uintptr_t matsAt, int32_t matCount) {
    const auto t = reinterpret_cast<const phm::Thing *>(thingsAt);
    const auto w = reinterpret_cast<const int *>(whichAt);
    phm::Pool pool;
    phm::finishAll();
    phm::things.assign(t, t + count);
    phm::which.assign(w, w + movers * 4);
    phm::thingCount = count, phm::moverCount = movers;
    phm::actors.clear();
    for (id *b : {&phm::mats, &phm::thingsNow, &phm::thingsBefore, &phm::moved, &phm::movers, &phm::corners, &phm::influences})
        phm::drop(*b);
    phm::mats = phm::buffer((const void *)matsAt, matCount * 112ul);
    phm::thingsNow = phm::buffer(t, count * 96ul);
    phm::thingsBefore = phm::buffer(nullptr, movers ? count * 48ul : 0);
    phm::moved = phm::buffer(nullptr, corners * 32ul);
    phm::movers = phm::buffer(w, movers * 16ul);
    phm::corners = phm::buffer(nullptr, corners * 32ul), phm::influences = phm::buffer(nullptr, influences * 8ul);
    phm::rebuild = true;
}
// Other materials for the same scene
inline void phmMats(uintptr_t matsAt, int32_t matCount) {
    phm::Pool pool;
    phm::drop(phm::mats); // the graphics card keeps the last ones as long as it needs them
    phm::mats = phm::buffer((const void *)matsAt, matCount * 112ul);
}
// Room for the pictures of materials, all of them as big; then each of them; and -1 when that's all
inline void phmPictures(int32_t size, int32_t count) {
    phm::Pool pool;
    phm::makePictures(count > 0 ? size : 1, std::max(count, 1));
}
inline void phmPicture(int32_t which, uintptr_t pixels) {
    phm::Pool pool;
    const unsigned long size = phm::call<unsigned long>(phm::pictures, "width");
    if (which >= 0) {
        phm::call<void>(phm::pictures, "replaceRegion:mipmapLevel:slice:withBytes:bytesPerRow:bytesPerImage:", phm::Region{0, 0, 0, size, size, 1}, 0ul,
                        (unsigned long)which, (const void *)pixels, size * 4, size * size * 4);
        return;
    }
    if (size == 1)
        return;
    id commands = phm::call(phm::queue, "commandBuffer"), e = phm::call(commands, "blitCommandEncoder"); // and smaller and smaller copies
    phm::call<void>(e, "generateMipmapsForTexture:", phm::pictures);
    phm::call<void>(e, "endEncoding");
    phm::call<void>(commands, "commit");
}
// A character: its triangles, and its model's corners and influences, which go to a place of their own
inline void phmActor(int32_t thing, int32_t things, int32_t corner, int32_t corners, uintptr_t cornersAt, int32_t influence, int32_t influences,
                     uintptr_t influencesAt, int32_t bone) {
    phm::actors.push_back({thing, things, corner, corners, influence, bone});
    memcpy(phm::call<char *>(phm::corners, "contents") + corner * 32l, (const void *)cornersAt, corners * 32ul);
    memcpy(phm::call<char *>(phm::influences, "contents") + influence * 8l, (const void *)influencesAt, influences * 8ul);
}
// How the characters' bones are now. passes: 2 if where they were before doesn't count
inline void phmMove(uintptr_t bonesAt, int32_t count, int32_t dualQuat, int32_t passes) {
    phm::Pool pool;
    phm::drop(phm::bones); // the graphics card keeps the last ones as long as it needs them
    phm::bones = phm::buffer((const void *)bonesAt, count * 48ul);
    phm::dual = dualQuat, phm::passes = passes;
}

// A part of the ground's numbers, four together: from and count say which
inline void phmLand(uintptr_t numbers, int32_t from, int32_t count, int32_t total) {
    phm::Pool pool;
    const bool all = !phm::land;
    if (all)
        phm::land = phm::buffer(nullptr, total * 16ul);
    phm::compareGround(phm::call<const phm::F4 *>(phm::land, "contents"), (const phm::F4 *)numbers, from, from + count, all);
    memcpy(phm::call<char *>(phm::land, "contents") + from * 16l, (const char *)numbers + from * 16l, count * 16ul);
}

inline void phmSet(const char *name, float x, float y, float z, float w) {
    const auto u = phm::uniforms.find(name);
    if (u == phm::uniforms.end() || !u->second.many)
        return;
    phm::F4 v = {x, y, z, w};
    if (u->second.type == "int") {
        const int32_t n = (int32_t)x;
        memcpy(&v.x, &n, 4);
    }
    phm::values[u->second.slot] = v;
}
inline void phmSetMany(const char *name, uintptr_t from, int32_t count) {
    const auto u = phm::uniforms.find(name);
    if (u != phm::uniforms.end())
        memcpy(&phm::values[u->second.slot], (const void *)from, std::min(count, u->second.many) * 16ul);
}

// Traces a picture into the first or second three shared pictures; the others are the last frame's. 0 if that failed.
inline int32_t phmTrace(int32_t now, int32_t w, int32_t h) {
    using namespace phm;
    Pool pool;
    if (timed && call<unsigned long>(timed, "status") >= 4) { // finished
        if (id bad = call(timed, "error"))
            return failed("Metal", bad);
        milliseconds = (call<double>(timed, "GPUEndTime") - call<double>(timed, "GPUStartTime")) * 1000;
        drop(timed);
    }
    id &last = running[++frame % 3];
    if (last) // no more than three pictures at a time. The program stands still during SUB _GL, so this mustn't take long.
        call<void>(last, "waitUntilCompleted");
    drop(last);
    id commands = call(queue, "commandBuffer");
    if (passes)
        moveActors(commands);
    if (rebuild) {
        call<void>(commands, "commit"); // the trees are made around the characters
        if (!buildTrees())
            return 0;
        rebuild = false;
        commands = call(queue, "commandBuffer");
    } else if (passes)
        fitTrees(commands), overStale = true;
    passes = 0;
    if (land && !raiseGround(commands))
        return 0;
    if (overChanged)
        makeOver(), overStale = true;
    if (overStale && over) {
        id e = call(commands, "accelerationStructureCommandEncoder");
        build(e, overDesc, over, overScratch);
        call<void>(e, "endEncoding");
    }
    overStale = false;
    id e = call(commands, "computeCommandEncoder");
    call<void>(e, "setComputePipelineState:", pipeline);
    call<void>(e, "setBytes:length:atIndex:", (const void *)values.data(), (unsigned long)values.size() * 16, 0ul);
    const auto give = [&](id b, unsigned long at) { call<void>(e, "setBuffer:offset:atIndex:", b, 0ul, at); };
    for (size_t i = 0; i < bufferNames.size(); i++) { // the hardware has its own nodes
        const std::string &name = bufferNames[i];
        give(name == "thingTex" ? thingsNow : name == "beforeTex" ? thingsBefore : name == "landTex" && land ? land : mats, i + 1);
    }
    const unsigned long at = bufferNames.size() + 1;
    if (over) {
        call<void>(e, "setAccelerationStructure:atBufferIndex:", over, at);
        for (Group &g : groups)
            call<void>(e, "useResource:usage:", g.tree, 1ul);
        for (Piece &p : pieces)
            if (p.tree && p.shown)
                call<void>(e, "useResource:usage:", p.tree, 1ul);
        // Metal doesn't see by itself what ballHit reads
        if (balls)
            call<void>(e, "useResource:usage:", balls, 1ul);
        call<void>(e, "useResource:usage:", firstOf, 1ul);
        give(firstOf, at + 2), give(thingOf ? thingOf : firstOf, at + 3);
    }
    call<void>(e, "setIntersectionFunctionTable:atBufferIndex:", table, at + 1);
    const int old = 5 + (1 - now) * 3;
    const std::map<std::string, int> places = {{"transmittanceTex", 0}, {"skyViewTex", 1},  {"probeTex", 2},      {"cloudShadowTex", 3},
                                               {"cloudSkyTex", 4},      {"oldAccumTex", old}, {"oldGuideTex", old + 1}, {"oldAlbedoTex", old + 2}};
    for (int i = 0; i < textures; i++) {
        const auto p = places.find(textureNames[i]);
        call<void>(e, "setTexture:atIndex:", textureNames[i] == "pictureTex" ? pictures : surfaceTex[p == places.end() ? 0 : p->second], (unsigned long)i);
    }
    for (int i = 0; i < 3; i++)
        call<void>(e, "setTexture:atIndex:", surfaceTex[5 + now * 3 + i], (unsigned long)(textures + i));
    call<void>(e, "dispatchThreads:threadsPerThreadgroup:", Grid{(unsigned long)w, (unsigned long)h, 1}, Grid{8, 8, 1});
    call<void>(e, "endEncoding");
    call<void>(commands, "commit");
    call<void>(commands, "waitUntilScheduled"); // from here on OpenGL's reading comes after the writing
    last = call(commands, "retain");
    if (!timed)
        timed = call(commands, "retain");
    return -1;
}
inline double phmTime() { return phm::milliseconds; } // of a picture on the graphics card, in ms

#else // not a Mac with Apple's processor

inline int32_t phmStart(const char *) { return 0; }
inline const char *phmError() { return "No ray tracing hardware for Photon here"; }
inline int32_t phmShare(int32_t, int32_t, int32_t, int32_t) { return 0; }
inline void phmScene(uintptr_t, int32_t, int32_t, uintptr_t, int32_t, int32_t, uintptr_t, int32_t) {}
inline void phmMats(uintptr_t, int32_t) {}
inline void phmPictures(int32_t, int32_t) {}
inline void phmPicture(int32_t, uintptr_t) {}
inline void phmActor(int32_t, int32_t, int32_t, int32_t, uintptr_t, int32_t, int32_t, uintptr_t, int32_t) {}
inline void phmMove(uintptr_t, int32_t, int32_t, int32_t) {}
inline void phmLand(uintptr_t, int32_t, int32_t, int32_t) {}
inline void phmSet(const char *, float, float, float, float) {}
inline void phmSetMany(const char *, uintptr_t, int32_t) {}
inline int32_t phmTrace(int32_t, int32_t, int32_t) { return 0; }
inline double phmTime() { return 0; }
#endif
