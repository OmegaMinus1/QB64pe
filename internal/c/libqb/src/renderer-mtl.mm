//----------------------------------------------------------------------------------------------------------------------
// Metal implementation of the drawing interface
//
// This gives the same results as the OpenGL implementation. Modes are only remembered when they are set, and applied by
// the next DrawTriangles().
//----------------------------------------------------------------------------------------------------------------------

#include "libqb-common.h"

#include "graphics.h"
#include "gui.h"
#include "logging.h"
#include "mac-offscreen-gl.h"
#include "metal-context.h"
#include "metal-shaders.h"
#include "renderer.h"

#include <algorithm>
#include <cmath>
#include <cstring>
#include <unordered_map>
#include <vector>

// The OpenGL implementation, it takes care of the state for SUB _GL
Renderer &Renderer_GetOpenGL();

class RendererMTL final : public Renderer {
  public:
    void Initialize() override {
        auto context = MetalContext_Get();
        if (!context)
            return;
        @autoreleasepool {
            NSError *error = nil;
            id<MTLLibrary> library = [context->Device() newLibraryWithSource:@(metal_shaders) options:nil error:&error];
            vertex_function = [library newFunctionWithName:@"triangles_vertex"];
            fragment_function = [library newFunctionWithName:@"triangles_fragment"];
            if (!vertex_function || !fragment_function)
                libqb_log_error("Metal: cannot load the shaders: %s", error ? error.localizedDescription.UTF8String : "functions not found");

            for (int i = 0; i < sampler_count; i++) {
                auto descriptor = [MTLSamplerDescriptor new];
                descriptor.minFilter = (i & 1) ? MTLSamplerMinMagFilterLinear : MTLSamplerMinMagFilterNearest;
                descriptor.magFilter = (i & 2) ? MTLSamplerMinMagFilterLinear : MTLSamplerMinMagFilterNearest;
                descriptor.sAddressMode = descriptor.tAddressMode = (i & 4) ? MTLSamplerAddressModeRepeat : MTLSamplerAddressModeClampToEdge;
                samplers[i] = [context->Device() newSamplerStateWithDescriptor:descriptor];
            }

            for (int i = 0; i < depth_state_count; i++) {
                auto descriptor = [MTLDepthStencilDescriptor new];
                descriptor.depthCompareFunction = (i & 1) ? MTLCompareFunctionLess : MTLCompareFunctionAlways;
                descriptor.depthWriteEnabled = (i & 2) != 0;
                depth_states[i] = [context->Device() newDepthStencilStateWithDescriptor:descriptor];
            }
        }
        if (MacOffscreenGL_Get())
            Renderer_GetOpenGL().Initialize();
    }

    bool SupportsRenderTargets() const override {
        return true;
    }

    /* Textures */

    Renderer_Texture CreateTexture(int32_t w, int32_t h, const uint32_t *pixels) override {
        const int32_t handle = next_handle++;
        auto &texture = textures[handle];
        Renderer_Texture result = {handle, PO2_FIX__OFF, w, h};
        texture.w = w;
        texture.h = h;
        bound_texture = handle;

        auto context = MetalContext_Get();
        if (!context)
            return result;

        // Reduce the size when it is not supported. The texture co-ordinates stay the same.
        const int32_t image_w = std::min(w, max_texture_size);
        const int32_t image_h = std::min(h, max_texture_size);
        if (image_w != w || image_h != h)
            result.PO2_fix = PO2_FIX__MIPMAPPED;

        const auto storage = context->Device().hasUnifiedMemory ? MTLStorageModeShared : MTLStorageModeManaged;
        texture.image =
            context->CreateTexture(image_w, image_h, MetalContext::color_format, MTLTextureUsageShaderRead | MTLTextureUsageRenderTarget, 1, storage);
        if (!texture.image) {
            gui_alert("Failed to create a texture of %i x %i pixels", w, h);
            return result;
        }

        std::vector<uint32_t> changed;
        if (!pixels) {
            changed.resize(size_t(image_w) * size_t(image_h));
            pixels = changed.data();
        } else if (result.PO2_fix != PO2_FIX__OFF) {
            changed.reserve(size_t(image_w) * size_t(image_h));
            for (int32_t y = 0; y < image_h; y++) {
                const uint32_t *row = pixels + size_t(int64_t(y) * h / image_h) * size_t(w);
                for (int32_t x = 0; x < image_w; x++)
                    changed.push_back(row[int64_t(x) * w / image_w]);
            }
            pixels = changed.data();
        }
        [texture.image replaceRegion:MTLRegionMake2D(0, 0, image_w, image_h) mipmapLevel:0 withBytes:pixels bytesPerRow:NSUInteger(image_w) * 4];
        return result;
    }

