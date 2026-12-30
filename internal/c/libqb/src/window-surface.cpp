#include "libqb-common.h"

#include "window-surface.h"

std::unique_ptr<WindowSurface> WindowSurface_NewOpenGL();
#ifdef QB64_WINDOWS
std::unique_ptr<WindowSurface> WindowSurface_NewVulkan();
#endif

std::unique_ptr<WindowSurface> WindowSurface_New(GraphicsApi api) {
#ifdef QB64_WINDOWS
    if (api == GraphicsApi::Vulkan)
        return WindowSurface_NewVulkan();
#endif
    (void)api;
    return WindowSurface_NewOpenGL();
}
