//----------------------------------------------------------------------------------------------------------------------
// Selects the graphics API used for drawing
//
// OpenGL is the default. The environment variable QB64PE_RENDERER asks for something else: 'vulkan' on Windows, or 'metal'
// on macOS. OpenGL is used if this is not available. Programs using SUB _GL can not use Vulkan.
//----------------------------------------------------------------------------------------------------------------------

#pragma once

#include <vector>

enum class GraphicsApi { OpenGL, Vulkan, Metal };

// The APIs to try, best first. The last one is always OpenGL.
std::vector<GraphicsApi> GraphicsApi_GetCandidates();

// The API of the current window, only valid after the window was created
GraphicsApi GraphicsApi_GetActive();
void GraphicsApi_SetActive(GraphicsApi api);

const char *GraphicsApi_GetName(GraphicsApi api);
