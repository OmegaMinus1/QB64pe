#include "libqb-common.h"

#include "logging.h"
#include "mac-gl-window.h"

#include <CoreFoundation/CoreFoundation.h>
#include <dlfcn.h>

// The header declaring this can not be used together with GLAD
extern "C" CGLError CGLTexImageIOSurface2D(CGLContextObj ctx, GLenum target, GLenum internal_format, GLsizei width, GLsizei height, GLenum format, GLenum type,
                                           IOSurfaceRef ioSurface, GLuint plane);

static MacGLWindow *windows[2] = {}; // more are not needed: for Metal, and for $GLVERSION

//----------------------------------------------------------------------------------------------------------------------
// Replaced functions
//----------------------------------------------------------------------------------------------------------------------

static decltype(glad_glBindFramebuffer) real_BindFramebuffer = nullptr;
static decltype(glad_glBindFramebufferEXT) real_BindFramebufferEXT = nullptr;
static decltype(glad_glDrawBuffer) real_DrawBuffer = nullptr;
static decltype(glad_glReadBuffer) real_ReadBuffer = nullptr;
static decltype(glad_glReadPixels) real_ReadPixels = nullptr;
static decltype(glad_glCopyPixels) real_CopyPixels = nullptr;
static decltype(glad_glCopyTexImage1D) real_CopyTexImage1D = nullptr;
static decltype(glad_glCopyTexImage2D) real_CopyTexImage2D = nullptr;
static decltype(glad_glCopyTexSubImage1D) real_CopyTexSubImage1D = nullptr;
static decltype(glad_glCopyTexSubImage2D) real_CopyTexSubImage2D = nullptr;
static decltype(glad_glCopyTexSubImage3D) real_CopyTexSubImage3D = nullptr;

// The active one, NULL if the active context has a real window
static MacGLWindow *Current() {
    const auto context = CGLGetCurrentContext();
    for (auto window : windows) {
        if (window && context && window->Context() == context)
            return window;
    }
    return nullptr;
}

// The same, but only if it is selected by 'binding'
static MacGLWindow *Bound(GLenum binding) {
    const auto window = Current();
    if (!window)
        return nullptr;
    GLint handle = 0;
    glGetIntegerv(binding, &handle);
    return GLuint(handle) == window->Framebuffer() ? window : nullptr;
}

// Pixels of a multisampled framebuffer object can not be read, other than those of a window. So read from a copy.
class ReadScope {
  public:
    explicit ReadScope(bool depth = false) : window(Bound(GL_READ_FRAMEBUFFER_BINDING)) {
        if (!window)
            return;
        GLint draw_framebuffer = 0;
        glGetIntegerv(GL_DRAW_FRAMEBUFFER_BINDING, &draw_framebuffer);
        window->Resolve(depth ? GL_DEPTH_BUFFER_BIT | GL_STENCIL_BUFFER_BIT : GL_COLOR_BUFFER_BIT);
        real_BindFramebuffer(GL_DRAW_FRAMEBUFFER, draw_framebuffer);
        real_BindFramebuffer(GL_READ_FRAMEBUFFER, window->SurfaceFramebuffer());
    }

    ~ReadScope() {
        if (window)
            real_BindFramebuffer(GL_READ_FRAMEBUFFER, window->Framebuffer());
    }

    static bool IsDepth(GLenum format) {
        return format == GL_DEPTH_COMPONENT || format == GL_DEPTH_STENCIL || format == GL_STENCIL_INDEX;
    }

  private:
    MacGLWindow *const window;
};

static void GLAD_API_PTR BindFramebuffer(GLenum target, GLuint handle) {
    const auto window = handle ? nullptr : Current();
    real_BindFramebuffer(target, window ? window->Framebuffer() : handle);
}

static void GLAD_API_PTR BindFramebufferEXT(GLenum target, GLuint handle) {
    const auto window = handle ? nullptr : Current();
    real_BindFramebufferEXT(target, window ? window->Framebuffer() : handle);
}

