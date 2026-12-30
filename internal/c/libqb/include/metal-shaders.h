//----------------------------------------------------------------------------------------------------------------------
// Shaders of the Metal renderer (renderer-mtl.mm)
//
// macOS compiles these when a program starts, and remembers the result for the next time. So building QB64-PE does not
// need the Metal compiler, which is an additional download for Xcode.
//----------------------------------------------------------------------------------------------------------------------

#pragma once

static const char metal_shaders[] = R"METAL(
#include <metal_stdlib>
using namespace metal;

struct Vertex {
    packed_float3 position;
    packed_float2 texcoord;
};

struct Constants {
    float4x4 matrix;
    float alpha_min;
};

struct Pixel {
    float4 position [[position]];
    float2 texcoord;
};

vertex Pixel triangles_vertex(uint index [[vertex_id]], const device Vertex *vertices [[buffer(0)]], constant Constants &constants [[buffer(1)]]) {
    return {constants.matrix * float4(float3(vertices[index].position), 1.0), float2(vertices[index].texcoord)};
}

fragment float4 triangles_fragment(Pixel pixel [[stage_in]], texture2d<float> image [[texture(0)]], sampler image_sampler [[sampler(0)]],
                                   constant Constants &constants [[buffer(1)]]) {
    const float4 color = image.sample(image_sampler, pixel.texcoord);
    if (color.a <= constants.alpha_min)
        discard_fragment();
    return color;
}
)METAL";
