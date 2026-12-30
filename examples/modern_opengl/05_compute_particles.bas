'200,000 particles which chase the mouse, calculated by the graphics card.
'Shows: compute shaders, shader storage buffers, memory barriers, indirect
'drawing and additive blending (OpenGL 4.3)
OPTION _EXPLICIT
$GLVERSION:4.3
'$INCLUDE:'gl_helpers.bi'
CONST PARTICLES = 200000
DIM SHARED AS SINGLE mouseX, mouseY

SCREEN _NEWIMAGE(1000, 700, 32)
_TITLE "Compute particles"
_GLRENDER _BEHIND
CLS , 0
_PRINTMODE _KEEPBACKGROUND
PRINT "Move the mouse to attract the particles."
DO
    WHILE _MOUSEINPUT
        mouseX = _MOUSEX / _WIDTH * 2 - 1
        mouseY = 1 - _MOUSEY / _HEIGHT * 2
    WEND
LOOP WHILE glRunning
SYSTEM

SUB _GL STATIC
    DIM AS _UNSIGNED LONG computeProgram, drawProgram, particleBuffer, commandBuffer, vao
    DIM AS LONG started
    DIM AS SINGLE lastTime, t, stepTime
    DIM command(3) AS _UNSIGNED LONG

    IF LEN(glError$) THEN EXIT SUB

    IF started = 0 THEN
        IF glNeeds(4, 3) = 0 THEN EXIT SUB
        started = -1

        'runs 256 particles per group
        computeProgram = _glCreateProgram
        glsl "#version 430 core"
        glsl "layout(local_size_x = 256) in;"
        glsl "struct Particle { vec2 position; vec2 speed; };"
        glsl "layout(std430, binding = 0) buffer Particles { Particle p[]; };"
        glsl "layout(location = 0) uniform vec2 target;"
        glsl "layout(location = 1) uniform float stepTime;"
        glsl "layout(location = 2) uniform bool reset;"
        glsl "float random(float n) { return fract(sin(n * 12.9898) * 43758.5453); }"
        glsl "void main() {"
        glsl "    uint i = gl_GlobalInvocationID.x;"
        glsl "    if (i >= p.length()) return;"
        glsl "    if (reset) {"
        glsl "        float angle = random(float(i) * 0.013) * 6.2832;"
        glsl "        float radius = sqrt(random(float(i) * 0.029 + 1.0)) * 0.8;"
        glsl "        p[i].position = vec2(cos(angle), sin(angle)) * radius;"
        glsl "        p[i].speed = vec2(-sin(angle), cos(angle)) * radius * 0.9;"
        glsl "        return;"
        glsl "    }"
        glsl "    vec2 d = target - p[i].position;"
        glsl "    p[i].speed += d / (dot(d, d) + 0.05) * stepTime * 0.6;"
        glsl "    p[i].speed *= 1.0 - 0.15 * stepTime;"
        glsl "    p[i].position += p[i].speed * stepTime;"
        glsl "}"
        glAddShader computeProgram, _GL_COMPUTE_SHADER
        glLink computeProgram

        'reads the same buffer, so the particles never travel through BASIC
        drawProgram = _glCreateProgram
        glsl "#version 430 core"
        glsl "struct Particle { vec2 position; vec2 speed; };"
        glsl "layout(std430, binding = 0) readonly buffer Particles { Particle p[]; };"
        glsl "out vec3 vColor;"
        glsl "void main() {"
        glsl "    float v = length(p[gl_VertexID].speed);"
        glsl "    vColor = mix(vec3(0.05, 0.12, 0.4), vec3(0.5, 0.2, 0.05), clamp(v * 0.6, 0.0, 1.0));"
        glsl "    gl_Position = vec4(p[gl_VertexID].position, 0.0, 1.0);"
        glsl "}"
        glAddShader drawProgram, _GL_VERTEX_SHADER
        glsl "#version 430 core"
        glsl "in vec3 vColor; out vec4 pixel;"
        glsl "void main() { pixel = vec4(vColor, 1.0); }"
        glAddShader drawProgram, _GL_FRAGMENT_SHADER
        glLink drawProgram
        _glGenVertexArrays 1, _OFFSET(vao)

        '4 numbers (16 bytes) per particle, stays in graphics memory
        _glGenBuffers 1, _OFFSET(particleBuffer)
        _glBindBuffer _GL_SHADER_STORAGE_BUFFER, particleBuffer
        _glBufferData _GL_SHADER_STORAGE_BUFFER, PARTICLES * 16, 0, _GL_DYNAMIC_COPY

        'the draw command itself can be in a buffer too, a shader could change it
        command(0) = PARTICLES: command(1) = 1 'vertices, instances, first, base
        _glGenBuffers 1, _OFFSET(commandBuffer)
        _glBindBuffer _GL_DRAW_INDIRECT_BUFFER, commandBuffer
        _glBufferData _GL_DRAW_INDIRECT_BUFFER, 16, _OFFSET(command()), _GL_STATIC_DRAW

        _glUseProgram computeProgram
        _glUniform1i 2, 1 'the first run sets the start positions
        _glBindBufferBase _GL_SHADER_STORAGE_BUFFER, 0, particleBuffer
        _glDispatchCompute (PARTICLES + 255) \ 256, 1, 1
        _glMemoryBarrier _GL_SHADER_STORAGE_BARRIER_BIT
        _glUniform1i 2, 0
        lastTime = TIMER(.001)
    END IF

    t = TIMER(.001)
    stepTime = t - lastTime: lastTime = t
    IF stepTime < 0 OR stepTime > .03 THEN stepTime = .03

    'move
    _glUseProgram computeProgram
    _glUniform2f 0, mouseX, mouseY
    _glUniform1f 1, stepTime
    _glBindBufferBase _GL_SHADER_STORAGE_BUFFER, 0, particleBuffer
    _glDispatchCompute (PARTICLES + 255) \ 256, 1, 1

    'wait until the positions are written, then draw
    _glMemoryBarrier _GL_SHADER_STORAGE_BARRIER_BIT
    _glEnable _GL_BLEND
    _glBlendFunc _GL_ONE, _GL_ONE 'overlapping particles add up
    _glUseProgram drawProgram
    _glBindVertexArray vao
    _glBindBuffer _GL_DRAW_INDIRECT_BUFFER, commandBuffer
    _glDrawArraysIndirect _GL_POINTS, 0
    _glDisable _GL_BLEND
    glCheck
END SUB

'$INCLUDE:'gl_helpers.bm'