    void DestroyTexture(int32_t handle) override {
        auto found = textures.find(handle);
        if (found == textures.end())
            return;
        EndRendering(); // it may be the target
        textures.erase(found);
    }

    void BindTexture(int32_t handle) override {
        bound_texture = handle;
    }

    void SetTextureFilter(int32_t shrunk, int32_t stretched, int32_t PO2_fix) override {
        if (auto texture = Find(textures, bound_texture)) {
            const bool always_linear = (PO2_fix == PO2_FIX__MIPMAPPED);
            texture->linear_shrunk = always_linear || shrunk == SMOOTH_MODE__SMOOTH;
            texture->linear_stretched = always_linear || stretched == SMOOTH_MODE__SMOOTH;
        }
    }

    void SetTextureWrap(int32_t mode) override {
        if (auto texture = Find(textures, bound_texture))
            texture->repeat = (mode == TEXTURE_WRAP_MODE__WRAP);
    }

    /* Render targets */

    int32_t CreateRenderTarget(int32_t texture) override {
        const int32_t handle = next_handle++;
        targets[handle].texture = texture;
        BindRenderTarget(handle);
        return handle;
    }

    void DestroyRenderTarget(int32_t handle) override {
        if (handle == bound_target)
            BindRenderTarget(0);
        targets.erase(handle);
    }

    void BindRenderTarget(int32_t handle) override {
        if (handle == bound_target)
            return;
        EndRendering();
        bound_target = handle;
    }

    int32_t CreateDepthBuffer(int32_t w, int32_t h) override {
        const int32_t handle = next_handle++;
        auto &depth = depth_buffers[handle];

        auto context = MetalContext_Get();
        auto target = Find(targets, bound_target);
        if (!context || !target)
            return handle;

        // the texture may be smaller than requested
        if (auto texture = Find(textures, target->texture); texture && texture->image) {
            w = int32_t(texture->image.width);
            h = int32_t(texture->image.height);
        }
        EndRendering();
        depth = context->CreateTexture(w, h, MetalContext::depth_format, MTLTextureUsageRenderTarget, 1, MTLStorageModePrivate);
        if (depth) {
            target->depth_buffer = handle;
            ClearDepth();
        }
        return handle;
    }

    void DestroyDepthBuffer(int32_t handle) override {
        if (!depth_buffers.count(handle))
            return;
        EndRendering();
        for (auto &target : targets) {
            if (target.second.depth_buffer == handle)
                target.second.depth_buffer = 0;
        }
        depth_buffers.erase(handle);
    }

    void ClearColorAndDepth() override {
        auto context = MetalContext_Get();
        if (!context)
            return;
        if (bound_target == 0)
            context->PrepareWindow(); // a new frame starts
        context->EndRendering();
        const auto target = GetTarget(*context);
        context->BeginRendering(target.color, target.depth, true, true);
    }

    void ClearDepth() override {
        auto context = MetalContext_Get();
        if (!context)
            return;
        const auto target = GetTarget(*context);
        if (!target.color || !target.depth)
            return;
        context->EndRendering(); // clearing is only possible at the beginning
        context->BeginRendering(target.color, target.depth, false, true);
    }

    /* Modes */

    void BeginTriangles() override {}

    void SetAlpha(int32_t mode) override {
        blend = (mode == ALPHA_MODE__BLEND);
    }

    void SetDepthBuffer(int32_t mode) override {
        depth_test = (mode != DEPTHBUFFER_MODE__OFF);
        depth_write = (mode == DEPTHBUFFER_MODE__ON);
        // Transparent pixels must not hide anything drawn later
        constants.alpha_min = (mode == DEPTHBUFFER_MODE__ON) ? 0.001f : -1.0f;
    }

    void SetCull(int32_t mode, int32_t) override {
        cull_mode = mode;
    }

    /* Projections */

    // Clip space has x going right, y going up and z from 0 to 1. Matrices are stored by columns.
    // The first row in memory is at the top of all targets. So other than with OpenGL, the window is no special case.

