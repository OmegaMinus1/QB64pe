'Glowing cubes: the scene is drawn into textures first, then processed.
'Shows: framebuffers, multisampling, several outputs per shader, HDR textures,
'renderbuffers, blitting and full screen passes (OpenGL 3.3)
OPTION _EXPLICIT
$GLVERSION:3.3
'$INCLUDE:'gl_helpers.bi'
DIM SHARED glow AS LONG
glow = -1

SCREEN _NEWIMAGE(1000, 700, 32)
_TITLE "Glow"
_GLRENDER _BEHIND
DIM k$
DO
    k$ = INKEY$
    IF k$ = " " THEN glow = NOT glow
    CLS , 0
    _PRINTMODE _KEEPBACKGROUND
    PRINT "SPACE switches the glow on and off"
    _DISPLAY
LOOP WHILE glRunning
SYSTEM

SUB _GL STATIC
    DIM AS _UNSIGNED LONG sceneProgram, blurProgram, finalProgram, cubeVao, emptyVao
    DIM AS _UNSIGNED LONG msFbo, msColor(1), msDepth, resolveFbo, sceneTex(1), blurFbo(1), blurTex(1), drawTo(1)
    DIM AS LONG started, w, h, oldW, oldH, i, uModel
    DIM AS SINGLE projection(15), model(15), t, a, black(3), one

    IF LEN(glError$) THEN EXIT SUB
    glWindowSize w, h

    IF started = 0 THEN
        IF glNeeds(3, 3) = 0 THEN EXIT SUB
        started = -1
        one = 1

        'draws a cube into two textures at once: the color, and what should glow
        sceneProgram = _glCreateProgram
        glsl "#version 330 core"
        glsl "layout(location = 0) in vec3 position;"
        glsl "layout(location = 1) in vec3 normal;"
        glsl "uniform mat4 projection, model;"
        glsl "out vec3 vNormal;"
        glsl "void main() { vNormal = mat3(model) * normal; gl_Position = projection * model * vec4(position, 1.0); }"
        glAddShader sceneProgram, _GL_VERTEX_SHADER
        glsl "#version 330 core"
        glsl "in vec3 vNormal;"
        glsl "uniform vec3 color; uniform float power;"
        glsl "layout(location = 0) out vec4 sceneOut;"
        glsl "layout(location = 1) out vec4 glowOut;"
        glsl "void main() {"
        glsl "    float light = 0.2 + 0.8 * max(dot(normalize(vNormal), normalize(vec3(0.5, 0.8, 1.0))), 0.0);"
        glsl "    sceneOut = vec4(color * light + color * power, 1.0);" 'may be brighter than 1.0
        glsl "    glowOut = vec4(color * power, 1.0);"
        glsl "}"
        glAddShader sceneProgram, _GL_FRAGMENT_SHADER
        glLink sceneProgram
        uModel = _glGetUniformLocation(sceneProgram, "model")

        blurProgram = _glCreateProgram
        fullScreenShader blurProgram
        glsl "#version 330 core"
        glsl "in vec2 uv; out vec4 pixel;"
        glsl "uniform sampler2D source; uniform vec2 direction;"
        glsl "const float weight[5] = float[](0.227, 0.194, 0.121, 0.054, 0.016);"
        glsl "void main() {"
        glsl "    vec2 stepSize = direction / vec2(textureSize(source, 0));"
        glsl "    vec3 sum = texture(source, uv).rgb * weight[0];"
        glsl "    for (int i = 1; i < 5; i++) {"
        glsl "        sum += texture(source, uv + stepSize * i).rgb * weight[i];"
        glsl "        sum += texture(source, uv - stepSize * i).rgb * weight[i];"
        glsl "    }"
        glsl "    pixel = vec4(sum, 1.0);"
        glsl "}"
        glAddShader blurProgram, _GL_FRAGMENT_SHADER
        glLink blurProgram

        finalProgram = _glCreateProgram
        fullScreenShader finalProgram
        glsl "#version 330 core"
        glsl "in vec2 uv; out vec4 pixel;"
        glsl "uniform sampler2D scene, glow; uniform float strength;"
        glsl "void main() {"
        glsl "    vec3 c = texture(scene, uv).rgb + texture(glow, uv).rgb * strength;"
        glsl "    pixel = vec4(vec3(1.0) - exp(-c * 1.3), 1.0);" 'squeeze it back into 0 to 1
        glsl "}"
        glAddShader finalProgram, _GL_FRAGMENT_SHADER
        glLink finalProgram

        _glGenVertexArrays 1, _OFFSET(cubeVao)
        _glBindVertexArray cubeVao
        glMakeCube
        _glGenVertexArrays 1, _OFFSET(emptyVao)

        _glGenFramebuffers 1, _OFFSET(msFbo)
        _glGenFramebuffers 1, _OFFSET(resolveFbo)
        _glGenFramebuffers 2, _OFFSET(blurFbo())
        _glGenRenderbuffers 2, _OFFSET(msColor())
        _glGenRenderbuffers 1, _OFFSET(msDepth)
        _glGenTextures 2, _OFFSET(sceneTex())
        _glGenTextures 2, _OFFSET(blurTex())
        drawTo(0) = _GL_COLOR_ATTACHMENT0: drawTo(1) = _GL_COLOR_ATTACHMENT1
    END IF

    '(re)create the textures when the window size has changed
    IF w <> oldW OR h <> oldH THEN
        oldW = w: oldH = h
        _glBindFramebuffer _GL_FRAMEBUFFER, msFbo
        FOR i = 0 TO 1
            _glBindRenderbuffer _GL_RENDERBUFFER, msColor(i)
            _glRenderbufferStorageMultisample _GL_RENDERBUFFER, 4, _GL_RGBA16F, w, h
            _glFramebufferRenderbuffer _GL_FRAMEBUFFER, _GL_COLOR_ATTACHMENT0 + i, _GL_RENDERBUFFER, msColor(i)
        NEXT
        _glBindRenderbuffer _GL_RENDERBUFFER, msDepth
        _glRenderbufferStorageMultisample _GL_RENDERBUFFER, 4, _GL_DEPTH_COMPONENT24, w, h
        _glFramebufferRenderbuffer _GL_FRAMEBUFFER, _GL_DEPTH_ATTACHMENT, _GL_RENDERBUFFER, msDepth
        _glDrawBuffers 2, _OFFSET(drawTo())
        IF _glCheckFramebufferStatus(_GL_FRAMEBUFFER) <> _GL_FRAMEBUFFER_COMPLETE THEN glError$ = "Scene framebuffer is not complete"

        _glBindFramebuffer _GL_FRAMEBUFFER, resolveFbo
        FOR i = 0 TO 1
            hdrTexture sceneTex(i), w, h
            _glFramebufferTexture2D _GL_FRAMEBUFFER, _GL_COLOR_ATTACHMENT0 + i, _GL_TEXTURE_2D, sceneTex(i), 0
        NEXT
        FOR i = 0 TO 1 'the blur works in a quarter of the size, which also makes it wider
            _glBindFramebuffer _GL_FRAMEBUFFER, blurFbo(i)
            hdrTexture blurTex(i), w \ 4, h \ 4
            _glFramebufferTexture2D _GL_FRAMEBUFFER, _GL_COLOR_ATTACHMENT0, _GL_TEXTURE_2D, blurTex(i), 0
        NEXT
    END IF

    '1. the scene
    t = TIMER(.001)
    _glBindFramebuffer _GL_FRAMEBUFFER, msFbo
    _glViewport 0, 0, w, h
    black(3) = 1
    _glClearBufferfv _GL_COLOR, 0, _OFFSET(black())
    _glClearBufferfv _GL_COLOR, 1, _OFFSET(black())
    _glClearBufferfv _GL_DEPTH, 0, _OFFSET(one)
    _glEnable _GL_DEPTH_TEST
    _glUseProgram sceneProgram
    matPerspective projection(), 50, w / h, .1, 100
    _glUniformMatrix4fv _glGetUniformLocation(sceneProgram, "projection"), 1, _GL_FALSE, _OFFSET(projection())
    _glBindVertexArray cubeVao
    FOR i = 0 TO 11
        a = i * _PI(2) / 12 + t * .3
        matIdentity model()
        matTranslate model(), COS(a) * 5, SIN(a * 2) * 1.2, SIN(a) * 5 - 13
        matRotate model(), 1, t + i
        matRotate model(), 0, t * .7 + i
        _glUniformMatrix4fv uModel, 1, _GL_FALSE, _OFFSET(model())
        _glUniform3f _glGetUniformLocation(sceneProgram, "color"), .5 + .5 * SIN(i), .5 + .5 * SIN(i + 2.1), .5 + .5 * SIN(i + 4.2)
        IF i MOD 2 THEN a = 0 ELSE a = 1.5 'every other cube glows
        _glUniform1f _glGetUniformLocation(sceneProgram, "power"), a
        _glDrawElements _GL_TRIANGLES, 36, _GL_UNSIGNED_SHORT, 0
    NEXT
    _glDisable _GL_DEPTH_TEST

    '2. merge the samples of both outputs into normal textures
    _glBindFramebuffer _GL_READ_FRAMEBUFFER, msFbo
    _glBindFramebuffer _GL_DRAW_FRAMEBUFFER, resolveFbo
    FOR i = 0 TO 1
        _glReadBuffer _GL_COLOR_ATTACHMENT0 + i
        _glDrawBuffer _GL_COLOR_ATTACHMENT0 + i
        _glBlitFramebuffer 0, 0, w, h, 0, 0, w, h, _GL_COLOR_BUFFER_BIT, _GL_NEAREST
    NEXT

    '3. blur back and forth between two textures, horizontal and vertical in turns
    _glUseProgram blurProgram
    _glBindVertexArray emptyVao
    _glActiveTexture _GL_TEXTURE0
    _glViewport 0, 0, w \ 4, h \ 4
    FOR i = 0 TO 7
        _glBindFramebuffer _GL_FRAMEBUFFER, blurFbo(i MOD 2)
        IF i = 0 THEN _glBindTexture _GL_TEXTURE_2D, sceneTex(1) ELSE _glBindTexture _GL_TEXTURE_2D, blurTex(1 - i MOD 2)
        _glUniform2f _glGetUniformLocation(blurProgram, "direction"), 1 - i MOD 2, i MOD 2
        _glDrawArrays _GL_TRIANGLES, 0, 3
    NEXT

    '4. scene and glow together, onto the window
    _glBindFramebuffer _GL_FRAMEBUFFER, 0
    _glViewport 0, 0, w, h
    _glUseProgram finalProgram
    _glBindTexture _GL_TEXTURE_2D, sceneTex(0)
    _glActiveTexture _GL_TEXTURE1
    _glBindTexture _GL_TEXTURE_2D, blurTex(1)
    _glUniform1i _glGetUniformLocation(finalProgram, "scene"), 0
    _glUniform1i _glGetUniformLocation(finalProgram, "glow"), 1
    IF glow THEN a = 1.4 ELSE a = 0
    _glUniform1f _glGetUniformLocation(finalProgram, "strength"), a
    _glDrawArrays _GL_TRIANGLES, 0, 3
    _glBindTexture _GL_TEXTURE_2D, 0
    glCheck
