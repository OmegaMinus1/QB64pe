// How fast is the Mac's ray tracing hardware for Photon's scenes? Traces the scene of 4_character.bas both ways and
// prints the graphics card's time for each. Copyright (c) 2026 Matthew A Motsinger. MIT License, see ../SOURCES.md.
//
//   in the folder above: ../../qb64pe -x export_scene.bas && ./export_scene, then here:
//   clang++ -std=c++20 -O2 -fobjc-arc raytest.mm -framework Metal -framework Foundation -framework CoreGraphics -framework ImageIO -o raytest
//   ./raytest
#import <CoreGraphics/CoreGraphics.h>
#import <Foundation/Foundation.h>
#import <ImageIO/ImageIO.h>
#import <Metal/Metal.h>
#include <algorithm>
#include <cmath>
#include <cstdio>
#include <vector>

struct Header { int things, nodes, mats, movers, corners, influences, bones, actors, lamps, ground, frames, pad; };
struct Actor { int firstThing, things, firstCorner, corners, firstInfluence, firstBone, pad[2]; };
struct F4 { float x, y, z, w; };
struct Thing { F4 a, b, c, n[3]; };
struct Uniforms {
    F4 eye, forward, right, up, light, sun, sky, horizon;
    uint32_t width, height, frame, samples;
    int32_t bounces, ground, lamps, firstMover;
    float history, pad[3];
};
struct Box { float lo[3], hi[3]; };

static id<MTLDevice> dev;
static id<MTLCommandQueue> queue;
[[noreturn]] static void fail(const char *what, NSError *e = nil) {
    printf("%s: %s\n", what, e ? e.localizedDescription.UTF8String : "failed");
    exit(1);
}
static id<MTLBuffer> buffer(const void *p, size_t n) {
    id<MTLBuffer> b = [dev newBufferWithLength:std::max<size_t>(n, 16) options:MTLResourceStorageModeShared];
    memcpy(b.contents, p, n);
    return b;
}
static double finish(id<MTLCommandBuffer> c) { // its time on the graphics card, in ms
    [c commit];
    [c waitUntilCompleted];
    if (c.error)
        fail("Graphics card", c.error);
    return (c.GPUEndTime - c.GPUStartTime) * 1000;
}
static double middle(std::vector<double> v) {
    std::sort(v.begin(), v.end());
    return v[v.size() / 2];
}

struct Tree {
    id<MTLAccelerationStructure> as;
    id<MTLBuffer> scratch;
    MTLAccelerationStructureDescriptor *desc;
};
static Tree build(MTLAccelerationStructureDescriptor *d) {
    Tree t;
    MTLAccelerationStructureSizes s = [dev accelerationStructureSizesWithDescriptor:d];
    t.desc = d;
    t.as = [dev newAccelerationStructureWithSize:s.accelerationStructureSize];
    t.scratch = [dev newBufferWithLength:std::max<NSUInteger>({s.buildScratchBufferSize, s.refitScratchBufferSize, 16}) options:MTLResourceStorageModePrivate];
    id<MTLCommandBuffer> c = [queue commandBuffer];
    id<MTLAccelerationStructureCommandEncoder> e = [c accelerationStructureCommandEncoder];
    [e buildAccelerationStructure:t.as descriptor:d scratchBuffer:t.scratch scratchBufferOffset:0];
    [e endEncoding];
    finish(c);
    return t;
}

static void save(id<MTLTexture> from, const char *file) {
    const size_t w = from.width, h = from.height;
    MTLTextureDescriptor *td = [MTLTextureDescriptor texture2DDescriptorWithPixelFormat:from.pixelFormat width:w height:h mipmapped:NO];
    td.storageMode = MTLStorageModeShared;
    id<MTLTexture> tex = [dev newTextureWithDescriptor:td];
    id<MTLCommandBuffer> cb = [queue commandBuffer];
    id<MTLBlitCommandEncoder> b = [cb blitCommandEncoder];
    [b copyFromTexture:from toTexture:tex];
    [b endEncoding];
    finish(cb);
    std::vector<float> in(w * h * 4);
    [tex getBytes:in.data() bytesPerRow:w * 16 fromRegion:MTLRegionMake2D(0, 0, w, h) mipmapLevel:0];
    std::vector<uint8_t> px(w * h * 4, 255);
    for (size_t i = 0; i < w * h; i++)
        for (int k = 0; k < 3; k++)
            px[i * 4 + k] = (uint8_t)(std::pow(1 - std::exp(-in[i * 4 + k] * 1.35f), 1 / 2.2f) * 255);
    CGColorSpaceRef cs = CGColorSpaceCreateDeviceRGB();
    CGContextRef c = CGBitmapContextCreate(px.data(), w, h, 8, w * 4, cs, kCGImageAlphaNoneSkipLast);
    CGImageRef img = CGBitmapContextCreateImage(c);
    CGImageDestinationRef d = CGImageDestinationCreateWithURL((__bridge CFURLRef)[NSURL fileURLWithPath:@(file)], CFSTR("public.png"), 1, nil);
    CGImageDestinationAddImage(d, img, nil);
    CGImageDestinationFinalize(d);
    CFRelease(d), CGImageRelease(img), CGContextRelease(c), CGColorSpaceRelease(cs);
}

