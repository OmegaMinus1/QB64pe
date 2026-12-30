//----------------------------------------------------------------------------------------------------------------------
// Metal implementation of the window surface
//----------------------------------------------------------------------------------------------------------------------

#include "libqb-common.h"

#include "metal-context.h"
#include "window-surface.h"

class WindowSurfaceMTL final : public WindowSurface {
  public:
    ~WindowSurfaceMTL() override {
        Destroy();
    }

    void SetWindowHints() override {
        glfwWindowHint(GLFW_CLIENT_API, GLFW_NO_API);
    }

    bool Create(GLFWwindow *window) override {
        if (!context.Create(window)) {
            Destroy();
            return false;
        }
        MetalContext_Set(&context);
        return true;
    }

    void Destroy() override {
        if (MetalContext_Get() == &context)
            MetalContext_Set(nullptr);
        context.Destroy();
    }

    bool Present() override {
        return context.Present();
    }

    // There is no equivalent of these
    const void *GetNativeContext() const override {
        return nullptr;
    }

    const void *GetNativeDrawable() const override {
        return nullptr;
    }

  private:
    MetalContext context;
};

std::unique_ptr<WindowSurface> WindowSurface_NewMetal() {
    return std::make_unique<WindowSurfaceMTL>();
}
