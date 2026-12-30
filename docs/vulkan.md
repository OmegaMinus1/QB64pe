# Drawing with Vulkan

Programs draw their window with OpenGL. On Windows they can use Vulkan instead. This is a first version for trying it out: OpenGL stays the default, and nothing about a program has to be changed or compiled differently.

## Using it

Set the environment variable `QB64PE_RENDERER` to `vulkan` before starting a compiled program:

```bat
set QB64PE_RENDERER=vulkan
myprogram.exe
```

`QB64PE_RENDERER=opengl`, or not setting it, uses OpenGL.

Vulkan needs a graphics card and driver supporting Vulkan 1.3. OpenGL is used without any message if

- there is no such graphics card or driver,
- the program contains a `SUB _GL`, as the `_gl` commands only work with OpenGL,
- the program does not run on Windows.

To see which one is used, enable the log:

```bat
set QB64PE_LOG_HANDLERS=console
set QB64PE_LOG_SCOPES=libqb
set QB64PE_LOG_LEVEL=info
```

It contains `Using Vulkan for drawing` or `Using OpenGL for drawing`, and the reason if Vulkan was requested but cannot be used.

## Differences

Pictures are the same as with OpenGL, except for:

- The smoothed edges of triangles in the window can differ slightly.
- `_DEPTHBUFFER _CLEAR` always clears the depth buffer of the window or image. With OpenGL it has no effect if the last thing was drawn with `_DEPTHBUFFER LOCK`.
- Drawing a hardware image onto itself uses its content from before the command. The result is undefined with OpenGL.

## For developers

| File in `internal/c/libqb` | Purpose |
| :--- | :--- |
| `src/graphics-api.cpp` | Decides which graphics API is used |
| `src/renderer-vk.cpp` | Draws, implements `include/renderer.h` |
| `src/window-surface-vk.cpp` | Connects it to the window, implements `include/window-surface.h` |
| `src/vulkan-context.cpp` | Device, memory, frames and presentation |
| `include/win-child-window.h` | The native child window drawn to, also used by OpenGL |
| `shaders/` | Shader sources. Run `compile.sh` after changing them, this needs `glslc` of the Vulkan SDK. |

Building does not need the Vulkan SDK. The headers are in `internal/c/parts/core/vulkan`, and the functions are loaded when a program starts.

With the Vulkan SDK installed, set `QB64PE_VULKAN_DEBUG=1` to check for wrong use of Vulkan. The messages are written to the log as `Vulkan validation`. There should not be any. Without the SDK this setting makes Vulkan unavailable, so OpenGL is used.
