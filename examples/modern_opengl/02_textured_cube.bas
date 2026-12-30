'A lit cube, with a texture painted by normal BASIC commands.
'Shows: index buffers, matrices, textures from an _IMAGE, mipmaps, sampler
'objects (OpenGL 3.3)
OPTION _EXPLICIT
$GLVERSION:3.3
'$INCLUDE:'gl_helpers.bi'

SCREEN _NEWIMAGE(800, 600, 32)
_TITLE "Textured cube"
_GLRENDER _BEHIND
CLS , 0
_PRINTMODE _KEEPBACKGROUND
PRINT "The texture was painted with LINE, CIRCLE and PRINT."

DO: LOOP WHILE glRunning
SYSTEM

SUB _GL STATIC
    DIM AS _UNSIGNED LONG program, vao, texture, sampler
    DIM AS LONG started
    DIM AS SINGLE projection(15), model(15), t

    IF LEN(glError$) THEN EXIT SUB

    IF started = 0 THEN
        IF glNeeds(3, 3) = 0 THEN EXIT SUB
        started = -1

        program = _glCreateProgram
        glsl "#version 330 core"
        glsl "layout(location = 0) in vec3 position;"
        glsl "layout(location = 1) in vec3 normal;"
        glsl "layout(location = 2) in vec2 uv;"
        glsl "uniform mat4 projection, model;"
        glsl "out vec3 vNormal; out vec3 vPosition; out vec2 vUV;"
        glsl "void main() {"
        glsl "    vec4 p = model * vec4(position, 1.0);"
        glsl "    vPosition = p.xyz; vNormal = mat3(model) * normal; vUV = uv;"
        glsl "    gl_Position = projection * p;"
        glsl "}"
        glAddShader program, _GL_VERTEX_SHADER
        glsl "#version 330 core"
        glsl "in vec3 vNormal; in vec3 vPosition; in vec2 vUV;"
        glsl "uniform sampler2D picture;"
        glsl "out vec4 pixel;"
        glsl "void main() {"
        glsl "    vec3 n = normalize(vNormal);"
        glsl "    vec3 light = normalize(vec3(2.0, 3.0, 2.0) - vPosition);"
        glsl "    vec3 eye = normalize(-vPosition);"
        glsl "    float shine = pow(max(dot(reflect(-light, n), eye), 0.0), 32.0);"
        glsl "    vec3 c = texture(picture, vUV).rgb;"
        glsl "    pixel = vec4(c * (0.25 + 0.85 * max(dot(n, light), 0.0)) + 0.4 * shine, 1.0);"
        glsl "}"
        glAddShader program, _GL_FRAGMENT_SHADER
        glLink program

        _glGenVertexArrays 1, _OFFSET(vao)
        _glBindVertexArray vao
        glMakeCube

        texture = makeTexture

        'a sampler holds the filter settings, separate from the texture
        _glGenSamplers 1, _OFFSET(sampler)
        _glSamplerParameteri sampler, _GL_TEXTURE_MIN_FILTER, _GL_LINEAR_MIPMAP_LINEAR
        _glSamplerParameteri sampler, _GL_TEXTURE_MAG_FILTER, _GL_LINEAR
        _glSamplerParameteri sampler, _GL_TEXTURE_WRAP_S, _GL_CLAMP_TO_EDGE
        _glSamplerParameteri sampler, _GL_TEXTURE_WRAP_T, _GL_CLAMP_TO_EDGE
    END IF

    t = TIMER(.001)
    matPerspective projection(), 45, _WIDTH / _HEIGHT, .1, 100
    matIdentity model()
    matTranslate model(), 0, 0, -6
    matRotate model(), 0, .5 + SIN(t * .7) * .3
    matRotate model(), 1, t * .8

    _glEnable _GL_DEPTH_TEST
    _glEnable _GL_CULL_FACE

    _glUseProgram program
    _glUniformMatrix4fv _glGetUniformLocation(program, "projection"), 1, _GL_FALSE, _OFFSET(projection())
    _glUniformMatrix4fv _glGetUniformLocation(program, "model"), 1, _GL_FALSE, _OFFSET(model())

    _glActiveTexture _GL_TEXTURE0
    _glBindTexture _GL_TEXTURE_2D, texture
    _glBindSampler 0, sampler
    _glUniform1i _glGetUniformLocation(program, "picture"), 0

    _glBindVertexArray vao
    _glDrawElements _GL_TRIANGLES, 36, _GL_UNSIGNED_SHORT, 0

    _glDisable _GL_CULL_FACE
    _glDisable _GL_DEPTH_TEST
    glCheck
END SUB

FUNCTION makeTexture~&
    DIM AS LONG img, oldDest, i
    DIM AS _UNSIGNED LONG texture
    DIM m AS _MEM

    oldDest = _DEST
    img = _NEWIMAGE(256, 256, 32)
    _DEST img
    CLS , _RGB32(40, 90, 160)
    FOR i = 0 TO 255 STEP 32
        LINE (i, 0)-(i + 15, 255), _RGB32(60, 120, 200), BF
    NEXT
    LINE (4, 4)-(251, 251), _RGB32(255, 210, 60), B
    LINE (8, 8)-(247, 247), _RGB32(255, 210, 60), B
    CIRCLE (128, 128), 80, _RGB32(255, 255, 255)
    PAINT (128, 128), _RGB32(200, 50, 50), _RGB32(255, 255, 255)
    COLOR _RGB32(255, 255, 255), 0
    _PRINTSTRING (92, 120), "QB64-PE"
    _DEST oldDest

    'images are stored as blue, green, red, alpha
    m = _MEMIMAGE(img)
    _glGenTextures 1, _OFFSET(texture)
    _glBindTexture _GL_TEXTURE_2D, texture
    _glTexImage2D _GL_TEXTURE_2D, 0, _GL_RGBA8, 256, 256, 0, _GL_BGRA, _GL_UNSIGNED_BYTE, m.OFFSET
    _glGenerateMipmap _GL_TEXTURE_2D
    _MEMFREE m
    _FREEIMAGE img
    makeTexture~& = texture
END FUNCTION

'$INCLUDE:'gl_helpers.bm'
