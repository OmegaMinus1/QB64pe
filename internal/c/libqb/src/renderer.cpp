#include "libqb-common.h"

#include "graphics-api.h"
#include "renderer.h"

Renderer &Renderer_GetOpenGL();
#ifdef QB64_WINDOWS
Renderer &Renderer_GetVulkan();
#endif

Renderer &Renderer_Get() {
#ifdef QB64_WINDOWS
    if (GraphicsApi_GetActive() == GraphicsApi::Vulkan)
        return Renderer_GetVulkan();
#endif
    return Renderer_GetOpenGL();
}