    void SetView2D(int32_t w, int32_t h, int32_t viewport_w, int32_t viewport_h, bool) override {
        memset(constants.matrix, 0, sizeof(constants.matrix));
        constants.matrix[0] = 2.0f / float(w);
        constants.matrix[5] = -2.0f / float(h);
        constants.matrix[12] = -1.0f;
        constants.matrix[13] = 1.0f;
        constants.matrix[14] = 0.5f;
        constants.matrix[15] = 1.0f;
        view_w = viewport_w;
        view_h = viewport_h;
        view_changed = true;
    }

    void SetView3D(int32_t w, int32_t h, int32_t viewport_w, int32_t viewport_h, float fov, bool) override {
        const double near_plane = 0.1;
        const double far_plane = 10000.0;
        const double scale = 1.0 / std::tan(double(fov) * 3.14159265358979323846 / 360.0);

        memset(constants.matrix, 0, sizeof(constants.matrix));
        constants.matrix[0] = float(scale * double(h) / double(w));
        constants.matrix[5] = float(scale);
        constants.matrix[10] = float(far_plane / (near_plane - far_plane));
        constants.matrix[11] = -1.0f;
        constants.matrix[14] = float(near_plane * far_plane / (near_plane - far_plane));
        view_w = viewport_w;
        view_h = viewport_h;
        view_changed = true;
    }

    /* Drawing */

    void DrawTriangles(const float *vertices, int32_t components, const float *texcoords, int32_t vertex_count) override {
        auto context = MetalContext_Get();
        auto texture = Find(textures, bound_texture);
        if (!context || !texture || !texture->image || vertex_count <= 0 || view_w <= 0 || view_h <= 0)
            return;
        const auto target = GetTarget(*context);
        if (!target.color)
            return;

        const auto vertex_data = context->Allocate(NSUInteger(vertex_count) * sizeof(Vertex));
        if (!vertex_data.data)
            return;
        auto vertex = (Vertex *)vertex_data.data;
        for (int32_t i = 0; i < vertex_count; i++) {
            *vertex++ = {vertices[0], vertices[1], components == 3 ? vertices[2] : 0.0f, texcoords[0], texcoords[1]};
            vertices += components;
            texcoords += 2;
        }

        // An image cannot be read while drawing to it, so use a copy of its present content
        id<MTLTexture> image = texture->image;
        if (image == target.color) {
            image = CopyTexture(*context, image);
            if (!image)
                return;
        }

        const auto pipeline = GetPipeline(*context, blend, bound_target == 0, target.depth != nil);
        const auto encoder = pipeline ? context->BeginRendering(target.color, target.depth) : nil;
        if (!encoder)
            return;

        MTLViewport viewport = {0, 0, double(view_w), double(view_h), 0, 1};
        if (auto bound = Find(targets, bound_target)) {
            const auto drawn = Find(textures, bound->texture); // exists, as the target does
            viewport.width *= double(drawn->image.width) / drawn->w;
            viewport.height *= double(drawn->image.height) / drawn->h;
        } else {
            // Views are aligned with the bottom of the window. This matters while its size is changing.
            viewport.originY = double(target.color.height) - view_h;
        }

        // The caller swaps the directions for textures, because OpenGL has these upside down
        const bool is_clockwise = (cull_mode == CULL_MODE__CLOCKWISE_ONLY) != (bound_target != 0);
        const bool use_depth = depth_test && target.depth;
        const int sampler = (texture->linear_shrunk ? 1 : 0) | (texture->linear_stretched ? 2 : 0) | (texture->repeat ? 4 : 0);

        [encoder setRenderPipelineState:pipeline];
        [encoder setDepthStencilState:depth_states[use_depth ? (depth_write ? 3 : 1) : 0]];
        [encoder setCullMode:cull_mode == CULL_MODE__NONE ? MTLCullModeNone : MTLCullModeBack];
        [encoder setFrontFacingWinding:is_clockwise ? MTLWindingClockwise : MTLWindingCounterClockwise];
        [encoder setViewport:viewport];
        [encoder setVertexBuffer:vertex_data.buffer offset:vertex_data.offset atIndex:0];
        [encoder setVertexBytes:&constants length:sizeof(constants) atIndex:1];
        [encoder setFragmentBytes:&constants length:sizeof(constants) atIndex:1];
        [encoder setFragmentTexture:image atIndex:0];
        [encoder setFragmentSamplerState:samplers[sampler] atIndex:0];
        [encoder drawPrimitives:MTLPrimitiveTypeTriangle vertexStart:0 vertexCount:NSUInteger(vertex_count)];
    }

    /* SUB _GL: this draws with OpenGL to memory shared with Metal, see mac-offscreen-gl.h */

