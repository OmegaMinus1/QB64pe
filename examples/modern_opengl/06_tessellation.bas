'A landscape made of only 256 squares, which the graphics card splits into finer
'triangles where they are close to the viewer.
'Shows: tessellation and geometry shaders, patches (OpenGL 4.0)
OPTION _EXPLICIT
$GLVERSION:4.0
'$INCLUDE:'gl_helpers.bi'
DIM SHARED wire AS LONG, detail AS SINGLE
wire = -1: detail = 24

SCREEN _NEWIMAGE(1000, 700, 32)
_TITLE "Tessellation"
_GLRENDER _BEHIND
DIM k$
DO
    k$ = INKEY$
    IF k$ = " " THEN wire = NOT wire
    IF k$ = "+" AND detail < 64 THEN detail = detail + 1
    IF k$ = "-" AND detail > 1 THEN detail = detail - 1
    CLS , 0
    _PRINTMODE _KEEPBACKGROUND
    PRINT "SPACE: triangle edges on/off   + and -: detail"; detail
    _DISPLAY
LOOP WHILE glRunning
SYSTEM

SUB _GL STATIC
    DIM AS _UNSIGNED LONG program, vao
    DIM AS LONG started
    DIM AS SINGLE projection(15), viewMatrix(15), t

    IF LEN(glError$) THEN EXIT SUB

    IF started = 0 THEN
        IF glNeeds(4, 0) = 0 THEN EXIT SUB
        started = -1
        program = _glCreateProgram

        '1. the corners of a 16 x 16 grid, calculated from the vertex number
        glsl "#version 400 core"
        glsl "void main() {"
        glsl "    int square = gl_VertexID / 4, corner = gl_VertexID % 4;"
        glsl "    vec2 p = vec2(square % 16 + corner % 2, square / 16 + corner / 2);"
        glsl "    gl_Position = vec4(p.x - 8.0, 0.0, p.y - 8.0, 1.0);"
        glsl "}"
        glAddShader program, _GL_VERTEX_SHADER

        '2. decides how fine each square gets. Both neighbours of an edge must
        '   get the same number, so it only depends on the middle of the edge.
        glsl "#version 400 core"
        glsl "layout(vertices = 4) out;"
        glsl "uniform mat4 view; uniform float detail;"
        glsl "float level(int a, int b) {"
        glsl "    vec4 middle = view * (gl_in[a].gl_Position + gl_in[b].gl_Position) * 0.5;"
        glsl "    return clamp(detail * 2.5 / length(middle.xyz), 1.0, 64.0);"
        glsl "}"
        glsl "void main() {"
        glsl "    gl_out[gl_InvocationID].gl_Position = gl_in[gl_InvocationID].gl_Position;"
        glsl "    if (gl_InvocationID == 0) {"
        glsl "        gl_TessLevelOuter[0] = level(0, 2);"
        glsl "        gl_TessLevelOuter[1] = level(0, 1);"
        glsl "        gl_TessLevelOuter[2] = level(1, 3);"
        glsl "        gl_TessLevelOuter[3] = level(2, 3);"
        glsl "        gl_TessLevelInner[0] = max(gl_TessLevelOuter[1], gl_TessLevelOuter[3]);"
        glsl "        gl_TessLevelInner[1] = max(gl_TessLevelOuter[0], gl_TessLevelOuter[2]);"
        glsl "    }"
        glsl "}"
        glAddShader program, _GL_TESS_CONTROL_SHADER

        '3. places the new points, and gives them their height
        glsl "#version 400 core"
        glsl "layout(quads, fractional_even_spacing, ccw) in;"
        glsl "uniform mat4 projection, view; uniform float time;"
        glsl "out vec3 ePosition;"
        glsl "void main() {"
        glsl "    vec3 p = mix(mix(gl_in[0].gl_Position, gl_in[1].gl_Position, gl_TessCoord.x),"
        glsl "                 mix(gl_in[2].gl_Position, gl_in[3].gl_Position, gl_TessCoord.x), gl_TessCoord.y).xyz;"
        glsl "    p.y = sin(p.x * 0.9 + time * 0.5) * cos(p.z * 0.8) * 0.8"
        glsl "        + sin(p.x * 2.3 + p.z * 1.7) * 0.25 + sin(p.z * 5.1 - p.x * 3.3 + time) * 0.06;"
        glsl "    ePosition = p;"
        glsl "    gl_Position = projection * view * vec4(p, 1.0);"
        glsl "}"
        glAddShader program, _GL_TESS_EVALUATION_SHADER

        '4. sees whole triangles, so it can add their normal and edge distances
        glsl "#version 400 core"
        glsl "layout(triangles) in;"
        glsl "layout(triangle_strip, max_vertices = 3) out;"
        glsl "in vec3 ePosition[];"
        glsl "out vec3 gPosition; out vec3 edge; flat out vec3 normal;"
        glsl "void main() {"
        glsl "    vec3 n = normalize(cross(ePosition[1] - ePosition[0], ePosition[2] - ePosition[0]));"
        glsl "    if (n.y < 0.0) n = -n;"
        glsl "    for (int i = 0; i < 3; i++) {"
        glsl "        gl_Position = gl_in[i].gl_Position;"
        glsl "        gPosition = ePosition[i]; normal = n;"
        glsl "        edge = vec3(i == 0, i == 1, i == 2);"
        glsl "        EmitVertex();"
        glsl "    }"
        glsl "    EndPrimitive();"
        glsl "}"
        glAddShader program, _GL_GEOMETRY_SHADER

        '5. the color
        glsl "#version 400 core"
        glsl "in vec3 gPosition; in vec3 edge; flat in vec3 normal;"
        glsl "uniform bool wire;"
        glsl "out vec4 pixel;"
        glsl "void main() {"
        glsl "    vec3 c = mix(vec3(0.1, 0.35, 0.15), vec3(0.75, 0.7, 0.55), smoothstep(-0.8, 1.0, gPosition.y));"
        glsl "    c *= 0.3 + 0.8 * max(dot(normal, normalize(vec3(0.6, 0.7, 0.3))), 0.0);"
        glsl "    if (wire) {"
        glsl "        vec3 e = smoothstep(vec3(0.0), fwidth(edge) * 1.2, edge);"
        glsl "        c = mix(vec3(0.6, 0.9, 1.0), c, 0.4 + 0.6 * min(min(e.x, e.y), e.z));"
        glsl "    }"
        glsl "    pixel = vec4(c, 1.0);"
        glsl "}"
        glAddShader program, _GL_FRAGMENT_SHADER
        glLink program

        _glGenVertexArrays 1, _OFFSET(vao)
    END IF

    t = TIMER(.001)
    matPerspective projection(), 55, _WIDTH / _HEIGHT, .1, 100
    matIdentity viewMatrix()
    matTranslate viewMatrix(), 0, 0, -9
    matRotate viewMatrix(), 0, .45
    matRotate viewMatrix(), 1, t * .08

    _glEnable _GL_DEPTH_TEST
    _glUseProgram program
    _glUniformMatrix4fv _glGetUniformLocation(program, "projection"), 1, _GL_FALSE, _OFFSET(projection())
    _glUniformMatrix4fv _glGetUniformLocation(program, "view"), 1, _GL_FALSE, _OFFSET(viewMatrix())
    _glUniform1f _glGetUniformLocation(program, "time"), t
    _glUniform1f _glGetUniformLocation(program, "detail"), detail
    _glUniform1i _glGetUniformLocation(program, "wire"), -wire
    _glBindVertexArray vao
    _glPatchParameteri _GL_PATCH_VERTICES, 4
    _glDrawArrays _GL_PATCHES, 0, 16 * 16 * 4
    _glDisable _GL_DEPTH_TEST
    glCheck
END SUB

'$INCLUDE:'gl_helpers.bm'
