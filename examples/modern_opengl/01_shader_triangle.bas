'The smallest useful shader program: a spinning triangle.
'Shows: shaders, uniforms, vertex buffers and vertex arrays (OpenGL 3.3)
OPTION _EXPLICIT
$GLVERSION:3.3
'$INCLUDE:'gl_helpers.bi'

SCREEN _NEWIMAGE(800, 600, 32)
_TITLE "Shader triangle"
_GLRENDER _BEHIND 'BASIC's own screen is drawn on top...
CLS , 0 '...so make it see-through
_PRINTMODE _KEEPBACKGROUND
PRINT "This text is a normal PRINT, the triangle is drawn by a shader."

DO: LOOP WHILE glRunning
SYSTEM

'STATIC keeps the variables between the calls
SUB _GL STATIC
    DIM AS _UNSIGNED LONG program, vao, vbo
    DIM AS LONG started, uAngle, uAspect
    DIM v(14) AS SINGLE, i AS LONG

    IF LEN(glError$) THEN EXIT SUB

    IF started = 0 THEN
        IF glNeeds(3, 3) = 0 THEN EXIT SUB
        started = -1

        program = _glCreateProgram
        glsl "#version 330 core"
        glsl "layout(location = 0) in vec2 position;"
        glsl "layout(location = 1) in vec3 color;"
        glsl "uniform float angle;"
        glsl "uniform float aspect;"
        glsl "out vec3 vColor;"
        glsl "void main() {"
        glsl "    mat2 turn = mat2(cos(angle), sin(angle), -sin(angle), cos(angle));"
        glsl "    vec2 p = turn * position;"
        glsl "    gl_Position = vec4(p.x / aspect, p.y, 0.0, 1.0);"
        glsl "    vColor = color;"
        glsl "}"
        glAddShader program, _GL_VERTEX_SHADER
        glsl "#version 330 core"
        glsl "in vec3 vColor;"
        glsl "out vec4 pixel;"
        glsl "void main() { pixel = vec4(vColor, 1.0); }"
        glAddShader program, _GL_FRAGMENT_SHADER
        glLink program

        uAngle = _glGetUniformLocation(program, "angle")
        uAspect = _glGetUniformLocation(program, "aspect")

        'x, y, red, green, blue
        RESTORE triangle
        FOR i = 0 TO 14: READ v(i): NEXT

        'the vertex array remembers the buffer layout, so later we only bind that
        _glGenVertexArrays 1, _OFFSET(vao)
        _glBindVertexArray vao
        _glGenBuffers 1, _OFFSET(vbo)
        _glBindBuffer _GL_ARRAY_BUFFER, vbo
        _glBufferData _GL_ARRAY_BUFFER, 15 * 4, _OFFSET(v()), _GL_STATIC_DRAW
        _glVertexAttribPointer 0, 2, _GL_FLOAT, _GL_FALSE, 20, 0
        _glVertexAttribPointer 1, 3, _GL_FLOAT, _GL_FALSE, 20, 8
        _glEnableVertexAttribArray 0
        _glEnableVertexAttribArray 1
    END IF

    'QB64-PE switches shaders and buffers off after each _GL call, so bind
    'everything you need at the start of every frame
    _glUseProgram program
    _glUniform1f uAngle, TIMER(.001)
    _glUniform1f uAspect, _WIDTH / _HEIGHT
    _glBindVertexArray vao
    _glDrawArrays _GL_TRIANGLES, 0, 3
    glCheck

    triangle:
    DATA 0,.8,1,.2,.2
    DATA -.7,-.4,.2,1,.2
    DATA .7,-.4,.3,.4,1
END SUB

'$INCLUDE:'gl_helpers.bm'
