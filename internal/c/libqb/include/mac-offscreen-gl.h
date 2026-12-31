//----------------------------------------------------------------------------------------------------------------------
// OpenGL for SUB _GL while the window uses Metal (macOS)
//
// This provides an OpenGL context which behaves like the one of a window, but draws to memory shared with Metal.
//----------------------------------------------------------------------------------------------------------------------

#pragma once

#include "mac-gl-window.h"

// All functions must be called on the thread owning the window. The context stays active on it.
class MacOffscreenGL {
  public:
    ~MacOffscreenGL() {
        Destroy();
    }

    bool Create();
    void Destroy();

    // NULL if there is none
    CGLContextObj Context() const {
        return context;
    }

    // Returns the surface for a window of this size, NULL if this failed. A new one is created if the size has changed.
    IOSurfaceRef Prepare(int w, int h);

    // Puts the content of the surface into the "window". Its first row is at the top.
    void Load();
    // Puts the content of the "window" into the surface. Its first row is at the bottom.
    void Store();

    void SetViewport(int w, int h);
    void GetClearColor(float color[4]) const;

  private:
    CGLContextObj context = nullptr;
    MacGLWindow window;
    IOSurfaceRef surface = nullptr;
    int width = 0;
    int height = 0;
    GLuint program = 0;
};

// The OpenGL of the current window, NULL if it is not used together with Metal
MacOffscreenGL *MacOffscreenGL_Get();
void MacOffscreenGL_Set(MacOffscreenGL *gl);
