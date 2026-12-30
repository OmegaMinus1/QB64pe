'10,000 moving cubes, drawn with a single command.
'Shows: instanced drawing, per-instance attributes, uniform buffers and
'measuring the graphics card's time with a query (OpenGL 3.3)
OPTION _EXPLICIT
$GLVERSION:3.3
'$INCLUDE:'gl_helpers.bi'
CONST GRID = 100
DIM SHARED gpuTime AS _UNSIGNED _INTEGER64

SCREEN _NEWIMAGE(1000, 700, 32)
_TITLE "Instancing"
_GLRENDER _BEHIND
DO
    CLS , 0
    _PRINTMODE _KEEPBACKGROUND
    PRINT USING "##,### cubes in one draw call, taking ###.### ms on the graphics card"; GRID * GRID; gpuTime / 1000000
    _DISPLAY
LOOP WHILE glRunning
SYSTEM

SUB _GL STATIC
    DIM AS _UNSIGNED LONG program, vao, instances, cameraBuffer, query
    DIM AS LONG started, x, z, i, available, measuring
    DIM AS SINGLE projection(15), viewMatrix(15), t, tint

    IF LEN(glError$) THEN EXIT SUB

    IF started = 0 THEN
        IF glNeeds(3, 3) = 0 THEN EXIT SUB
        started = -1

        program = _glCreateProgram
        glsl "#version 330 core"
        glsl "layout(location = 0) in vec3 position;"
        glsl "layout(location = 1) in vec3 normal;"
        glsl "layout(location = 3) in vec2 place;" 'these two change per cube,
        glsl "layout(location = 4) in vec3 color;" 'not per vertex
        glsl "layout(std140) uniform Camera { mat4 projection; mat4 view; float time; };"
        glsl "out vec3 vColor;"
        glsl "void main() {"
        glsl "    float wave = sin(length(place) * 0.35 - time * 2.0);"
        glsl "    vec3 p = position * vec3(0.4, 0.4 + 0.3 * wave, 0.4);"
        glsl "    p += vec3(place.x, wave * 1.5, place.y);"
        glsl "    float light = 0.35 + 0.65 * max(dot(normal, normalize(vec3(0.4, 1.0, 0.6))), 0.0);"
        glsl "    vColor = color * light * (0.75 + 0.25 * wave);"
        glsl "    gl_Position = projection * view * vec4(p, 1.0);"
        glsl "}"
        glAddShader program, _GL_VERTEX_SHADER
        glsl "#version 330 core"
        glsl "in vec3 vColor; out vec4 pixel;"
        glsl "void main() { pixel = vec4(vColor, 1.0); }"
        glAddShader program, _GL_FRAGMENT_SHADER
        glLink program

        _glGenVertexArrays 1, _OFFSET(vao)
        _glBindVertexArray vao
        glMakeCube

        'x, z, red, green, blue for each cube
        DIM d(GRID * GRID * 5 - 1) AS SINGLE
        FOR z = 0 TO GRID - 1: FOR x = 0 TO GRID - 1
            tint = _ATAN2(z - GRID / 2, x - GRID / 2)
            d(i) = x - GRID / 2: d(i + 1) = z - GRID / 2
            d(i + 2) = .6 + .4 * SIN(tint): d(i + 3) = .6 + .4 * SIN(tint + 2.1): d(i + 4) = .6 + .4 * SIN(tint + 4.2)
            i = i + 5
        NEXT: NEXT
        _glGenBuffers 1, _OFFSET(instances)
        _glBindBuffer _GL_ARRAY_BUFFER, instances
        _glBufferData _GL_ARRAY_BUFFER, GRID * GRID * 20, _OFFSET(d()), _GL_STATIC_DRAW
        _glVertexAttribPointer 3, 2, _GL_FLOAT, _GL_FALSE, 20, 0
        _glVertexAttribPointer 4, 3, _GL_FLOAT, _GL_FALSE, 20, 8
        _glEnableVertexAttribArray 3
        _glEnableVertexAttribArray 4
        _glVertexAttribDivisor 3, 1 'advance once per cube
        _glVertexAttribDivisor 4, 1

        'a uniform buffer can be shared by many programs
        _glGenBuffers 1, _OFFSET(cameraBuffer)
        _glBindBuffer _GL_UNIFORM_BUFFER, cameraBuffer
        _glBufferData _GL_UNIFORM_BUFFER, 144, 0, _GL_DYNAMIC_DRAW
        _glUniformBlockBinding program, _glGetUniformBlockIndex(program, "Camera"), 0

        _glGenQueries 1, _OFFSET(query)
    END IF

    t = TIMER(.001)
    matPerspective projection(), 50, _WIDTH / _HEIGHT, .1, 300
    matIdentity viewMatrix()
    matTranslate viewMatrix(), 0, 0, -60
    matRotate viewMatrix(), 0, .6
    matRotate viewMatrix(), 1, t * .1

    _glBindBufferBase _GL_UNIFORM_BUFFER, 0, cameraBuffer
    _glBufferSubData _GL_UNIFORM_BUFFER, 0, 64, _OFFSET(projection())
    _glBufferSubData _GL_UNIFORM_BUFFER, 64, 64, _OFFSET(viewMatrix())
    _glBufferSubData _GL_UNIFORM_BUFFER, 128, 4, _OFFSET(t)

    'the result arrives some frames later, only then start the next measurement
    IF measuring = 0 THEN _glBeginQuery _GL_TIME_ELAPSED, query

    _glEnable _GL_DEPTH_TEST
    _glUseProgram program
    _glBindVertexArray vao
    _glDrawElementsInstanced _GL_TRIANGLES, 36, _GL_UNSIGNED_SHORT, 0, GRID * GRID
    _glDisable _GL_DEPTH_TEST

    IF measuring = 0 THEN _glEndQuery _GL_TIME_ELAPSED: measuring = -1
    _glGetQueryObjectiv query, _GL_QUERY_RESULT_AVAILABLE, _OFFSET(available)
    IF available THEN _glGetQueryObjectui64v query, _GL_QUERY_RESULT, _OFFSET(gpuTime): measuring = 0
    glCheck
END SUB

'$INCLUDE:'gl_helpers.bm'
