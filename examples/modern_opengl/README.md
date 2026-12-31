# Modern OpenGL examples

Seven programs using shaders and other features newer than OpenGL 1.1. They get harder from top to bottom. The [guide](../../docs/modern-opengl.md) explains how to use the `_gl` commands in your own programs.

| Program | What you see | What it shows | Needs OpenGL |
|---|---|---|---|
| [01_shader_triangle.bas](01_shader_triangle.bas) | A spinning triangle | Shaders, uniforms, vertex buffers and vertex arrays | 3.3 |
| [02_textured_cube.bas](02_textured_cube.bas) | A lit cube, its texture is painted with BASIC commands | Index buffers, matrices, textures, mipmaps, samplers | 3.3 |
| [03_instancing.bas](03_instancing.bas) | A wave of 10,000 cubes | Instancing, uniform buffers, timer queries | 3.3 |
| [04_glow.bas](04_glow.bas) | Glowing cubes | Framebuffers, multisampling, HDR, several outputs, full screen effects | 3.3 |
| [05_compute_particles.bas](05_compute_particles.bas) | 200,000 particles | Compute shaders, storage buffers, indirect drawing | 4.3 |
| [06_tessellation.bas](06_tessellation.bas) | A landscape which gets finer close to the viewer | Tessellation and geometry shaders | 4.0 |
| [07_feature_tour.bas](07_feature_tour.bas) | A printed report | Direct state access, persistent buffers, fences, texture arrays, transform feedback, queries, program pipelines, debug log | 4.5 |

If your graphics driver is too old for a program, it tells you and quits. On macOS, 05 and 07 can not run, as it has OpenGL 4.1 at most.

For a sky, weather, ray tracing and path tracing, see the [Photon library](../photon/README.md).

## Running

Open a program in the IDE and press F5, or compile it from the QB64-PE folder. On Windows:

```
qb64pe.exe -x examples\modern_opengl\01_shader_triangle.bas -o triangle.exe
```

These only work with a QB64-PE which has the newer `_gl` commands and `$GLVERSION`. Others stop with a compile error.

## Controls

| Key | Program | Action |
|---|---|---|
| ESC | All | Quit |
| Space | 04 | Glow on and off |
| Space | 06 | Triangle edges on and off |
| `+` and `-` | 06 | More or less detail |
| Mouse | 05 | Attracts the particles |

## Using the helpers

`gl_helpers.bi` and `gl_helpers.bm` are shared by all programs, and can be used in your own ones. Include the first at the top and the second at the very end.

| Helper | Purpose |
|---|---|
| `glsl text$` | Adds a line to the next shader |
| `glAddShader program, kind` | Compiles these lines and attaches the shader to a program |
| `glLink program` | Links the program |
| `glNeeds(major, minor)` | Is false if the driver does not have this OpenGL version |
| `glWindowSize w, h` | Gets the window size in real pixels |
| `glCheck` | Looks for OpenGL errors, call it at the end of a frame |
| `glRunning` | For the main loop, is false after ESC, closing the window, or an error (which it shows) |
| `glMakeCube` | Puts a cube into the bound vertex array |
| `matIdentity`, `matMultiply`, `matPerspective`, `matTranslate`, `matRotate` | Matrices |

Errors are collected in `glError$`. Start your `SUB _GL` with `IF LEN(glError$) THEN EXIT SUB`, so nothing is drawn with a broken shader.