    void ResetState() override {
        blend = false;
        BindRenderTarget(0);
        ClearDepth();
    }

    void BeginUserCode() override {
        auto context = MetalContext_Get();
        auto gl = MacOffscreenGL_Get();
        if (!context || !gl || !context->window_color)
            return;

        const int32_t window_w = int32_t(context->window_color.width);
        const int32_t window_h = int32_t(context->window_color.height);
        const auto surface = gl->Prepare(window_w, window_h);
        if (!surface) {
            gl_image = nil;
        } else if (!gl_image || gl_image.iosurface != surface) {
            @autoreleasepool {
                auto descriptor = [MTLTextureDescriptor texture2DDescriptorWithPixelFormat:MetalContext::color_format
                                                                                     width:context->window_color.width
                                                                                    height:context->window_color.height
                                                                                 mipmapped:NO];
                descriptor.usage = MTLTextureUsageShaderRead | MTLTextureUsageRenderTarget;
                descriptor.storageMode = context->Device().hasUnifiedMemory ? MTLStorageModeShared : MTLStorageModeManaged;
                gl_image = [context->Device() newTextureWithDescriptor:descriptor iosurface:surface plane:0];
                if (!gl_image)
                    libqb_log_error("Metal: cannot use the picture of SUB _GL");
            }
        }

        // SUB _GL starts with what was drawn to the window before
        if (gl_image) {
            context->CopyWindow(gl_image);
            context->Submit();
        }
        auto &renderer = Renderer_GetOpenGL();
        renderer.ResetState();
        if (gl_image)
            gl->Load();
        // The program may have its own viewport, which stays until something else is drawn or the size of the window changes
        if (view_changed)
            gl->SetViewport(view_w, view_h);
        else if (window_w != user_w || window_h != user_h)
            gl->SetViewport(window_w, window_h);
        view_changed = false;
        user_w = window_w;
        user_h = window_h;
        renderer.BeginUserCode();
    }

    void EndUserCode() override {
        auto context = MetalContext_Get();
        auto gl = MacOffscreenGL_Get();
        if (!context || !gl)
            return;

        Renderer_GetOpenGL().EndUserCode();

        // This is also used for clearing the window, as it has the same context with OpenGL
        float color[4];
        gl->GetClearColor(color);
        context->clear_color = MTLClearColorMake(color[0], color[1], color[2], color[3]);

        if (gl_image) {
            gl->Store();
            DrawUserImage(*context);
        }
    }

  private:
    // These two are the same as in the shaders

    struct Vertex {
        float x, y, z, u, v;
    };

    struct Constants {
        float matrix[16];
        float alpha_min;
        float unused[3];
    };

    struct Texture {
        id<MTLTexture> image = nil;
        int32_t w = 0; // as requested, the image may be smaller
        int32_t h = 0;
        bool linear_shrunk = false;
        bool linear_stretched = true;
        bool repeat = true;
    };

    struct Target {
        int32_t texture = 0;
        int32_t depth_buffer = 0;
    };

    struct TargetImages {
        id<MTLTexture> color = nil;
        id<MTLTexture> depth = nil;
    };

    template <typename T> static T *Find(std::unordered_map<int32_t, T> &items, int32_t handle) {
        auto found = items.find(handle);
        return found == items.end() ? nullptr : &found->second;
    }

    static void EndRendering() {
        if (auto context = MetalContext_Get())
            context->EndRendering();
    }

    TargetImages GetTarget(MetalContext &context) {
        if (bound_target == 0)
            return {context.window_color, context.window_depth};

        auto target = Find(targets, bound_target);
        auto texture = target ? Find(textures, target->texture) : nullptr;
        if (!texture)
            return {};
        auto depth = Find(depth_buffers, target->depth_buffer);
        return {texture->image, depth ? *depth : nil};
    }

    id<MTLTexture> CopyTexture(MetalContext &context, id<MTLTexture> source) {
        context.EndRendering();
        id<MTLTexture> copy =
            context.CreateTexture(source.width, source.height, MetalContext::color_format, MTLTextureUsageShaderRead, 1, MTLStorageModePrivate);
        if (copy) {
            @autoreleasepool {
                auto encoder = [context.Commands() blitCommandEncoder];
                [encoder copyFromTexture:source toTexture:copy];
                [encoder endEncoding];
            }
        }
        return copy;
    }

