'Small samples of the less visible features. Prints what each one did.
'Shows: extension list, direct state access, persistent mapping, fences, texture
'arrays, transform feedback, occlusion queries, separate shader programs, multi
'draw indirect, program inspection and debug messages (OpenGL 4.5)
OPTION _EXPLICIT
$GLVERSION:4.5
'$INCLUDE:'gl_helpers.bi'
DIM SHARED report$, finished AS LONG

SCREEN _NEWIMAGE(1000, 640, 32)
_TITLE "Feature tour"
DO: LOOP WHILE glRunning AND finished = 0
IF finished THEN PRINT report$;
DO: LOOP WHILE glRunning
SYSTEM

SUB say (text$)
    report$ = report$ + text$ + CHR$(10)
END SUB

SUB _GL
    IF finished OR LEN(glError$) > 0 THEN EXIT SUB
    IF glNeeds(4, 5) = 0 THEN EXIT SUB
    driverInfo
    persistentBuffer
    textureArray
    transformFeedback
    drawingTests
    debugMessages
    glCheck
    finished = -1
END SUB

SUB driverInfo
    DIM AS LONG count, i, samples
    DIM longest$, e$
    say "Driver: " + _glGetString(_GL_VERSION) + " on " + _glGetString(_GL_RENDERER)
    say "GLSL: " + _glGetString(_GL_SHADING_LANGUAGE_VERSION)
    _glGetIntegerv _GL_NUM_EXTENSIONS, _OFFSET(count)
    FOR i = 0 TO count - 1
        e$ = _glGetStringi(_GL_EXTENSIONS, i)
        IF LEN(e$) > LEN(longest$) THEN longest$ = e$
    NEXT
    say "Extensions:" + STR$(count) + ", the longest name is " + longest$
    _glGetInternalformativ _GL_RENDERBUFFER, _GL_RGBA8, _GL_SAMPLES, 1, _OFFSET(samples)
    say "Best multisampling for RGBA8:" + STR$(samples) + "x"
END SUB

'A buffer which stays accessible from BASIC while the graphics card uses it.
SUB persistentBuffer
    DIM AS _UNSIGNED LONG buffers(1), flags, result
    DIM AS LONG i, sum, check(255)
    DIM AS _OFFSET p, fence
    DIM m AS _MEM

    'glCreate... and glNamed... need no glBind... (direct state access)
    flags = _GL_MAP_WRITE_BIT OR _GL_MAP_PERSISTENT_BIT OR _GL_MAP_COHERENT_BIT
    _glCreateBuffers 2, _OFFSET(buffers())
    _glNamedBufferStorage buffers(0), 1024, 0, flags
    _glNamedBufferStorage buffers(1), 1024, 0, _GL_DYNAMIC_STORAGE_BIT
    p = _glMapNamedBufferRange(buffers(0), 0, 1024, flags)
    m = _MEM(p, 1024)
    FOR i = 0 TO 255: _MEMPUT m, m.OFFSET + i * 4, i AS LONG: NEXT
    _MEMFREE m

    _glCopyNamedBufferSubData buffers(0), buffers(1), 0, 0, 1024

    'the fence tells when the graphics card is done with the copy
    fence = _glFenceSync(_GL_SYNC_GPU_COMMANDS_COMPLETE, 0)
    result = _glClientWaitSync(fence, _GL_SYNC_FLUSH_COMMANDS_BIT, 1000000000)
    _glDeleteSync fence
    _glGetNamedBufferSubData buffers(1), 0, 1024, _OFFSET(check())
    FOR i = 0 TO 255: sum = sum + check(i): NEXT
    say "Persistent buffer: sum is" + STR$(sum) + " (expected 32640), fence signalled: " + yesNo$(result = _GL_ALREADY_SIGNALED OR result = _GL_CONDITION_SATISFIED)
    IF _glUnmapNamedBuffer(buffers(0)) = _GL_FALSE THEN say "The buffer content was lost"
    _glDeleteBuffers 2, _OFFSET(buffers())
END SUB

'Many pictures of the same size in one texture.
SUB textureArray
    DIM AS _UNSIGNED LONG texture, colors(2), got
    DIM i AS LONG
    colors(0) = &HFFFF0000~&: colors(1) = &HFF00FF00~&: colors(2) = &HFF0000FF~&
    _glCreateTextures _GL_TEXTURE_2D_ARRAY, 1, _OFFSET(texture)
    _glTextureStorage3D texture, 1, _GL_RGBA8, 64, 64, 3
    FOR i = 0 TO 2
        _glClearTexSubImage texture, 0, 0, 0, i, 64, 64, 1, _GL_BGRA, _GL_UNSIGNED_BYTE, _OFFSET(colors(i))
    NEXT
    _glGetTextureSubImage texture, 0, 10, 10, 1, 1, 1, 1, _GL_BGRA, _GL_UNSIGNED_BYTE, 4, _OFFSET(got)
    say "Texture array: layer 1 contains " + HEX$(got) + " (expected FF00FF00)"
    _glDeleteTextures 1, _OFFSET(texture)
