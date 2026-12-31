#include "libqb-common.h"

#include "logging.h"
#include "metal-context.h"
#include "window-surface.h"

#include <Cocoa/Cocoa.h>

#define GLFW_INCLUDE_NONE
#define GLFW_EXPOSE_NATIVE_COCOA
#include <GLFW/glfw3.h>
#include <GLFW/glfw3native.h>

#include <algorithm>

static MetalContext *current_context = nullptr;

MetalContext *MetalContext_Get() {
    return current_context;
}

void MetalContext_Set(MetalContext *context) {
    current_context = context;
}

bool MetalContext::Create(GLFWwindow *owner) {
    @autoreleasepool {
        device = MTLCreateSystemDefaultDevice();
        if (!device) {
            libqb_log_warn("Metal: there is no supported graphics card");
            return false;
        }
        queue = [device newCommandQueue];
        if (!queue) {
            libqb_log_error("Metal: cannot create a command queue");
            return false;
        }

        window = owner;
        layer = [CAMetalLayer layer];
        layer.device = device;
        layer.pixelFormat = color_format;
        layer.opaque = YES;

        NSView *view = glfwGetCocoaView(window);
        view.layer = layer;
        view.wantsLayer = YES;

        libqb_log_info("Metal: using %s", device.name.UTF8String);

        PrepareWindow();
        return window_color && window_depth;
    }
}

void MetalContext::Destroy() {
    @autoreleasepool {
        EndRendering();
        for (auto &frame : frames) {
            // Commands which were not committed are just dropped
            if (frame.commands && frame.commands.status >= MTLCommandBufferStatusCommitted)
                [frame.commands waitUntilCompleted];
            frame = {};
        }
        window_color = window_depth = nil;
        layer = nil;
        queue = nil;
        device = nil;
        window = nullptr;
    }
}

id<MTLTexture> MetalContext::CreateTexture(NSUInteger w, NSUInteger h, MTLPixelFormat format, MTLTextureUsage usage, NSUInteger samples,
                                           MTLStorageMode storage) {
    @autoreleasepool {
        auto descriptor = [MTLTextureDescriptor texture2DDescriptorWithPixelFormat:format width:w height:h mipmapped:NO];
        descriptor.usage = usage;
        descriptor.storageMode = storage;
        if (samples > 1) {
            descriptor.textureType = MTLTextureType2DMultisample;
            descriptor.sampleCount = samples;
        }
        id<MTLTexture> texture = [device newTextureWithDescriptor:descriptor];
        if (!texture)
            libqb_log_error("Metal: cannot create a texture of %u x %u pixels", unsigned(w), unsigned(h));
        return texture;
    }
}

id<MTLCommandBuffer> MetalContext::Commands() {
    auto &frame = frames[frame_number % frame_count];
    if (!frame.commands) {
        @autoreleasepool {
            // This keeps everything used by the commands alive until they are finished
            frame.commands = [queue commandBuffer];
        }
    }
    return frame.commands;
}

MetalSlice MetalContext::Allocate(NSUInteger size) {
    static constexpr NSUInteger alignment = 16;
    size = (size + alignment - 1) / alignment * alignment;

    auto &blocks = frames[frame_number % frame_count].blocks;
    if (blocks.empty() || blocks.back().buffer.length - blocks.back().used < size) {
        id<MTLBuffer> buffer =
            [device newBufferWithLength:std::max(size, block_size) options:MTLResourceStorageModeShared | MTLResourceCPUCacheModeWriteCombined];
        if (!buffer) {
            libqb_log_error("Metal: cannot allocate %u bytes", unsigned(size));
            return {};
        }
        blocks.push_back({buffer, 0});
    }

    auto &block = blocks.back();
    const MetalSlice slice = {block.buffer, block.used, (char *)block.buffer.contents + block.used};
    block.used += size;
    return slice;
}

id<MTLRenderCommandEncoder> MetalContext::BeginRendering(id<MTLTexture> color, id<MTLTexture> depth, bool clears_color, bool clears_depth) {
    if (encoder || !color)
        return encoder;

    @autoreleasepool {
        auto pass = [MTLRenderPassDescriptor renderPassDescriptor];
        pass.colorAttachments[0].texture = color;
        pass.colorAttachments[0].loadAction = clears_color ? MTLLoadActionClear : MTLLoadActionLoad;
        pass.colorAttachments[0].storeAction = MTLStoreActionStore;
        pass.colorAttachments[0].clearColor = clear_color;
        if (depth) {
            pass.depthAttachment.texture = depth;
            pass.depthAttachment.loadAction = clears_depth ? MTLLoadActionClear : MTLLoadActionLoad;
            pass.depthAttachment.storeAction = MTLStoreActionStore;
            pass.depthAttachment.clearDepth = 1;
        }
        encoder = [Commands() renderCommandEncoderWithDescriptor:pass];
    }
    return encoder;
}

