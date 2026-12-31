//----------------------------------------------------------------------------------------------------------------------
// Metal implementation of the window surface
//----------------------------------------------------------------------------------------------------------------------

#include "libqb-common.h"

#include "mac-offscreen-gl.h"
#include "metal-context.h"
#include "window-surface.h"

#include <Cocoa/Cocoa.h>

// Defined in libqb.cpp: does the program contain SUB _GL?
extern const bool program_uses_opengl;

class WindowSurfaceMTL final : public WindowSurface {
  public:
    ~WindowSurfaceMTL() override {
        Destroy();
    }

    void SetWindowHints() override {
        glfwWindowHint(GLFW_CLIENT_API, GLFW_NO_API);
    }

    bool Create(GLFWwindow *window) override {
        if (!context.Create(window) || (program_uses_opengl && !gl.Create())) {
            Destroy();
            return false;
        }
        MetalContext_Set(&context);
        if (gl.Context())
            MacOffscreenGL_Set(&gl);
        return true;
    }

    void Destroy() override {
        if (MetalContext_Get() == &context)
            MetalContext_Set(nullptr);
        context.Destroy();
        if (MacOffscreenGL_Get() == &gl)
            MacOffscreenGL_Set(nullptr);
        native_gl = nil;
        gl.Destroy();
    }

    bool Present() override {
        return context.Present();
    }

    // The context used by SUB _GL
    const void *GetNativeContext() const override {
        if (!native_gl && gl.Context())
            native_gl = [[NSOpenGLContext alloc] initWithCGLContextObj:CGLContextObj(gl.Context())];
        return (__bridge const void *)native_gl;
    }

    const void *GetNativeDrawable() const override {
        return nullptr;
    }

  private:
    MetalContext context;
    MacOffscreenGL gl; // only created if the program needs it
    mutable NSOpenGLContext *native_gl = nil;
};

std::unique_ptr<WindowSurface> WindowSurface_NewMetal() {
    return std::make_unique<WindowSurfaceMTL>();
}
