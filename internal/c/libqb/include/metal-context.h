//----------------------------------------------------------------------------------------------------------------------
// Metal device, frames and presentation (macOS)
//
// This is shared by the window surface (window-surface-mtl.mm) and the renderer (renderer-mtl.mm). The window is drawn
// to a multisampled image of our own, as its content has to be kept while drawing to other targets in between. It is
// copied to the window by Present().
//
// All functions must be called on the thread owning the window. Only include this from Objective-C++ files.
//----------------------------------------------------------------------------------------------------------------------

#pragma once

#include <Metal/Metal.h>
#include <QuartzCore/CAMetalLayer.h>

#include <vector>

struct GLFWwindow;

// Memory for data used by the current frame only
struct MetalSlice {
    id<MTLBuffer> buffer = nil; // nil if there is not enough memory
    NSUInteger offset = 0;
    void *data = nullptr;
};

class MetalContext {
  public:
    static constexpr MTLPixelFormat color_format = MTLPixelFormatBGRA8Unorm;
    static constexpr MTLPixelFormat depth_format = MTLPixelFormatDepth32Float;
    static constexpr NSUInteger window_samples = 4; // supported by all devices

    ~MetalContext() {
        Destroy();
    }

    bool Create(GLFWwindow *window);
    void Destroy();

    id<MTLDevice> Device() const {
        return device;
    }

    // Creates a texture, which is undefined at first. Returns nil if there is not enough memory.
    id<MTLTexture> CreateTexture(NSUInteger w, NSUInteger h, MTLPixelFormat format, MTLTextureUsage usage, NSUInteger samples, MTLStorageMode storage);

    // The commands of the current frame
    id<MTLCommandBuffer> Commands();
    MetalSlice Allocate(NSUInteger size);

    // Starts drawing to a target, or continues with it. Changing the target or clearing needs EndRendering() before.
    // The depth image can be nil. Returns nil if this is not possible.
    id<MTLRenderCommandEncoder> BeginRendering(id<MTLTexture> color, id<MTLTexture> depth, bool clears_color = false, bool clears_depth = false);
    void EndRendering();

    // Adjusts the images below to the size of the window, call this before drawing a new frame
    void PrepareWindow();
    // Copies the window to a texture of the same size
    void CopyWindow(id<MTLTexture> target);
    // Starts processing the commands so far. What they change can be used by others afterwards.
    void Submit();
    // Finishes the frame. Returns false if it could not be shown.
    bool Present();

    id<MTLTexture> window_color = nil;
    id<MTLTexture> window_depth = nil;
    MTLClearColor clear_color = MTLClearColorMake(0, 0, 0, 1);

  private:
    struct Block {
        id<MTLBuffer> buffer;
        NSUInteger used;
    };

    struct Frame {
        id<MTLCommandBuffer> commands = nil;
        std::vector<Block> blocks;
    };

    static constexpr int frame_count = 3; // at most this many are processed at the same time
    static constexpr NSUInteger block_size = 1024 * 1024;

    GLFWwindow *window = nullptr;
    CAMetalLayer *layer = nil;
    id<MTLDevice> device = nil;
    id<MTLCommandQueue> queue = nil;
    id<MTLRenderCommandEncoder> encoder = nil;
    Frame frames[frame_count];
    unsigned frame_number = 0;
};

// The context of the current window, NULL if it does not use Metal
MetalContext *MetalContext_Get();
void MetalContext_Set(MetalContext *context);