END SUB

'One triangle which covers the whole window, made without any vertex buffer.
SUB fullScreenShader (program AS _UNSIGNED LONG)
    glsl "#version 330 core"
    glsl "out vec2 uv;"
    glsl "void main() {"
    glsl "    uv = vec2((gl_VertexID << 1) & 2, gl_VertexID & 2);"
    glsl "    gl_Position = vec4(uv * 2.0 - 1.0, 0.0, 1.0);"
    glsl "}"
    glAddShader program, _GL_VERTEX_SHADER
END SUB

'Half-float colors can go beyond 1.0, normal textures cut that off.
SUB hdrTexture (texture AS _UNSIGNED LONG, w AS LONG, h AS LONG)
    _glBindTexture _GL_TEXTURE_2D, texture
    _glTexImage2D _GL_TEXTURE_2D, 0, _GL_RGBA16F, w, h, 0, _GL_RGBA, _GL_HALF_FLOAT, 0
    _glTexParameteri _GL_TEXTURE_2D, _GL_TEXTURE_MIN_FILTER, _GL_LINEAR
    _glTexParameteri _GL_TEXTURE_2D, _GL_TEXTURE_MAG_FILTER, _GL_LINEAR
    _glTexParameteri _GL_TEXTURE_2D, _GL_TEXTURE_WRAP_S, _GL_CLAMP_TO_EDGE
    _glTexParameteri _GL_TEXTURE_2D, _GL_TEXTURE_WRAP_T, _GL_CLAMP_TO_EDGE
END SUB

'$INCLUDE:'gl_helpers.bm'
