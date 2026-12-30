# Modern OpenGL with the _gl commands

QB64-PE provides the complete core of OpenGL 1.0 to 4.6 (compatibility profile) as `_gl` commands. This guide explains how to use the parts which are newer than OpenGL 1.1: shaders, buffers, framebuffers, compute shaders and so on. For complete programs see [examples/modern_opengl](../examples/modern_opengl/README.md).

It does not explain OpenGL itself. The commands behave as in the official documentation, for which [docs.gl](https://docs.gl) and the [Khronos reference](https://registry.khronos.org/OpenGL-Refpages/gl4/) are good sources. Put a `_` in front of the names found there: `glUseProgram` is `_glUseProgram`, and `GL_ARRAY_BUFFER` is `_GL_ARRAY_BUFFER`.

- [SUB _GL](#sub-_gl)
- [Parameter types](#parameter-types)
- [A complete program](#a-complete-program)
- [Recipes](#recipes)
- [Versions and drivers](#versions-and-drivers)
- [Finding errors](#finding-errors)
- [Limits](#limits)

## SUB _GL

All `_gl` commands must be used in a sub named `_GL`, or in subs and functions called from there. QB64-PE calls it for every frame, you never call it yourself. The main program is paused meanwhile, so both can safely share variables.

```basic
SUB _GL STATIC
    IF started = 0 THEN
        started = -1
        'create shaders, buffers and textures here, once
    END IF
    'draw here, every frame
END SUB
```

- **Use `STATIC`**, otherwise the variables holding your programs and buffers are lost after every frame.
- **Bind everything again in every frame.** After `SUB _GL` returns, QB64-PE draws its own screen with old style OpenGL. For that it switches off the active program, program pipeline, vertex array, vertex attributes, framebuffer, sampler of texture unit 0, and the array, element, pixel pack and pixel unpack buffers. The objects themselves and their content stay intact.
- **Use a vertex array.** It remembers the buffers and attributes, so binding that one object brings all of them back.
- **`END` and `SYSTEM` are not allowed** in `SUB _GL`. Set a shared variable, and let the main program quit.
- **The window size** in real pixels is in `_GL_VIEWPORT` at the start of `SUB _GL`. It differs from `_WIDTH` and `_HEIGHT` if the display is scaled.

`_GLRENDER` sets the order. With `_GLRENDER _BEHIND` the normal BASIC screen is drawn over your OpenGL picture, which is handy for text. Make it see-through with `CLS , 0` on a 32-bit `SCREEN`.

## Parameter types

| In the OpenGL documentation | In BASIC |
|---|---|
| `GLenum`, `GLuint`, `GLbitfield` | `_UNSIGNED LONG` |
| `GLint`, `GLsizei` | `LONG` |
| `GLfloat` / `GLdouble` | `SINGLE` / `DOUBLE` |
| `GLboolean` | `_UNSIGNED _BYTE`, use `_GL_TRUE` and `_GL_FALSE` |
| `GLsizeiptr`, `GLintptr`, `GLint64` | `_INTEGER64` |
| `GLuint64` | `_UNSIGNED _INTEGER64` |
| `const GLchar *` (a name or text) | `STRING` |
| Any other pointer | `_OFFSET` |
| `GLsync`, or a returned pointer | `_OFFSET` |

For values passed directly any numeric type will do, they are converted. **With `_OFFSET` the variable must have exactly the listed type**, as OpenGL reads or writes its memory directly.

### Pointers

Pass the `_OFFSET` of a variable, or of an array with empty brackets. For `NULL` simply pass `0`.

```basic
DIM buffer AS _UNSIGNED LONG, vertices(5) AS SINGLE
_glGenBuffers 1, _OFFSET(buffer)
_glBindBuffer _GL_ARRAY_BUFFER, buffer
_glBufferData _GL_ARRAY_BUFFER, 6 * 4, _OFFSET(vertices()), _GL_STATIC_DRAW
```

Sizes are in bytes, unless documented otherwise. Some pointers are really a position inside the bound buffer, there you pass a normal number, like the last value of `_glVertexAttribPointer`.

### Text

Names and other input text are normal strings. The terminating `CHR$(0)` is added for you.

```basic
location = _glGetUniformLocation(program, "tint")
```

Text which OpenGL *returns* through a pointer needs a fixed length string:

```basic
DIM info AS STRING * 2000, length AS LONG
_glGetProgramInfoLog program, LEN(info), _OFFSET(length), _OFFSET(info)
PRINT LEFT$(info, length)
```

`_glGetString` and `_glGetStringi` directly return a string.

### Lists of texts

A few commands, `_glShaderSource` being the important one, want a list of strings (`const GLchar *const*`). This is a pointer to a pointer:

```basic
DIM source AS STRING, sourcePtr AS _OFFSET
source = "..." + CHR$(0) 'here you must add the CHR$(0) yourself
sourcePtr = _OFFSET(source)
_glShaderSource shader, 1, _OFFSET(sourcePtr), 0
```

Take the `_OFFSET` right before the call, as strings can move in memory. The other ones are `_glCreateShaderProgramv`, `_glTransformFeedbackVaryings` and `_glGetUniformIndices`.

### Commands which return a value

These are functions, so the result must be used. This is easily missed with `_glUnmapBuffer`:

```basic
IF _glUnmapBuffer(_GL_ARRAY_BUFFER) = _GL_FALSE THEN PRINT "The buffer content was lost"
```

## A complete program

This draws an orange triangle, without any helper files. Press ESC to quit.

<!-- complete -->
```basic
DIM SHARED problem$
SCREEN _NEWIMAGE(800, 600, 32)
DO
    _LIMIT 60
LOOP UNTIL _KEYDOWN(27) OR LEN(problem$) > 0
IF LEN(problem$) THEN PRINT problem$: END
SYSTEM

SUB _GL STATIC
    DIM AS _UNSIGNED LONG program, vertexArray, buffer
    DIM AS LONG started, tint
    DIM vertices(5) AS SINGLE

    IF started = 0 THEN
        started = -1
        nl$ = CHR$(10) 'GLSL needs a line break after #version

        program = _glCreateProgram
        addShader program, _GL_VERTEX_SHADER, "#version 330 core" + nl$ + _
            "layout(location = 0) in vec2 position;" + _
            "void main() { gl_Position = vec4(position, 0.0, 1.0); }"
        addShader program, _GL_FRAGMENT_SHADER, "#version 330 core" + nl$ + _
            "uniform vec4 tint; out vec4 pixel;" + _
            "void main() { pixel = tint; }"
        _glLinkProgram program
        tint = _glGetUniformLocation(program, "tint")

        vertices(0) = -.7: vertices(1) = -.6
        vertices(2) = .7: vertices(3) = -.6
        vertices(4) = 0: vertices(5) = .7

        _glGenVertexArrays 1, _OFFSET(vertexArray)
        _glBindVertexArray vertexArray
        _glGenBuffers 1, _OFFSET(buffer)
        _glBindBuffer _GL_ARRAY_BUFFER, buffer
        _glBufferData _GL_ARRAY_BUFFER, 6 * 4, _OFFSET(vertices()), _GL_STATIC_DRAW
        _glVertexAttribPointer 0, 2, _GL_FLOAT, _GL_FALSE, 0, 0
        _glEnableVertexAttribArray 0
    END IF

    _glUseProgram program
    _glUniform4f tint, 1, .5, 0, 1
    _glBindVertexArray vertexArray
    _glDrawArrays _GL_TRIANGLES, 0, 3
END SUB

SUB addShader (program AS _UNSIGNED LONG, kind AS _UNSIGNED LONG, text$)
    DIM shader AS _UNSIGNED LONG, source AS STRING, sourcePtr AS _OFFSET
    DIM ok AS LONG, length AS LONG, info AS STRING * 2000

    shader = _glCreateShader(kind)
    source = text$ + CHR$(0): sourcePtr = _OFFSET(source)
    _glShaderSource shader, 1, _OFFSET(sourcePtr), 0
    _glCompileShader shader
    _glGetShaderiv shader, _GL_COMPILE_STATUS, _OFFSET(ok)
    IF ok = 0 THEN
        _glGetShaderInfoLog shader, LEN(info), _OFFSET(length), _OFFSET(info)
        problem$ = LEFT$(info, length)
    END IF
    _glAttachShader program, shader
END SUB
```

## Recipes

### A texture from an image

BASIC images store their pixels as blue, green, red, alpha, which is `_GL_BGRA`. The first row is the top one, so the texture coordinate 0 is the *upper* edge.

```basic
DIM image AS LONG, texture AS _UNSIGNED LONG, m AS _MEM
image = _LOADIMAGE("picture.png", 32)
m = _MEMIMAGE(image)
_glGenTextures 1, _OFFSET(texture)
_glBindTexture _GL_TEXTURE_2D, texture
_glTexImage2D _GL_TEXTURE_2D, 0, _GL_RGBA8, _WIDTH(image), _HEIGHT(image), 0, _GL_BGRA, _GL_UNSIGNED_BYTE, m.OFFSET
_glGenerateMipmap _GL_TEXTURE_2D
_MEMFREE m
_FREEIMAGE image
```

### Drawing into a texture

```basic
DIM framebuffer AS _UNSIGNED LONG
_glGenFramebuffers 1, _OFFSET(framebuffer)
_glBindFramebuffer _GL_FRAMEBUFFER, framebuffer
_glFramebufferTexture2D _GL_FRAMEBUFFER, _GL_COLOR_ATTACHMENT0, _GL_TEXTURE_2D, texture, 0
IF _glCheckFramebufferStatus(_GL_FRAMEBUFFER) <> _GL_FRAMEBUFFER_COMPLETE THEN PRINT "This does not work"
'...draw...
_glBindFramebuffer _GL_FRAMEBUFFER, 0 'back to the window
```

Also set the viewport to the size of the texture, and back again for the window.

### Matrices

Use a `SINGLE` array of 16 elements, filled column by column.

```basic
DIM matrix(15) AS SINGLE
_glUniformMatrix4fv _glGetUniformLocation(program, "model"), 1, _GL_FALSE, _OFFSET(matrix())
```

### Reading a mapped buffer

The returned `_OFFSET` can be used with `_MEM`.

```basic
DIM p AS _OFFSET, m AS _MEM
p = _glMapBuffer(_GL_ARRAY_BUFFER, _GL_READ_ONLY)
m = _MEM(p, 24) 'the size in bytes
first! = _MEMGET(m, m.OFFSET, SINGLE)
_MEMFREE m
IF _glUnmapBuffer(_GL_ARRAY_BUFFER) = _GL_FALSE THEN PRINT "The buffer content was lost"
```

### Running a compute shader (OpenGL 4.3)

```basic
_glUseProgram computeProgram
_glBindBufferBase _GL_SHADER_STORAGE_BUFFER, 0, storage
_glDispatchCompute 64, 1, 1
_glMemoryBarrier _GL_SHADER_STORAGE_BARRIER_BIT 'before another shader reads the results
```

## Versions and drivers

Which commands work depends on the graphics driver. Check the version once, before using newer commands:

```basic
IF VAL(LEFT$(_glGetString(_GL_VERSION), 3)) < 3.3 THEN problem$ = "This program needs OpenGL 3.3"
```

| Version | Some of the additions |
|---|---|
| 1.5 | Vertex buffers |
| 2.0 | Shaders |
| 3.0 | Vertex arrays, framebuffers |
| 3.1 to 3.3 | Instancing, uniform buffers, geometry shaders, samplers, timer queries |
| 4.0 | Tessellation |
| 4.3 | Compute shaders, shader storage buffers, debug messages |
| 4.4, 4.5 | Persistent buffers, direct state access |

[glext.h](../internal/c/parts/core/gl_header_for_parsing/glext.h) lists all commands and constants by version.

### macOS

macOS has OpenGL 2.1 for programs using old style commands such as `_glBegin`, and OpenGL 4.1 for those which don't. By default you get 2.1. For the newer one, put the version your program needs at the top:

```basic
$GLVERSION:3.3
```

- **Everything old is gone** from `SUB _GL` then: `_glBegin`, `_glVertex`, `_glMatrixMode`, `_glLight`, `_glEnable _GL_TEXTURE_2D` and so on only cause an OpenGL error. Use shaders, buffers and a vertex array for all drawing, and start your shaders with `#version 330 core` or higher. Triangles are possible, `_GL_QUADS` are not.
- You get the newest version there is, which is 4.1. So still check the version if you need more. Compute shaders and everything else added after 4.1 are not available.
- Versions up to 2.1 change nothing. If the line is there more than once, for example in an included file, the highest version counts.
- Other systems ignore it, as their drivers offer old and new commands together. It is good to have the line anyway, so your program works on macOS too.

## Finding errors

- **`_GL command called outside of SUB _GL's scope`**: the command was reached from the main program.
- **`_GL command not supported by the graphics driver`**: the driver does not have this command. Its name is written to the log, if [logging](https://qb64phoenix.com/qb64wiki/index.php/Logging) is enabled.
- **Nothing is drawn**: check `_GL_COMPILE_STATUS` and `_GL_LINK_STATUS`, and that the program and the vertex array are bound in *every* frame.
- **It worked for one frame only**: something is only bound when starting, or `STATIC` is missing.
- **Wrong results or a crash**: OpenGL does not check pointers. Compare the types and sizes of the variables you use with `_OFFSET`.
- **Everything else**: `_glGetError` returns 0 if all went well, or for example `_GL_INVALID_OPERATION`.

## Limits

- Commands of vendor extensions (NV, AMD and similar) are not available. Of the extension constants only those for S3TC compressed textures were added.
- `_glDebugMessageCallback` needs a C function, a BASIC `SUB` cannot be used. Use `_glGetDebugMessageLog` instead.
- With `_glDebugMessageInsert` pass the real length of the text. At least one NVIDIA driver returns garbage if it is -1.
