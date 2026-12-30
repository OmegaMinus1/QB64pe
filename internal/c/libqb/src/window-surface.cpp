#include "libqb-common.h"

#include "window-surface.h"

std::unique_ptr<WindowSurface> WindowSurface_NewOpenGL();
#ifdef QB64_WINDOWS
std::unique_ptr<WindowSurface> WindowSurface_NewVulkan();
#endif
#ifdef QB64_MACOSX
std::unique_ptr<WindowSurface> WindowSurface_NewMetal();
#endif

std::unique_ptr<WindowSurface> WindowSurface_New(GraphicsApi api) {
#ifdef QB64_WINDOWS
    if (api == GraphicsApi::Vulkan)
        return WindowSurface_NewVulkan();
#endif
#ifdef QB64_MACOSX
    if (api == GraphicsApi::Metal)
        return WindowSurface_NewMetal();
#endif
    (void)api;
    return WindowSurface_NewOpenGL();
}