// GL_FRONT_LEFT to GL_FRONT_AND_BACK only exist for windows
static GLenum TranslateBuffer(GLenum buffer, GLenum binding) {
    const bool is_window = buffer >= GL_FRONT_LEFT && buffer <= GL_FRONT_AND_BACK && Bound(binding);
    return is_window ? GL_COLOR_ATTACHMENT0 : buffer;
}

static void GLAD_API_PTR DrawBuffer(GLenum buffer) {
    real_DrawBuffer(TranslateBuffer(buffer, GL_DRAW_FRAMEBUFFER_BINDING));
}

static void GLAD_API_PTR ReadBuffer(GLenum buffer) {
    real_ReadBuffer(TranslateBuffer(buffer, GL_READ_FRAMEBUFFER_BINDING));
}

static void GLAD_API_PTR ReadPixels(GLint x, GLint y, GLsizei w, GLsizei h, GLenum format, GLenum type, void *pixels) {
    ReadScope scope(ReadScope::IsDepth(format));
    real_ReadPixels(x, y, w, h, format, type, pixels);
}

static void GLAD_API_PTR CopyPixels(GLint x, GLint y, GLsizei w, GLsizei h, GLenum type) {
    ReadScope scope(type != GL_COLOR);
    real_CopyPixels(x, y, w, h, type);
}

static bool IsDepthFormat(GLenum format) {
    return ReadScope::IsDepth(format) || (format >= GL_DEPTH_COMPONENT16 && format <= GL_DEPTH_COMPONENT32) || format == GL_DEPTH24_STENCIL8;
}

static void GLAD_API_PTR CopyTexImage1D(GLenum target, GLint level, GLenum format, GLint x, GLint y, GLsizei w, GLint border) {
    ReadScope scope(IsDepthFormat(format));
    real_CopyTexImage1D(target, level, format, x, y, w, border);
}

static void GLAD_API_PTR CopyTexImage2D(GLenum target, GLint level, GLenum format, GLint x, GLint y, GLsizei w, GLsizei h, GLint border) {
    ReadScope scope(IsDepthFormat(format));
    real_CopyTexImage2D(target, level, format, x, y, w, h, border);
}

static void GLAD_API_PTR CopyTexSubImage1D(GLenum target, GLint level, GLint to_x, GLint x, GLint y, GLsizei w) {
    ReadScope scope;
    real_CopyTexSubImage1D(target, level, to_x, x, y, w);
}

static void GLAD_API_PTR CopyTexSubImage2D(GLenum target, GLint level, GLint to_x, GLint to_y, GLint x, GLint y, GLsizei w, GLsizei h) {
    ReadScope scope;
    real_CopyTexSubImage2D(target, level, to_x, to_y, x, y, w, h);
}

static void GLAD_API_PTR CopyTexSubImage3D(GLenum target, GLint level, GLint to_x, GLint to_y, GLint to_z, GLint x, GLint y, GLsizei w, GLsizei h) {
    ReadScope scope;
    real_CopyTexSubImage3D(target, level, to_x, to_y, to_z, x, y, w, h);
}

template <typename T> static void Replace(T &function, T &real, T replacement) {
    if (function && function != replacement) {
        real = function;
        function = replacement;
    }
}

// Needed again whenever GLAD has loaded the functions
void MacGL_ReplaceFunctions() {
    Replace(glad_glBindFramebuffer, real_BindFramebuffer, BindFramebuffer);
    Replace(glad_glBindFramebufferEXT, real_BindFramebufferEXT, BindFramebufferEXT);
    Replace(glad_glDrawBuffer, real_DrawBuffer, DrawBuffer);
    Replace(glad_glReadBuffer, real_ReadBuffer, ReadBuffer);
    Replace(glad_glReadPixels, real_ReadPixels, ReadPixels);
    Replace(glad_glCopyPixels, real_CopyPixels, CopyPixels);
    Replace(glad_glCopyTexImage1D, real_CopyTexImage1D, CopyTexImage1D);
    Replace(glad_glCopyTexImage2D, real_CopyTexImage2D, CopyTexImage2D);
    Replace(glad_glCopyTexSubImage1D, real_CopyTexSubImage1D, CopyTexSubImage1D);
    Replace(glad_glCopyTexSubImage2D, real_CopyTexSubImage2D, CopyTexSubImage2D);
    Replace(glad_glCopyTexSubImage3D, real_CopyTexSubImage3D, CopyTexSubImage3D);
}

