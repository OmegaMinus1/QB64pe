#include "libqb-common.h"

#include "graphics-api.h"
#include "logging.h"

#include <cstdlib>
#include <string>

// Defined in libqb.cpp: does the program contain SUB _GL?
extern const bool program_uses_opengl;

static GraphicsApi active_api = GraphicsApi::OpenGL;

std::vector<GraphicsApi> GraphicsApi_GetCandidates() {
    std::vector<GraphicsApi> candidates;

    const char *value = getenv("QB64PE_RENDERER");
    const std::string requested = value ? value : "";

    if (requested == "vulkan") {
#ifdef QB64_WINDOWS
        if (program_uses_opengl)
            libqb_log_warn("Vulkan was requested, but this program uses OpenGL commands");
        else
            candidates.push_back(GraphicsApi::Vulkan);
#else
        libqb_log_warn("Vulkan was requested, but is not supported on this system yet");
#endif
    } else if (requested == "metal") {
#ifdef QB64_MACOSX
        if (program_uses_opengl)
            libqb_log_warn("Metal was requested, but this program uses OpenGL commands");
        else
            candidates.push_back(GraphicsApi::Metal);
#else
        libqb_log_warn("Metal was requested, but only exists on macOS");
#endif
    } else if (!requested.empty() && requested != "opengl") {
        libqb_log_warn("Unknown value for QB64PE_RENDERER: '%s'", requested.c_str());
    }

    candidates.push_back(GraphicsApi::OpenGL);
    return candidates;
}

GraphicsApi GraphicsApi_GetActive() {
    return active_api;
}

void GraphicsApi_SetActive(GraphicsApi api) {
    active_api = api;
}

const char *GraphicsApi_GetName(GraphicsApi api) {
    switch (api) {
    case GraphicsApi::Vulkan:
        return "Vulkan";
    case GraphicsApi::Metal:
        return "Metal";
    default:
        return "OpenGL";
    }
}
