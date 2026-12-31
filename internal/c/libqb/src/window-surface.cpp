#include "libqb-common.h"

#include "window-surface.h"

// Defined in libqb.cpp
extern const bool program_uses_opengl; // is there a SUB _GL?
extern double max_fps;                 // set by _FPS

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

bool WindowSurface_WaitsForScreen() {
    if (!program_uses_opengl)
        return true;
    static double checked_fps = 0;
    static bool waits = true;
    if (max_fps != checked_fps) { // asking for the video mode takes time
        checked_fps = max_fps;
        const auto monitor = glfwGetPrimaryMonitor(); // there may be none, as with a closed laptop
        const auto mode = monitor ? glfwGetVideoMode(monitor) : nullptr;
        waits = !mode || mode->refreshRate <= 0 || max_fps <= mode->refreshRate + 1; // 59.94 Hz is reported as 59
    }
    return waits;
}