//----------------------------------------------------------------------------------------------------------------------
// Surfaces
//----------------------------------------------------------------------------------------------------------------------

GLADapiproc MacGL_GetProcAddress(const char *name) {
    static const auto library = dlopen("/System/Library/Frameworks/OpenGL.framework/OpenGL", RTLD_LAZY);
    return library ? GLADapiproc(dlsym(library, name)) : nullptr;
}

IOSurfaceRef MacGL_NewSurface(int width, int height) {
    const int32_t rowSize = int32_t(IOSurfaceAlignProperty(kIOSurfaceBytesPerRow, size_t(width) * 4));
    const int32_t values[] = {width, height, 4, rowSize, 'BGRA'};
    const void *keys[] = {kIOSurfaceWidth, kIOSurfaceHeight, kIOSurfaceBytesPerElement, kIOSurfaceBytesPerRow, kIOSurfacePixelFormat};
    const void *numbers[5];
    for (auto i = 0; i < 5; i++)
        numbers[i] = CFNumberCreate(nullptr, kCFNumberSInt32Type, &values[i]);
    auto properties = CFDictionaryCreate(nullptr, keys, numbers, 5, &kCFTypeDictionaryKeyCallBacks, &kCFTypeDictionaryValueCallBacks);
    auto surface = IOSurfaceCreate(properties);
    CFRelease(properties);
    for (auto number : numbers)
        CFRelease(number);
    if (!surface)
        libqb_log_error("Failed to create a %dx%d surface for SUB _GL", width, height);
    return surface;
}

bool MacGL_AttachSurface(CGLContextObj context, IOSurfaceRef surface, GLuint &texture) {
    GLint oldTexture = 0;
    glGetIntegerv(GL_TEXTURE_BINDING_RECTANGLE, &oldTexture);
    if (!texture)
        glGenTextures(1, &texture);
    glBindTexture(GL_TEXTURE_RECTANGLE, texture);
    const auto error = CGLTexImageIOSurface2D(context, GL_TEXTURE_RECTANGLE, GL_RGBA8, GLsizei(IOSurfaceGetWidth(surface)),
                                              GLsizei(IOSurfaceGetHeight(surface)), GL_BGRA, GL_UNSIGNED_INT_8_8_8_8_REV, surface, 0);
    glTexParameteri(GL_TEXTURE_RECTANGLE, GL_TEXTURE_MIN_FILTER, GL_NEAREST);
    glTexParameteri(GL_TEXTURE_RECTANGLE, GL_TEXTURE_MAG_FILTER, GL_NEAREST);
    glBindTexture(GL_TEXTURE_RECTANGLE, oldTexture);
    return error == kCGLNoError;
}

//----------------------------------------------------------------------------------------------------------------------
// Window
//----------------------------------------------------------------------------------------------------------------------

void MacGLWindow::Create() {
    context = CGLGetCurrentContext();
    glGenFramebuffers(1, &framebuffer);
    glGenRenderbuffers(1, &color_buffer);
    glGenRenderbuffers(1, &depth_buffer);
    glGenFramebuffers(1, &surface_framebuffer);
    glGenRenderbuffers(1, &surface_depth_buffer);

    for (auto &window : windows) {
        if (!window) {
            window = this;
            break;
        }
    }
    MacGL_ReplaceFunctions();
}

void MacGLWindow::Destroy() {
    for (auto &window : windows) {
        if (window == this)
            window = nullptr;
    }
    context = nullptr;
    framebuffer = color_buffer = depth_buffer = 0;
    surface_framebuffer = surface_texture = surface_depth_buffer = 0;
}

