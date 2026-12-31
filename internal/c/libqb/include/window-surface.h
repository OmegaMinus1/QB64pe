//----------------------------------------------------------------------------------------------------------------------
// Connects a window to a graphics API
//
// glut-emu.cpp owns the window and its events, and uses this for everything which depends on the graphics API: preparing
// the window for it, selecting what is drawn to, and showing finished frames. The drawing itself is done by the
// matching Renderer (renderer.h). There are implementations using OpenGL (window-surface-gl.cpp), Vulkan
// (window-surface-vk.cpp) and Metal (window-surface-mtl.mm).
//
// All functions must be called on the thread owning the window.
//----------------------------------------------------------------------------------------------------------------------

#pragma once

#include "libqb-common.h"

#include "graphics-api.h"

#define GLFW_INCLUDE_NONE // this and the including files must not depend on a graphics API
#include <GLFW/glfw3.h>

#include <memory>

#ifdef QB64_WINDOWS
#    include <windows.h>
#endif

class WindowSurface {
  public:
#ifdef QB64_WINDOWS
    // Native window messages the owner has to handle, as GLFW does not report them (sufficiently)
    struct Events {
        void (*refresh)(GLFWwindow *window);
        void (*dpi_change)(GLFWwindow *window, bool beginning);
        void (*tracking_limits)(GLFWwindow *window, MINMAXINFO &limits);
    };
#endif

    virtual ~WindowSurface() = default;

    // Sets the GLFW window hints needed by the graphics API. Called right before the window is created.
    virtual void SetWindowHints() = 0;

    // Initializes the graphics API for a new window. The surface is not usable if this fails.
#ifdef QB64_WINDOWS
    virtual bool Create(GLFWwindow *window, const Events &events) = 0;
#else
    virtual bool Create(GLFWwindow *window) = 0;
#endif

    // Must be called before the window is destroyed. Does nothing without a surface.
    virtual void Destroy() = 0;

    // Shows the finished frame. Returns false if this is not possible right now, and the frame should be drawn again.
    virtual bool Present() = 0;

    // Handles for native interop, NULL if there is no such thing
    virtual const void *GetNativeContext() const = 0;
    virtual const void *GetNativeDrawable() const = 0;

#ifdef QB64_WINDOWS
    // Selects the surface for drawing, as other code may have changed this. Drawing is not possible if this fails.
    virtual bool Bind() = 0;

    // Is drawing done to an own native child window, instead of directly to the GLFW window?
    // Without one the following functions have nothing to do.
    virtual bool HasChildWindow() const = 0;

    // Adjusts the child window to the size of the window
    virtual bool Resize() = 0;

    // Asks for a refresh event while the window is being moved or resized by the user
    virtual void RequestRefresh() = 0;
#endif
};

std::unique_ptr<WindowSurface> WindowSurface_New(GraphicsApi api);

// Should showing a frame wait for the screen? Not if a program with a SUB _GL asks for more frames
// than it shows, with _FPS.
bool WindowSurface_WaitsForScreen();
