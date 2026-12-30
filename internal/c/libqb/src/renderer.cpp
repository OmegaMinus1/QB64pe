#include "libqb-common.h"

#include "graphics-api.h"
#include "renderer.h"

Renderer &Renderer_GetOpenGL();
#ifdef QB64_WINDOWS
Renderer &Renderer_GetVulkan();
#endif
#ifdef QB64_MACOSX
Renderer &Renderer_GetMetal();
#endif

Renderer &Renderer_Get() {
#ifdef QB64_WINDOWS
    if (GraphicsApi_GetActive() == GraphicsApi::Vulkan)
        return Renderer_GetVulkan();
#endif
#ifdef QB64_MACOSX
    if (GraphicsApi_GetActive() == GraphicsApi::Metal)
        return Renderer_GetMetal();
#endif
    return Renderer_GetOpenGL();
}
