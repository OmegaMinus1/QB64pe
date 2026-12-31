#include "libqb-common.h"

#include "logging.h"
#include "mac-offscreen-gl.h"

static MacOffscreenGL *current = nullptr;

MacOffscreenGL *MacOffscreenGL_Get() {
    return current;
}

void MacOffscreenGL_Set(MacOffscreenGL *gl) {
    current = gl;
}

bool MacOffscreenGL::Create() {
    const CGLPixelFormatAttribute attributes[] = {kCGLPFAAccelerated, kCGLPFAOpenGLProfile,        CGLPixelFormatAttribute(kCGLOGLPVersion_Legacy),
                                                  kCGLPFAColorSize,   CGLPixelFormatAttribute(24), CGLPixelFormatAttribute(0)};
    CGLPixelFormatObj format = nullptr;
    GLint count = 0;
    CGLContextObj created = nullptr;
    if (CGLChoosePixelFormat(attributes, &format, &count) == kCGLNoError && format) {
        CGLCreateContext(format, nullptr, &created);
        CGLDestroyPixelFormat(format);
    }
    if (!created) {
        libqb_log_error("Failed to create an OpenGL context for SUB _GL");
        return false;
    }
    context = created;
    CGLSetCurrentContext(created);

    if (!gladLoadGL(MacGL_GetProcAddress) || !GLAD_GL_VERSION_2_1 || !GLAD_GL_ARB_framebuffer_object) {
        libqb_log_error("The OpenGL version for SUB _GL is too old");
        Destroy();
        return false;
    }
    libqb_log_trace("OpenGL version for SUB _GL: %s", glGetString(GL_VERSION));

    // Drawing with a shader is not affected by most of the modes a program can change
    const auto add_shader = [this](GLenum type, const char *source) {
        const GLuint shader = glCreateShader(type);
        glShaderSource(shader, 1, &source, nullptr);
        glCompileShader(shader);
        glAttachShader(program, shader);
        glDeleteShader(shader);
    };
    program = glCreateProgram();
    add_shader(GL_VERTEX_SHADER, "#version 120\nvoid main() { gl_Position = gl_Vertex; }");
    add_shader(GL_FRAGMENT_SHADER, "#version 120\n#extension GL_ARB_texture_rectangle : require\nuniform sampler2DRect image; uniform float height;\n"
                                   "void main() { gl_FragColor = texture2DRect(image, vec2(gl_FragCoord.x, height - gl_FragCoord.y)); }");
    glLinkProgram(program);
    GLint linked = 0;
    glGetProgramiv(program, GL_LINK_STATUS, &linked);
    if (!linked) {
        libqb_log_error("Failed to create the shader for SUB _GL");
        Destroy();
        return false;
    }

    window.Create();
    return true;
}

void MacOffscreenGL::Destroy() {
    if (!context)
        return;
    const auto old = CGLContextObj(context);
    if (CGLGetCurrentContext() == old)
        CGLSetCurrentContext(nullptr);
    CGLDestroyContext(old); // this also deletes the objects
    if (surface)
        CFRelease(surface);
    window.Destroy();
    program = 0;
    context = nullptr;
    surface = nullptr;
    width = height = 0;
}

IOSurfaceRef MacOffscreenGL::Prepare(int w, int h) {
    if (!context)
        return nullptr;
    CGLSetCurrentContext(CGLContextObj(context));
    if (w == width && h == height)
        return surface;

    if (surface)
        CFRelease(surface);
    surface = MacGL_NewSurface(w, h);
    width = w;
    height = h;
    if (surface && !window.SetSurface(surface)) {
        CFRelease(surface);
        surface = nullptr;
    }
    return surface;
}

// Renderer::ResetState() was called before
void MacOffscreenGL::Load() {
    glPushAttrib(GL_ALL_ATTRIB_BITS);
    for (const GLenum mode : {GL_SCISSOR_TEST, GL_STENCIL_TEST, GL_COLOR_LOGIC_OP, GL_POLYGON_STIPPLE, GL_SAMPLE_ALPHA_TO_COVERAGE, GL_SAMPLE_COVERAGE})
        glDisable(mode);
    for (int i = 0; i < 6; i++)
        glDisable(GL_CLIP_PLANE0 + i);
    glDepthMask(GL_FALSE);
    glColorMask(GL_TRUE, GL_TRUE, GL_TRUE, GL_TRUE);
    glPolygonMode(GL_FRONT_AND_BACK, GL_FILL);
    glViewport(0, 0, width, height);

    GLint old_texture = 0;
    glGetIntegerv(GL_TEXTURE_BINDING_RECTANGLE, &old_texture);
    glBindTexture(GL_TEXTURE_RECTANGLE, window.SurfaceTexture());
    glUseProgram(program);
    glUniform1f(glGetUniformLocation(program, "height"), GLfloat(height));
    glRectf(-1, -1, 1, 1);
    glUseProgram(0);
    glBindTexture(GL_TEXTURE_RECTANGLE, old_texture);
    glPopAttrib();
}

// Renderer::EndUserCode() was called before
void MacOffscreenGL::Store() {
    window.Store();
}

void MacOffscreenGL::SetViewport(int w, int h) {
    glViewport(0, 0, w, h);
}

void MacOffscreenGL::GetClearColor(float color[4]) const {
    glGetFloatv(GL_COLOR_CLEAR_VALUE, color);
}
