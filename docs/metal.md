# Drawing with Metal

Programs draw their window with OpenGL. On macOS they can use Metal instead, which is Apple's replacement for it. This is a first version for trying it out: OpenGL stays the default, and nothing about a program has to be changed or compiled differently.

## Using it

Set the environment variable `QB64PE_RENDERER` to `metal` when starting a compiled program in a terminal:

```sh
QB64PE_RENDERER=metal ./myprogram
```

`QB64PE_RENDERER=opengl`, or not setting it, uses OpenGL.

OpenGL is used without any message if there is no graphics card supporting Metal, or if the program does not run on macOS.

To see which one is used, enable the log:

```sh
export QB64PE_LOG_HANDLERS=console
export QB64PE_LOG_SCOPES=libqb
export QB64PE_LOG_LEVEL=info
```

It contains `Using Metal for drawing` or `Using OpenGL for drawing`, and the reason if Metal was requested but cannot be used.

## SUB _GL

The `_gl` commands still use OpenGL. It draws to memory shared with Metal, which puts the picture into the window. This also works with [`$GLVERSION`](modern-opengl.md), and nothing has to be changed in a program:

- The window is still framebuffer 0, and contains what was drawn before `SUB _GL`.
- Edges are smoothed as usual, and reading pixels of the window works.

There are two exceptions:

- `_MAPTRIANGLE` in 3D after `SUB _GL` is not hidden by anything drawn there. With OpenGL both use the same depth buffer, unless `$GLVERSION` is used.
- C or C++ code added with `DECLARE LIBRARY` must not select framebuffer 0 or read pixels of the window by itself, as these are replaced only for the `_gl` commands. It should restore the framebuffer it has found instead.

## Differences

Pictures are the same as with OpenGL, except for:

- Single colour values can differ by 1 of 255 in triangles.
- The smoothed edges of what `SUB _GL` draws can differ slightly.
- Drawing a hardware image onto itself uses its content from before the command. The result is undefined with OpenGL.

The first start after installing or updating macOS can take about 0.1 seconds longer, because macOS prepares the shaders. It remembers them afterwards.

This was tested on a Mac with an M5. Intel Macs and older versions of macOS have not been tested yet.

## For developers

| File in `internal/c/libqb` | Purpose |
| :--- | :--- |
| `src/graphics-api.cpp` | Decides which graphics API is used |
| `src/renderer-mtl.mm` | Draws, implements `include/renderer.h` |
| `src/window-surface-mtl.mm` | Connects it to the window, implements `include/window-surface.h` |
| `src/metal-context.mm` | Device, memory, frames and presentation |
| `src/mac-offscreen-gl.cpp` | OpenGL for `SUB _GL`, drawing to memory shared with Metal |
| `src/mac-gl-window.cpp` | The picture `SUB _GL` draws to, also used for `$GLVERSION` with OpenGL |
| `include/metal-shaders.h` | Shader sources, compiled by macOS when a program starts |

The Command Line Tools of Xcode are enough for building.

Set `MTL_DEBUG_LAYER=1` to let macOS check for wrong use of Metal, and also `MTL_SHADER_VALIDATION=1` to check the shaders. There should not be any messages except that the validation is enabled. A program is stopped when it does something wrong.
