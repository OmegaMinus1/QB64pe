//----------------------------------------------------------------------------------------------------------------------
// Drawing interface between libqb and a graphics API
//
// libqb.cpp decides what is drawn, tracks which modes are active and only calls this when something has to change.
// Everything specific to a graphics API belongs in an implementation of this interface. These use OpenGL
// (renderer-gl.cpp), Vulkan (renderer-vk.cpp) and Metal (renderer-mtl.mm). See graphics-api.h for which one is used.
//
// - All functions must be called on the thread owning the window, after the window was created.
// - Handles are never 0, except where noted.
// - Modes are the *_MODE__ constants of graphics.h. The UNKNOWN ones are never passed.
//----------------------------------------------------------------------------------------------------------------------

#pragma once

#include <cstdint>

struct Renderer_Texture {
    int32_t handle;
    // PO2_FIX__OFF, or how the pixels were changed because the size is not supported by the graphics card.
    // In this case w & h are the dimensions to be used when calculating texture co-ordinates.
    int32_t PO2_fix;
    int32_t w;
    int32_t h;
};

class Renderer {
  public:
    virtual ~Renderer() = default;

    // Must be called once, before anything else
    virtual void Initialize() = 0;

    // Is rendering to textures fully supported?
    virtual bool SupportsRenderTargets() const = 0;

    /* Textures */

    // Pixels are 32-bit BGRA with the top row first. NULL leaves the content undefined.
    // The new texture replaces the one selected by BindTexture().
    virtual Renderer_Texture CreateTexture(int32_t w, int32_t h, const uint32_t *pixels) = 0;
    virtual void DestroyTexture(int32_t texture) = 0; // 0 is ignored
    // Selects the texture used by DrawTriangles(), SetTextureFilter() and SetTextureWrap()
    virtual void BindTexture(int32_t texture) = 0;
    virtual void SetTextureFilter(int32_t shrunk, int32_t stretched, int32_t PO2_fix) = 0;
    virtual void SetTextureWrap(int32_t mode) = 0;

    /* Render targets */

    // Allows drawing onto a texture and makes it the current target
    virtual int32_t CreateRenderTarget(int32_t texture) = 0;
    virtual void DestroyRenderTarget(int32_t target) = 0;
    virtual void BindRenderTarget(int32_t target) = 0; // 0 is the window
    // Adds a cleared depth buffer to the current target. Replaces the texture selected by BindTexture().
    virtual int32_t CreateDepthBuffer(int32_t w, int32_t h) = 0;
    virtual void DestroyDepthBuffer(int32_t depth_buffer) = 0;
    virtual void ClearColorAndDepth() = 0;
    virtual void ClearDepth() = 0;

    /* Modes */

    // Prepares for DrawTriangles(). Required at first, and again after ResetState().
    virtual void BeginTriangles() = 0;
    virtual void SetAlpha(int32_t mode) = 0;
    virtual void SetDepthBuffer(int32_t mode) = 0;
    virtual void SetCull(int32_t mode, int32_t previous_mode) = 0;

    /* Projections */

    // 'w' & 'h' are the units used by vertices, 'viewport_w' & 'viewport_h' the real pixels of the target.
    // 2D: the origin is at the top-left of the window, but on the first row in memory of a texture
    virtual void SetView2D(int32_t w, int32_t h, int32_t viewport_w, int32_t viewport_h, bool is_window) = 0;
    // 3D: 'fov' is the vertical field of view in degrees
    virtual void SetView3D(int32_t w, int32_t h, int32_t viewport_w, int32_t viewport_h, float fov, bool is_window) = 0;

    /* Drawing */

    // 2 texture co-ordinates per vertex, 'components' is 2 (x, y) or 3 (x, y, z)
    virtual void DrawTriangles(const float *vertices, int32_t components, const float *texcoords, int32_t vertex_count) = 0;

    /* SUB _GL */

    // Provides a clean state with the window as target. All modes, bindings and views are lost.
    virtual void ResetState() = 0;
    // Called right before and after SUB _GL
    virtual void BeginUserCode() {}
    // Turns off everything user code may have left active which interferes with our drawing
    virtual void EndUserCode() = 0;
};

// The renderer for the graphics API of the window
Renderer &Renderer_Get();