bool MacGLWindow::SetSurface(IOSurfaceRef surface) {
    width = GLsizei(IOSurfaceGetWidth(surface));
    height = GLsizei(IOSurfaceGetHeight(surface));

    // Keep the bindings of the program
    GLint old_renderbuffer = 0, old_draw = 0, old_read = 0;
    glGetIntegerv(GL_RENDERBUFFER_BINDING, &old_renderbuffer);
    glGetIntegerv(GL_DRAW_FRAMEBUFFER_BINDING, &old_draw);
    glGetIntegerv(GL_READ_FRAMEBUFFER_BINDING, &old_read);

    bool ok = MacGL_AttachSurface(context, surface, surface_texture);
    real_BindFramebuffer(GL_FRAMEBUFFER, surface_framebuffer);
    glFramebufferTexture2D(GL_FRAMEBUFFER, GL_COLOR_ATTACHMENT0, GL_TEXTURE_RECTANGLE, surface_texture, 0);
    glBindRenderbuffer(GL_RENDERBUFFER, surface_depth_buffer);
    glRenderbufferStorage(GL_RENDERBUFFER, GL_DEPTH24_STENCIL8, width, height);
    glFramebufferRenderbuffer(GL_FRAMEBUFFER, GL_DEPTH_STENCIL_ATTACHMENT, GL_RENDERBUFFER, surface_depth_buffer);
    ok = glCheckFramebufferStatus(GL_FRAMEBUFFER) == GL_FRAMEBUFFER_COMPLETE && ok;

    real_BindFramebuffer(GL_FRAMEBUFFER, framebuffer);
    glBindRenderbuffer(GL_RENDERBUFFER, color_buffer);
    glRenderbufferStorageMultisample(GL_RENDERBUFFER, samples, GL_RGBA8, width, height);
    glFramebufferRenderbuffer(GL_FRAMEBUFFER, GL_COLOR_ATTACHMENT0, GL_RENDERBUFFER, color_buffer);
    glBindRenderbuffer(GL_RENDERBUFFER, depth_buffer);
    glRenderbufferStorageMultisample(GL_RENDERBUFFER, samples, GL_DEPTH24_STENCIL8, width, height);
    glFramebufferRenderbuffer(GL_FRAMEBUFFER, GL_DEPTH_STENCIL_ATTACHMENT, GL_RENDERBUFFER, depth_buffer);
    ok = glCheckFramebufferStatus(GL_FRAMEBUFFER) == GL_FRAMEBUFFER_COMPLETE && ok;

    glBindRenderbuffer(GL_RENDERBUFFER, old_renderbuffer);
    real_BindFramebuffer(GL_DRAW_FRAMEBUFFER, old_draw ? old_draw : framebuffer);
    real_BindFramebuffer(GL_READ_FRAMEBUFFER, old_read ? old_read : framebuffer);

    if (!ok)
        libqb_log_error("Failed to use a %dx%d surface for SUB _GL", width, height);
    return ok;
}

// The scissor test would limit this
static void CopyFramebuffer(GLuint from, GLuint to, GLsizei width, GLsizei height, GLbitfield buffers) {
    const GLboolean scissor = glIsEnabled(GL_SCISSOR_TEST);
    glDisable(GL_SCISSOR_TEST);
    real_BindFramebuffer(GL_READ_FRAMEBUFFER, from);
    real_BindFramebuffer(GL_DRAW_FRAMEBUFFER, to);
    glBlitFramebuffer(0, 0, width, height, 0, 0, width, height, buffers, GL_NEAREST);
    if (scissor)
        glEnable(GL_SCISSOR_TEST);
}

void MacGLWindow::Load() {
    CopyFramebuffer(surface_framebuffer, framebuffer, width, height, GL_COLOR_BUFFER_BIT);
    real_BindFramebuffer(GL_FRAMEBUFFER, framebuffer);
}

void MacGLWindow::Resolve(GLbitfield buffers) {
    CopyFramebuffer(framebuffer, surface_framebuffer, width, height, buffers);
}

void MacGLWindow::Store() {
    Resolve(GL_COLOR_BUFFER_BIT);
    real_BindFramebuffer(GL_FRAMEBUFFER, framebuffer);
    glFlush();
}
