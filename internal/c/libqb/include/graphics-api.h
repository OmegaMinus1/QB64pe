//----------------------------------------------------------------------------------------------------------------------
// Selects the graphics API used for drawing
//
// OpenGL is the default. The environment variable QB64PE_RENDERER=vulkan asks for Vulkan, which falls back to OpenGL if
// it is not available. Programs using SUB _GL always use OpenGL.
//----------------------------------------------------------------------------------------------------------------------

#pragma once

#include <vector>

enum class GraphicsApi { OpenGL, Vulkan };

// The APIs to try, best first. The last one is always OpenGL.
std::vector<GraphicsApi> GraphicsApi_GetCandidates();

// The API of the current window, only valid after the window was created
GraphicsApi GraphicsApi_GetActive();
void GraphicsApi_SetActive(GraphicsApi api);

const char *GraphicsApi_GetName(GraphicsApi api);