END SUB

'Captures the results of a vertex shader, without drawing anything.
SUB transformFeedback
    DIM AS _UNSIGNED LONG program, vao, buffer, query, written
    DIM result(4) AS SINGLE, i AS LONG, s$
    DIM varying AS STRING, varyingPtr AS _OFFSET

    program = _glCreateProgram
    glsl "#version 330 core"
    glsl "out float square;"
    glsl "void main() { square = float(gl_VertexID * gl_VertexID); }"
    glAddShader program, _GL_VERTEX_SHADER
    varying = "square" + CHR$(0): varyingPtr = _OFFSET(varying) 'a list of names again
    _glTransformFeedbackVaryings program, 1, _OFFSET(varyingPtr), _GL_INTERLEAVED_ATTRIBS
    glLink program

    _glGenVertexArrays 1, _OFFSET(vao)
    _glBindVertexArray vao
    _glGenBuffers 1, _OFFSET(buffer)
    _glBindBufferBase _GL_TRANSFORM_FEEDBACK_BUFFER, 0, buffer
    _glBufferData _GL_TRANSFORM_FEEDBACK_BUFFER, 20, 0, _GL_STATIC_READ
    _glGenQueries 1, _OFFSET(query)

    _glUseProgram program
    _glEnable _GL_RASTERIZER_DISCARD
    _glBeginQuery _GL_TRANSFORM_FEEDBACK_PRIMITIVES_WRITTEN, query
    _glBeginTransformFeedback _GL_POINTS
    _glDrawArrays _GL_POINTS, 0, 5
    _glEndTransformFeedback
    _glEndQuery _GL_TRANSFORM_FEEDBACK_PRIMITIVES_WRITTEN
    _glDisable _GL_RASTERIZER_DISCARD

    _glGetQueryObjectuiv query, _GL_QUERY_RESULT, _OFFSET(written)
    _glGetBufferSubData _GL_TRANSFORM_FEEDBACK_BUFFER, 0, 20, _OFFSET(result())
    FOR i = 0 TO 4: s$ = s$ + STR$(result(i)): NEXT
    say "Transform feedback:" + STR$(written) + " squares from the vertex shader:" + s$
    _glUseProgram 0 'an active program would win over the pipeline used below
    _glDeleteProgram program
END SUB