int main() {
    @autoreleasepool {
        dev = MTLCreateSystemDefaultDevice();
        if (!dev || !dev.supportsRaytracing)
            fail("No ray tracing here");
        queue = [dev newCommandQueue];
        printf("%s, ray tracing in hardware: %s\n", dev.name.UTF8String, [dev supportsFamily:MTLGPUFamilyApple9] ? "yes" : "no");

        //--- The scene
        NSData *data = [NSData dataWithContentsOfFile:@"scene.bin"];
        if (!data)
            fail("scene.bin is missing, run export_scene first");
        const char *p = (const char *)data.bytes;
        Header H;
        auto take = [&](size_t n) { const char *q = p; p += n; if (p > (const char *)data.bytes + data.length) fail("scene.bin is too short"); return q; };
        memcpy(&H, take(sizeof H), sizeof H);
        std::vector<Actor> actors((const Actor *)p, (const Actor *)p + H.actors);
        take(H.actors * sizeof(Actor));
        id<MTLBuffer> bones = buffer(take((size_t)H.frames * H.bones * 48), (size_t)H.frames * H.bones * 48);
        const Thing *things = (const Thing *)take(H.things * 96ul);
        id<MTLBuffer> bThings = buffer(things, H.things * 96ul), bNodes = buffer(take(H.nodes * 32ul), H.nodes * 32ul), bMats = buffer(take(H.mats * 112ul), H.mats * 112ul);
        const int *which = (const int *)take(H.movers * 16ul);
        id<MTLBuffer> bWhich = buffer(which, H.movers * 16ul), bLamps = buffer(take(H.lamps * 16ul), H.lamps * 16ul), bLampColors = buffer(take(H.lamps * 16ul), H.lamps * 16ul);
        id<MTLBuffer> corners = buffer(take(H.corners * 32ul), H.corners * 32ul), influences = buffer(take(H.influences * 8ul), H.influences * 8ul);
        id<MTLBuffer> moved = [dev newBufferWithLength:H.corners * 32ul options:MTLResourceStorageModePrivate];
        const int still = H.things - H.movers;

        //--- The programs
        NSError *err = nil;
        NSString *source = [NSString stringWithContentsOfFile:@"raytest.metal" encoding:NSUTF8StringEncoding error:&err];
        id<MTLLibrary> lib = source ? [dev newLibraryWithSource:source options:nil error:&err] : nil;
        if (!lib)
            fail("raytest.metal", err);
        id<MTLComputePipelineState> pSkin = [dev newComputePipelineStateWithFunction:[lib newFunctionWithName:@"skin"] error:&err];
        id<MTLFunction> hits[2] = {[lib newFunctionWithName:@"ballHit"], [lib newFunctionWithName:@"glassHit"]};
        auto tracer = [&](bool hardware, bool paths, bool moving) {
            MTLFunctionConstantValues *v = [MTLFunctionConstantValues new];
            [v setConstantValue:&hardware type:MTLDataTypeBool atIndex:0];
            [v setConstantValue:&paths type:MTLDataTypeBool atIndex:1];
            [v setConstantValue:&moving type:MTLDataTypeBool atIndex:2];
            MTLComputePipelineDescriptor *d = [MTLComputePipelineDescriptor new];
            d.computeFunction = [lib newFunctionWithName:@"trace" constantValues:v error:&err];
            if (!d.computeFunction)
                fail("trace", err);
            d.linkedFunctions = [MTLLinkedFunctions linkedFunctions];
            d.linkedFunctions.functions = @[ hits[0], hits[1] ];
            id<MTLComputePipelineState> s = [dev newComputePipelineStateWithDescriptor:d options:0 reflection:nil error:&err];
            if (!s)
                fail("trace", err);
            return s;
        };

        //--- Skinning
        auto skin = [&](id<MTLCommandBuffer> c, int frame) {
            id<MTLComputeCommandEncoder> e = [c computeCommandEncoder];
            [e setComputePipelineState:pSkin];
            [e setBuffer:corners offset:0 atIndex:0];
            [e setBuffer:influences offset:0 atIndex:1];
            [e setBuffer:bones offset:(size_t)(frame % H.frames) * H.bones * 48 atIndex:2];
            [e setBuffer:moved offset:0 atIndex:3];
            for (const Actor &a : actors) {
                uint32_t layout[4] = {(uint32_t)a.corners, (uint32_t)a.firstCorner, (uint32_t)a.firstInfluence, (uint32_t)a.firstBone};
                [e setBytes:layout length:16 atIndex:4];
                [e dispatchThreads:MTLSizeMake(a.corners, 1, 1) threadsPerThreadgroup:MTLSizeMake(64, 1, 1)];
            }
            [e endEncoding];
        };
        id<MTLCommandBuffer> c = [queue commandBuffer];
        skin(c, 0);
        finish(c);

        //--- The hardware's trees: still triangles, balls, glass balls, one for each character, and one over all
        std::vector<uint32_t> thingOf, firstOf;
        std::vector<float> places;
        std::vector<Box> boxes[2];
        std::vector<F4> balls[2];
        std::vector<uint32_t> ballThings[2];
        firstOf.push_back(0);
        for (int i = 0; i < still; i++) {
            const Thing &t = things[i];
            const int kind = (int)t.b.w, glass = (kind & 2) != 0;
            if (kind & 1) {
                const float r = t.b.x;
                boxes[glass].push_back({{t.a.x - r, t.a.y - r, t.a.z - r}, {t.a.x + r, t.a.y + r, t.a.z + r}});
                balls[glass].push_back({t.a.x, t.a.y, t.a.z, r});
                ballThings[glass].push_back(i);
                continue;
            }
            for (float f : {t.a.x, t.a.y, t.a.z, t.a.x + t.b.x, t.a.y + t.b.y, t.a.z + t.b.z, t.a.x + t.c.x, t.a.y + t.c.y, t.a.z + t.c.z})
                places.push_back(f);
            thingOf.push_back(i);
        }
        std::vector<Tree> trees;
        std::vector<uint32_t> masks, tables;
        auto primitive = [&](MTLAccelerationStructureGeometryDescriptor *g, bool moves, uint32_t mask, uint32_t table) {
            MTLPrimitiveAccelerationStructureDescriptor *d = [MTLPrimitiveAccelerationStructureDescriptor descriptor];
            d.geometryDescriptors = @[ g ];
            if (moves)
                d.usage = MTLAccelerationStructureUsageRefit;
            trees.push_back(build(d));
            masks.push_back(mask), tables.push_back(table);
        };
        {
            MTLAccelerationStructureTriangleGeometryDescriptor *g = [MTLAccelerationStructureTriangleGeometryDescriptor descriptor];
            g.vertexBuffer = buffer(places.data(), places.size() * 4);
            g.vertexStride = 12;
            g.triangleCount = places.size() / 9;
            g.opaque = YES;
            primitive(g, false, 1, 0);
        }
        for (int k = 0; k < 2; k++) {
            if (balls[k].empty())
                continue;
            firstOf.push_back((uint32_t)thingOf.size());
            thingOf.insert(thingOf.end(), ballThings[k].begin(), ballThings[k].end());
            MTLAccelerationStructureBoundingBoxGeometryDescriptor *g = [MTLAccelerationStructureBoundingBoxGeometryDescriptor descriptor];
            g.boundingBoxBuffer = buffer(boxes[k].data(), boxes[k].size() * sizeof(Box));
            g.boundingBoxStride = sizeof(Box);
            g.boundingBoxCount = boxes[k].size();
            g.opaque = NO;
            primitive(g, false, k ? 2 : 1, k);
        }
        const size_t firstActor = trees.size();
        for (const Actor &a : actors) {
            firstOf.push_back((uint32_t)thingOf.size());
            std::vector<uint32_t> index;
            for (int i = 0; i < a.things; i++) {
                const int *w = which + (a.firstThing - still + i) * 4;
                index.insert(index.end(), w, w + 3);
                thingOf.push_back(a.firstThing + i);
            }
            MTLAccelerationStructureTriangleGeometryDescriptor *g = [MTLAccelerationStructureTriangleGeometryDescriptor descriptor];
            g.vertexBuffer = moved;
            g.vertexStride = 32;
            g.indexBuffer = buffer(index.data(), index.size() * 4);
            g.indexType = MTLIndexTypeUInt32;
            g.triangleCount = a.things;
            g.opaque = YES;
            primitive(g, true, 1, 0);
        }
        id<MTLBuffer> bThingOf = buffer(thingOf.data(), thingOf.size() * 4), bFirstOf = buffer(firstOf.data(), firstOf.size() * 4);
        std::vector<MTLAccelerationStructureInstanceDescriptor> instances(trees.size());
        NSMutableArray *all = [NSMutableArray array];
        for (size_t i = 0; i < trees.size(); i++) {
            auto &d = instances[i];
            memset(&d, 0, sizeof d);
            for (int k = 0; k < 3; k++)
                d.transformationMatrix.columns[k].elements[k] = 1;
            d.mask = masks[i], d.accelerationStructureIndex = (uint32_t)i, d.intersectionFunctionTableOffset = tables[i];
            [all addObject:trees[i].as];
        }
        MTLInstanceAccelerationStructureDescriptor *top = [MTLInstanceAccelerationStructureDescriptor descriptor];
        top.instancedAccelerationStructures = all;
        top.instanceCount = instances.size();
        top.instanceDescriptorBuffer = buffer(instances.data(), instances.size() * sizeof instances[0]);
        Tree over = build(top);

        auto fit = [&](id<MTLCommandBuffer> c) {
            id<MTLAccelerationStructureCommandEncoder> e = [c accelerationStructureCommandEncoder];
            for (size_t i = firstActor; i < trees.size(); i++)
                [e refitAccelerationStructure:trees[i].as descriptor:trees[i].desc destination:nil scratchBuffer:trees[i].scratch scratchBufferOffset:0];
            [e endEncoding];
            e = [c accelerationStructureCommandEncoder];
            [e buildAccelerationStructure:over.as descriptor:over.desc scratchBuffer:over.scratch scratchBufferOffset:0];
            [e endEncoding];
        };

        //--- Drawing
        Uniforms U = {};
        const float pitch = -6 * M_PI / 180, half = std::tan(45 * M_PI / 360);
        U.eye = {0, -6.2f, 1.8f, 0};
        U.forward = {0, std::cos(pitch), std::sin(pitch), 0};
        U.up = {0, -std::sin(pitch), std::cos(pitch), half};
        // half past four in the afternoon, as Photon's light probe has it
        U.light = {-.8476383f, .07903885f, .5246542f, 1};
        U.sun = {.8916016f, .765625f, .5991211f, 0};
        U.sky = {.02944946f, .05654907f, .1172485f, 0};
        U.horizon = {.2049561f, .2675781f, .2814941f, 0};
        U.samples = 1, U.ground = H.ground, U.lamps = H.lamps, U.firstMover = still;
        id<MTLTexture> tex[3];
        auto size = [&](int w, int h) {
            for (auto &t : tex) {
                MTLTextureDescriptor *d = [MTLTextureDescriptor texture2DDescriptorWithPixelFormat:MTLPixelFormatRGBA32Float width:w height:h mipmapped:NO];
                d.usage = MTLTextureUsageShaderRead | MTLTextureUsageShaderWrite;
                d.storageMode = MTLStorageModePrivate;
                t = [dev newTextureWithDescriptor:d];
            }
            U.width = w, U.height = h, U.right = {1, 0, 0, half * w / h};
        };
        auto trace = [&](id<MTLCommandBuffer> c, id<MTLComputePipelineState> s, id<MTLIntersectionFunctionTable> table) {
            id<MTLComputeCommandEncoder> e = [c computeCommandEncoder];
            [e setComputePipelineState:s];
            [e setBytes:&U length:sizeof U atIndex:0];
            id<MTLBuffer> b[] = {bThings, bNodes, bMats, bLamps, bLampColors};
            for (int i = 0; i < 5; i++)
                [e setBuffer:b[i] offset:0 atIndex:i + 1];
            [e setAccelerationStructure:over.as atBufferIndex:6];
            [e setIntersectionFunctionTable:table atBufferIndex:7];
            [e setBuffer:bFirstOf offset:0 atIndex:8];
            [e setBuffer:bThingOf offset:0 atIndex:9];
            [e setBuffer:bWhich offset:0 atIndex:10];
            [e setBuffer:moved offset:0 atIndex:11];
            for (Tree &t : trees)
                [e useResource:t.as usage:MTLResourceUsageRead];
            for (int i = 0; i < 3; i++)
                [e setTexture:tex[i] atIndex:i];
            [e dispatchThreads:MTLSizeMake(U.width, U.height, 1) threadsPerThreadgroup:MTLSizeMake(8, 8, 1)];
            [e endEncoding];
        };
        id<MTLBuffer> bBalls[2] = {buffer(balls[0].data(), balls[0].size() * 16), buffer(balls[1].data(), balls[1].size() * 16)};
        auto tableFor = [&](id<MTLComputePipelineState> s) {
            MTLIntersectionFunctionTableDescriptor *d = [MTLIntersectionFunctionTableDescriptor new];
            d.functionCount = 2;
            id<MTLIntersectionFunctionTable> t = [s newIntersectionFunctionTableWithDescriptor:d];
            for (int k = 0; k < 2; k++) {
                [t setFunction:[s functionHandleWithFunction:hits[k]] atIndex:k];
                [t setBuffer:bBalls[k] offset:0 atIndex:k];
            }
            return t;
        };

        printf("%d triangles and balls, %d of them moving\n\n%-10s %-12s %14s %14s %8s\n", H.things, H.movers, "size", "mode", "tree in shader", "hardware", "");
        for (int big = 1; big >= 0; big--)
            for (int paths = 0; paths < 2; paths++) {
                size(big ? 2000 : 1000, big ? 1200 : 600);
                U.bounces = paths ? 6 : 1;
                std::vector<double> times[2];
                id<MTLComputePipelineState> s[2] = {tracer(false, paths, false), tracer(true, paths, false)};
                id<MTLIntersectionFunctionTable> table[2] = {tableFor(s[0]), tableFor(s[1])};
                for (int turn = 0; turn < 6; turn++)
                    for (int f = 0; f < 60; f++) {
                        U.frame = f, U.history = f ? 1e6f : 0;
                        id<MTLCommandBuffer> c = [queue commandBuffer];
                        trace(c, s[turn & 1], table[turn & 1]);
                        double d = finish(c);
                        if (turn > 1 && f >= 10) // when the clock speed has settled
                            times[turn & 1].push_back(d);
                        if (big && turn < 2 && f == 59)
                            save(tex[0], [NSString stringWithFormat:@"%s_%s.png", paths ? "pt" : "rt", turn ? "hardware" : "shader"].UTF8String);
                    }
                const double ms[2] = {middle(times[0]), middle(times[1])};
                printf("%-10s %-12s %11.2f ms %11.2f ms %7.1fx\n", big ? "2000x1200" : "1000x600", paths ? "path tracing" : "ray tracing", ms[0], ms[1], ms[0] / ms[1]);
            }

        //--- With the characters moving: skinning, fitting the trees and tracing for each picture
        printf("\nMoving, for each picture:\n%-10s %-12s %9s %9s %9s\n", "size", "mode", "skin", "fit trees", "trace");
        for (int big = 1; big >= 0; big--)
            for (int paths = 0; paths < 2; paths++) {
                size(big ? 2000 : 1000, big ? 1200 : 600);
                U.bounces = paths ? 6 : 1, U.history = 0;
                id<MTLComputePipelineState> s = tracer(true, paths, true);
                id<MTLIntersectionFunctionTable> t = tableFor(s);
                std::vector<double> times[3];
                for (int f = 0; f < 150; f++) {
                    U.frame = f;
                    id<MTLCommandBuffer> c[3] = {[queue commandBuffer], [queue commandBuffer], [queue commandBuffer]};
                    skin(c[0], f);
                    fit(c[1]);
                    trace(c[2], s, t);
                    for (int k = 0; k < 3; k++) {
                        double d = finish(c[k]);
                        if (f >= 50)
                            times[k].push_back(d);
                    }
                }
                printf("%-10s %-12s %6.2f ms %6.2f ms %6.2f ms\n", big ? "2000x1200" : "1000x600", paths ? "path tracing" : "ray tracing", middle(times[0]),
                       middle(times[1]), middle(times[2]));
                if (big && !paths)
                    save(tex[0], "moving.png");
            }
        return 0;
    }
}