    // Replaces the content of the window with the picture of SUB _GL, which has the first row at the bottom
    void DrawUserImage(MetalContext &context) {
        const auto pipeline = GetPipeline(context, false, true, true);
        const auto encoder = pipeline ? context.BeginRendering(context.window_color, context.window_depth) : nil;
        if (!encoder)
            return;
        static const Vertex vertices[] = {{-1, -1, 0, 0, 0}, {1, -1, 0, 1, 0}, {-1, 1, 0, 0, 1}, {1, -1, 0, 1, 0}, {-1, 1, 0, 0, 1}, {1, 1, 0, 1, 1}};
        static const Constants unchanged = {{1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1}, -1.0f, {}};
        [encoder setRenderPipelineState:pipeline];
        [encoder setDepthStencilState:depth_states[0]];
        [encoder setCullMode:MTLCullModeNone];
        [encoder setViewport:{0, 0, double(context.window_color.width), double(context.window_color.height), 0, 1}];
        [encoder setVertexBytes:vertices length:sizeof(vertices) atIndex:0];
        [encoder setVertexBytes:&unchanged length:sizeof(unchanged) atIndex:1];
        [encoder setFragmentBytes:&unchanged length:sizeof(unchanged) atIndex:1];
        [encoder setFragmentTexture:gl_image atIndex:0];
        [encoder setFragmentSamplerState:samplers[0] atIndex:0];
        [encoder drawPrimitives:MTLPrimitiveTypeTriangle vertexStart:0 vertexCount:6];
    }

    // Pipelines are created when they are needed first
    id<MTLRenderPipelineState> GetPipeline(MetalContext &context, bool blending, bool is_window, bool has_depth) {
        const int index = (blending ? 1 : 0) | (is_window ? 2 : 0) | (has_depth ? 4 : 0);
        if (pipelines[index] || pipeline_failed[index] || !vertex_function || !fragment_function)
            return pipelines[index];

        @autoreleasepool {
            auto descriptor = [MTLRenderPipelineDescriptor new];
            descriptor.vertexFunction = vertex_function;
            descriptor.fragmentFunction = fragment_function;
            descriptor.rasterSampleCount = is_window ? MetalContext::window_samples : 1;
            descriptor.depthAttachmentPixelFormat = has_depth ? MetalContext::depth_format : MTLPixelFormatInvalid;
            auto color = descriptor.colorAttachments[0];
            color.pixelFormat = MetalContext::color_format;
            color.blendingEnabled = blending;
            color.sourceRGBBlendFactor = MTLBlendFactorSourceAlpha;
            color.destinationRGBBlendFactor = MTLBlendFactorOneMinusSourceAlpha;
            color.sourceAlphaBlendFactor = MTLBlendFactorOne;
            color.destinationAlphaBlendFactor = MTLBlendFactorOne;

            NSError *error = nil;
            pipelines[index] = [context.Device() newRenderPipelineStateWithDescriptor:descriptor error:&error];
            if (!pipelines[index]) {
                pipeline_failed[index] = true;
                libqb_log_error("Metal: cannot create a pipeline: %s", error.localizedDescription.UTF8String);
            }
        }
        return pipelines[index];
    }

    static constexpr int32_t max_texture_size = 16384; // the same for all devices
    static constexpr int sampler_count = 8;
    static constexpr int depth_state_count = 4;
    static constexpr int pipeline_count = 8;

    id<MTLFunction> vertex_function = nil;
    id<MTLFunction> fragment_function = nil;
    id<MTLSamplerState> samplers[sampler_count] = {};
    id<MTLDepthStencilState> depth_states[depth_state_count] = {};
    id<MTLRenderPipelineState> pipelines[pipeline_count] = {};
    bool pipeline_failed[pipeline_count] = {};

    int32_t next_handle = 1;
    std::unordered_map<int32_t, Texture> textures;
    std::unordered_map<int32_t, Target> targets;
    std::unordered_map<int32_t, id<MTLTexture>> depth_buffers;
    int32_t bound_texture = 0;
    int32_t bound_target = 0;

    bool blend = false;
    bool depth_test = true;
    bool depth_write = true;
    int32_t cull_mode = CULL_MODE__NONE;
    int32_t view_w = 0;
    int32_t view_h = 0;
    bool view_changed = false;
    int32_t user_w = 0; // the size of the window for the last SUB _GL
    int32_t user_h = 0;
    id<MTLTexture> gl_image = nil; // the picture of SUB _GL
    Constants constants = {{}, -1.0f, {}};
};

Renderer &Renderer_GetMetal() {
    // Never destroyed, as the window may still be in use while the program exits
    static auto renderer = new RendererMTL;
    return *renderer;
}