'Draws into a small hidden picture and checks the pixels.
SUB drawingTests
    DIM AS _UNSIGNED LONG vs, fs, pipeline, fbo, texture, vao, query, indirect, visible, left, right
    DIM AS _UNSIGNED LONG commands(7)
    DIM AS LONG count, i, length, location
    DIM uniformName AS STRING * 64

    _glCreateTextures _GL_TEXTURE_2D, 1, _OFFSET(texture)
    _glTextureStorage2D texture, 1, _GL_RGBA8, 32, 32
    _glCreateFramebuffers 1, _OFFSET(fbo)
    _glNamedFramebufferTexture fbo, _GL_COLOR_ATTACHMENT0, texture, 0
    say "Framebuffer complete: " + yesNo$(_glCheckNamedFramebufferStatus(fbo, _GL_FRAMEBUFFER) = _GL_FRAMEBUFFER_COMPLETE)
    _glBindFramebuffer _GL_FRAMEBUFFER, fbo
    _glViewport 0, 0, 32, 32
    _glClearTexImage texture, 0, _GL_RGBA, _GL_UNSIGNED_BYTE, 0

    'separate programs can be combined freely, without linking them together
    vs = separateProgram(_GL_VERTEX_SHADER, "#version 430 core" + CHR$(10) + "out gl_PerVertex { vec4 gl_Position; }; void main() { gl_Position = vec4(gl_VertexID % 2 * 2 - 1, gl_VertexID / 2 * 4 - 1, 0, 1); if (gl_VertexID >= 3) gl_Position = vec4(gl_VertexID == 4, gl_VertexID == 5, 0, 1); }")
    fs = separateProgram(_GL_FRAGMENT_SHADER, "#version 430 core" + CHR$(10) + "uniform vec4 tint; uniform float brightness; out vec4 pixel; void main() { pixel = tint * brightness; }")
    _glGenProgramPipelines 1, _OFFSET(pipeline)
    _glUseProgramStages pipeline, _GL_VERTEX_SHADER_BIT, vs
    _glUseProgramStages pipeline, _GL_FRAGMENT_SHADER_BIT, fs
    _glBindProgramPipeline pipeline
    location = _glGetUniformLocation(fs, "tint")
    _glProgramUniform4f fs, location, 1, .5, 0, 1 'no glUseProgram needed
    _glProgramUniform1f fs, _glGetUniformLocation(fs, "brightness"), 1

    'ask the program what is inside
    _glGetProgramInterfaceiv fs, _GL_UNIFORM, _GL_ACTIVE_RESOURCES, _OFFSET(count)
    FOR i = 0 TO count - 1
        _glGetProgramResourceName fs, _GL_UNIFORM, i, LEN(uniformName), _OFFSET(length), _OFFSET(uniformName)
        say "Uniform" + STR$(i) + " of the fragment shader: " + LEFT$(uniformName, length)
    NEXT

    'two draw commands from a buffer, and a count of the visible pixels
    _glGenVertexArrays 1, _OFFSET(vao)
    _glBindVertexArray vao
    commands(0) = 3: commands(1) = 1: commands(2) = 0
    commands(4) = 3: commands(5) = 1: commands(6) = 3
    _glGenBuffers 1, _OFFSET(indirect)
    _glBindBuffer _GL_DRAW_INDIRECT_BUFFER, indirect
    _glBufferData _GL_DRAW_INDIRECT_BUFFER, 32, _OFFSET(commands()), _GL_STATIC_DRAW
    _glGenQueries 1, _OFFSET(query)
    _glBeginQuery _GL_SAMPLES_PASSED, query
    _glMultiDrawArraysIndirect _GL_TRIANGLES, 0, 2, 0
    _glEndQuery _GL_SAMPLES_PASSED
    _glGetQueryObjectuiv query, _GL_QUERY_RESULT, _OFFSET(visible)
    say "Multi draw: two triangles covered" + STR$(visible) + " pixels of 32 x 32"

    _glReadPixels 2, 8, 1, 1, _GL_BGRA, _GL_UNSIGNED_BYTE, _OFFSET(left)
    _glReadPixels 30, 30, 1, 1, _GL_BGRA, _GL_UNSIGNED_BYTE, _OFFSET(right)
    say "Pipeline: left pixel " + HEX$(left) + ", top right pixel " + HEX$(right)
END SUB

FUNCTION separateProgram~& (kind AS _UNSIGNED LONG, text$)
    DIM source AS STRING, sourcePtr AS _OFFSET, program AS _UNSIGNED LONG, ok AS LONG
    source = text$ + CHR$(0): sourcePtr = _OFFSET(source)
    program = _glCreateShaderProgramv(kind, 1, _OFFSET(sourcePtr))
    _glGetProgramiv program, _GL_LINK_STATUS, _OFFSET(ok)
    IF ok = 0 THEN glError$ = "A separate program does not link"
    separateProgram~& = program
END FUNCTION

'The driver's own explanations. A callback would need C code, the log does not.
SUB debugMessages
    DIM AS _UNSIGNED LONG source, kind, id, severity, got
    DIM length AS LONG, text AS STRING * 1000, hello$
    _glEnable _GL_DEBUG_OUTPUT
    WHILE _glGetDebugMessageLog(1, LEN(text), _OFFSET(source), _OFFSET(kind), _OFFSET(id), _OFFSET(severity), _OFFSET(length), _OFFSET(text)): WEND
    hello$ = "Hello from BASIC"
    _glDebugMessageInsert _GL_DEBUG_SOURCE_APPLICATION, _GL_DEBUG_TYPE_MARKER, 64, _GL_DEBUG_SEVERITY_HIGH, LEN(hello$), hello$
    got = _glGetDebugMessageLog(1, LEN(text), _OFFSET(source), _OFFSET(kind), _OFFSET(id), _OFFSET(severity), _OFFSET(length), _OFFSET(text))
    IF got THEN say "Debug log: message" + STR$(id) + ": " + LEFT$(text, length - 1) ELSE say "Debug log: this driver keeps no messages"
    _glDisable _GL_DEBUG_OUTPUT
END SUB

FUNCTION yesNo$ (condition AS LONG)
    IF condition THEN yesNo$ = "yes" ELSE yesNo$ = "no"
END FUNCTION

'$INCLUDE:'gl_helpers.bm'