void MetalContext::EndRendering() {
    [encoder endEncoding];
    encoder = nil;
}

void MetalContext::PrepareWindow() {
    @autoreleasepool {
        int w = 0, h = 0;
        glfwGetFramebufferSize(window, &w, &h);
        // Nothing can be shown without a size, but drawing needs some image
        const auto size = CGSizeMake(std::max(w, 1), std::max(h, 1));

        if (!CGSizeEqualToSize(layer.drawableSize, size)) {
            layer.drawableSize = size;
            if (h > 0)
                layer.contentsScale = glfwGetCocoaWindow(window) ? [glfwGetCocoaWindow(window) backingScaleFactor] : 1.0;
        }

        if (!window_color || window_color.width != NSUInteger(size.width) || window_color.height != NSUInteger(size.height)) {
            EndRendering();
            window_color = CreateTexture(size.width, size.height, color_format, MTLTextureUsageRenderTarget, window_samples, MTLStorageModePrivate);
            window_depth = CreateTexture(size.width, size.height, depth_format, MTLTextureUsageRenderTarget, window_samples, MTLStorageModePrivate);
            // the content is undefined otherwise
            BeginRendering(window_color, window_depth, true, true);
            EndRendering();
        }
    }
}

void MetalContext::CopyWindow(id<MTLTexture> target) {
    @autoreleasepool {
        EndRendering();
        auto pass = [MTLRenderPassDescriptor renderPassDescriptor];
        pass.colorAttachments[0].texture = window_color;
        pass.colorAttachments[0].resolveTexture = target;
        pass.colorAttachments[0].loadAction = MTLLoadActionLoad;
        pass.colorAttachments[0].storeAction = MTLStoreActionStoreAndMultisampleResolve;
        [[Commands() renderCommandEncoderWithDescriptor:pass] endEncoding];
    }
}

void MetalContext::Submit() {
    @autoreleasepool {
        EndRendering();
        auto commands = Commands();
        [commands commit];
        [commands waitUntilScheduled];
        // Commands are processed in order, so waiting for the last ones of a frame is sufficient
        frames[frame_number % frame_count].commands = nil;
    }
}

bool MetalContext::Present() {
    @autoreleasepool {
        EndRendering();
        auto commands = Commands();

        // Without this the picture would lag behind the frame of the window while the user resizes it
        const bool in_step = glfwGetCocoaView(window) && [glfwGetCocoaView(window) inLiveResize];
        layer.presentsWithTransaction = in_step;
        if (const BOOL wait = WindowSurface_WaitsForScreen(); layer.displaySyncEnabled != wait)
            layer.displaySyncEnabled = wait;

        // The frame must be committed in any case, as it may also contain changes of images
        id<CAMetalDrawable> drawable = window_color ? [layer nextDrawable] : nil;
        const bool show = drawable && drawable.texture.width == window_color.width && drawable.texture.height == window_color.height;
        if (show) {
            CopyWindow(drawable.texture);
            if (!in_step)
                [commands presentDrawable:drawable];
        }

        [commands addCompletedHandler:^(id<MTLCommandBuffer> finished) {
          if (finished.error)
              libqb_log_error("Metal: %s", finished.error.localizedDescription.UTF8String);
        }];
        [commands commit];
        if (show && in_step) {
            [commands waitUntilScheduled];
            [drawable present];
        }

        // Wait until the memory of the oldest frame can be used again
        auto &frame = frames[++frame_number % frame_count];
        if (frame.commands) {
            [frame.commands waitUntilCompleted];
            frame.commands = nil;
        }
        if (frame.blocks.size() > 1) { // replace them by a single one next time
            NSUInteger size = 0;
            for (const auto &block : frame.blocks)
                size += block.buffer.length;
            frame.blocks.clear();
            if (id<MTLBuffer> buffer = [device newBufferWithLength:size options:MTLResourceStorageModeShared | MTLResourceCPUCacheModeWriteCombined])
                frame.blocks.push_back({buffer, 0});
        } else if (!frame.blocks.empty()) {
            frame.blocks[0].used = 0;
        }
        return show;
    }
}
