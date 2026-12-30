//----------------------------------------------------------------------------------------------------------------------
// Vulkan implementation of the window surface
//
// Drawing is done to an own image of the window size, see vulkan-context.h. It is copied to the window by Present().
//----------------------------------------------------------------------------------------------------------------------

#include "libqb-common.h"

#include "vulkan-context.h"
#include "window-surface.h"

#if defined(QB64_WINDOWS)
#    define GLFW_EXPOSE_NATIVE_WIN32
#    include <GLFW/glfw3native.h>

#    include "win-child-window.h"
#endif

class WindowSurfaceVK final : public WindowSurface {
  public:
    ~WindowSurfaceVK() override {
        Destroy();
    }

    void SetWindowHints() override {
        glfwWindowHint(GLFW_CLIENT_API, GLFW_NO_API);
    }

#if defined(QB64_WINDOWS)
    bool Create(GLFWwindow *window, const Events &events) override {
#else
    bool Create(GLFWwindow *window) override {
#endif
        VulkanContext_Set(&context);
        if (!context.CreateDevice()) {
            Destroy();
            return false;
        }

#if defined(QB64_WINDOWS)
        // Same as with OpenGL, this allows drawing while the window is being resized
        if (!childWindow.Create(window, events.refresh, events.dpi_change, events.tracking_limits) || !context.CreateSurface(childWindow.Handle())) {
#else
        if (!context.CreateSurface(window)) {
#endif
            Destroy();
            return false;
        }
        return true;
    }

    void Destroy() override {
        context.Destroy();
        if (VulkanContext_Get() == &context)
            VulkanContext_Set(nullptr);
#if defined(QB64_WINDOWS)
        childWindow.Destroy();
#endif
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

#if defined(QB64_WINDOWS)
    bool Bind() override {
        return true;
    }

    bool HasChildWindow() const override {
        return childWindow.Active();
    }

    bool Resize() override {
        return childWindow.Resize();
    }

    void RequestRefresh() override {
        childWindow.RequestRefresh();
    }
#endif

  private:
    VulkanContext context;
#if defined(QB64_WINDOWS)
    WinChildWindow childWindow;
#endif
};

std::unique_ptr<WindowSurface> WindowSurface_NewVulkan() {
    return std::make_unique<WindowSurfaceVK>();
}
