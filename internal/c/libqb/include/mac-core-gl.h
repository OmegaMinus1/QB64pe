// OpenGL 3.2 - 4.1 for SUB _GL on macOS ($GLVERSION)
//
// macOS has OpenGL 2.1 with the fixed-function pipeline, which our own drawing
// needs, or a newer "core" version without it. A context can only have one of
// them, and they can not share objects. So SUB _GL gets a core context of its own
// which draws to an IOSurface, that is memory both contexts can use as a texture.
// The surface starts with what was drawn to the window before, and replaces it
// afterwards. Hence blending, clearing and reading pixels work as usual.
//
// Use it on the thread owning the window, with the context of the window being active.
#pragma once

#include "libqb-common.h"

#ifdef QB64_MACOSX
#    include "glut-emu.h"
#    include "logging.h"

#    include <glad/gl.h>

#    include <CoreFoundation/CoreFoundation.h>
#    include <IOSurface/IOSurface.h>
#    include <OpenGL/OpenGL.h>

#    define GLFW_INCLUDE_NONE
#    include <GLFW/glfw3.h>

// The header declaring this can not be used together with GLAD
extern "C" CGLError CGLTexImageIOSurface2D(CGLContextObj ctx, GLenum target, GLenum internal_format, GLsizei width, GLsizei height, GLenum format, GLenum type,
                                           IOSurfaceRef ioSurface, GLuint plane);

class MacCoreGL {
  public:
    // Activates the core context, with a clean state. Returns false if there is none, nothing has changed then.
    bool Begin() {
        if (failed || (!coreContext && !CreateContext()))
            return false;

        windowContext = CGLGetCurrentContext();
        glGetIntegerv(GL_VIEWPORT, viewport);
        auto size = GLUTEmu_WindowGetFramebufferSize();
        if (size.first <= 0 || size.second <= 0)
            return false; // minimized
        if ((size.first != width || size.second != height) && !CreateSurface(size.first, size.second)) {
            failed = true;
            return false;
        }

        glBindTexture(GL_TEXTURE_RECTANGLE, windowTexture);
        glCopyTexSubImage2D(GL_TEXTURE_RECTANGLE, 0, 0, 0, 0, 0, width, height);
        glBindTexture(GL_TEXTURE_RECTANGLE, 0);
        glFlush(); // makes the content available to the other context

        CGLSetCurrentContext(coreContext);
        ResetState();

        // The window is framebuffer 0 for the user
        realBindFramebuffer = glad_glBindFramebuffer;
        realDrawBuffer = glad_glDrawBuffer;
        realReadBuffer = glad_glReadBuffer;
        glad_glBindFramebuffer = BindFramebuffer;
        glad_glDrawBuffer = DrawBuffer;
        glad_glReadBuffer = ReadBuffer;

        return true;
    }

    // Goes back to the context of the window and puts the picture there. Only to be called if Begin() was successful.
    void End() {
        glad_glBindFramebuffer = realBindFramebuffer;
        glad_glDrawBuffer = realDrawBuffer;
        glad_glReadBuffer = realReadBuffer;

        glFlush();
        CGLSetCurrentContext(windowContext);

        // Everything else needed for this was set by Renderer::ResetState() before
        const auto w = GLfloat(width), h = GLfloat(height);
        glViewport(0, 0, width, height);
        glEnable(GL_TEXTURE_RECTANGLE);
        glBindTexture(GL_TEXTURE_RECTANGLE, windowTexture);
        glBegin(GL_QUADS);
        glTexCoord2f(0, 0);
        glVertex2f(-1, -1);
        glTexCoord2f(w, 0);
        glVertex2f(1, -1);
        glTexCoord2f(w, h);
        glVertex2f(1, 1);
        glTexCoord2f(0, h);
        glVertex2f(-1, 1);
        glEnd();
        glBindTexture(GL_TEXTURE_RECTANGLE, 0);
        glDisable(GL_TEXTURE_RECTANGLE);
        glViewport(viewport[0], viewport[1], viewport[2], viewport[3]);
    }

  private:
    bool CreateContext() {
        const auto oldContext = CGLGetCurrentContext();

        for (auto profile : {kCGLOGLPVersion_GL4_Core, kCGLOGLPVersion_GL3_Core}) {
            const CGLPixelFormatAttribute attributes[] = {kCGLPFAAccelerated, kCGLPFAOpenGLProfile, CGLPixelFormatAttribute(profile),
                                                          CGLPixelFormatAttribute(0)};
            CGLPixelFormatObj format = nullptr;
            GLint count = 0;
            if (CGLChoosePixelFormat(attributes, &format, &count) != kCGLNoError || !format)
                continue;
            CGLCreateContext(format, nullptr, &coreContext);
            CGLDestroyPixelFormat(format);
            if (coreContext)
                break;
        }
        if (!coreContext) {
            libqb_log_error("Failed to create an OpenGL core context, SUB _GL uses the one of the window");
            failed = true;
            return false;
        }

        // This only adds the functions not available before. As it also changes what
        // GLAD reports as supported, it is done for the context of the window again.
        CGLSetCurrentContext(coreContext);
        coreVersion = gladLoadGL(glfwGetProcAddress);
        libqb_log_trace("OpenGL version for SUB _GL: %s", glGetString(GL_VERSION));
        CGLSetCurrentContext(oldContext);
        const auto getStringi = glad_glGetStringi;
        glad_glGetStringi = nullptr; // GLAD would use this to list the extensions, which needs OpenGL 3.0
        gladLoadGL(glfwGetProcAddress);
        glad_glGetStringi = getStringi;

        return true;
    }

    // Called with the context of the window being active
    bool CreateSurface(int newWidth, int newHeight) {
        width = newWidth;
        height = newHeight;

        const int32_t values[] = {width, height, 4, 'BGRA'};
        const void *keys[] = {kIOSurfaceWidth, kIOSurfaceHeight, kIOSurfaceBytesPerElement, kIOSurfacePixelFormat};
        const void *numbers[4];
        for (auto i = 0; i < 4; i++)
            numbers[i] = CFNumberCreate(nullptr, kCFNumberSInt32Type, &values[i]);
        auto properties = CFDictionaryCreate(nullptr, keys, numbers, 4, &kCFTypeDictionaryKeyCallBacks, &kCFTypeDictionaryValueCallBacks);
        auto surface = IOSurfaceCreate(properties);
        CFRelease(properties);
        for (auto number : numbers)
            CFRelease(number);
        if (!surface) {
            libqb_log_error("Failed to create a %dx%d surface for SUB _GL", width, height);
            return false;
        }

        // The textures keep the surface alive
        auto ok = AttachSurface(windowContext, surface, windowTexture);
        CGLSetCurrentContext(coreContext);
        ok = AttachSurface(coreContext, surface, coreTexture) && ok;
        CFRelease(surface);

        GLint oldRenderbuffer = 0;
        glGetIntegerv(GL_RENDERBUFFER_BINDING, &oldRenderbuffer);
        if (!framebuffer) {
            glGenFramebuffers(1, &framebuffer);
            glGenRenderbuffers(1, &depthBuffer);
        }
        glBindFramebuffer(GL_FRAMEBUFFER, framebuffer);
        glFramebufferTexture2D(GL_FRAMEBUFFER, GL_COLOR_ATTACHMENT0, GL_TEXTURE_RECTANGLE, coreTexture, 0);
        glBindRenderbuffer(GL_RENDERBUFFER, depthBuffer);
        glRenderbufferStorage(GL_RENDERBUFFER, GL_DEPTH24_STENCIL8, width, height);
        glFramebufferRenderbuffer(GL_FRAMEBUFFER, GL_DEPTH_STENCIL_ATTACHMENT, GL_RENDERBUFFER, depthBuffer);
        glBindRenderbuffer(GL_RENDERBUFFER, oldRenderbuffer);
        ok = glCheckFramebufferStatus(GL_FRAMEBUFFER) == GL_FRAMEBUFFER_COMPLETE && ok;
        CGLSetCurrentContext(windowContext);

        if (!ok)
            libqb_log_error("Failed to use the %dx%d surface for SUB _GL", width, height);
        return ok;
    }

    static bool AttachSurface(CGLContextObj context, IOSurfaceRef surface, GLuint &texture) {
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

    // Does the same as Renderer::ResetState() and Renderer::EndUserCode() do for the context of the
    // window. A program must not behave differently here because of something it left active.
    void ResetState() {
        glUseProgram(0);
        if (coreVersion >= GLAD_MAKE_VERSION(4, 1))
            glBindProgramPipeline(0);
        glBindVertexArray(0);
        glBindBuffer(GL_ARRAY_BUFFER, 0);
        glBindBuffer(GL_PIXEL_PACK_BUFFER, 0);
        glBindBuffer(GL_PIXEL_UNPACK_BUFFER, 0);
        glActiveTexture(GL_TEXTURE0);
        glBindTexture(GL_TEXTURE_2D, 0);
        if (coreVersion >= GLAD_MAKE_VERSION(3, 3))
            glBindSampler(0, 0);
        glDisable(GL_RASTERIZER_DISCARD);
        glDisable(GL_FRAMEBUFFER_SRGB);
        glDisable(GL_BLEND);
        glBlendEquation(GL_FUNC_ADD);
        glDisable(GL_CULL_FACE);
        glCullFace(GL_BACK);
        glFrontFace(GL_CCW);
        glDisable(GL_DEPTH_TEST);
        glDepthMask(GL_TRUE);

        glBindFramebuffer(GL_FRAMEBUFFER, framebuffer);
        glDisable(GL_SCISSOR_TEST); // it would limit the clearing
        glClearBufferfi(GL_DEPTH_STENCIL, 0, 1.0f, 0);
        glViewport(viewport[0], viewport[1], viewport[2], viewport[3]);
    }

    static void GLAD_API_PTR BindFramebuffer(GLenum target, GLuint handle) {
        realBindFramebuffer(target, handle ? handle : framebuffer);
    }

    // GL_FRONT_LEFT to GL_FRONT_AND_BACK only exist for windows
    static GLenum TranslateBuffer(GLenum buffer) {
        return (buffer >= GL_FRONT_LEFT && buffer <= GL_FRONT_AND_BACK) ? GL_COLOR_ATTACHMENT0 : buffer;
    }

    static void GLAD_API_PTR DrawBuffer(GLenum buffer) {
        realDrawBuffer(TranslateBuffer(buffer));
    }

    static void GLAD_API_PTR ReadBuffer(GLenum buffer) {
        realReadBuffer(TranslateBuffer(buffer));
    }

    bool failed = false;
    CGLContextObj windowContext = nullptr;
    CGLContextObj coreContext = nullptr;
    int coreVersion = 0;
    int width = 0;
    int height = 0;
    GLint viewport[4] = {};
    GLuint windowTexture = 0; // these are the same surface
    GLuint coreTexture = 0;
    GLuint depthBuffer = 0;

    static inline GLuint framebuffer = 0;
    static inline PFNGLBINDFRAMEBUFFERPROC realBindFramebuffer = nullptr;
    static inline PFNGLDRAWBUFFERPROC realDrawBuffer = nullptr;
    static inline PFNGLREADBUFFERPROC realReadBuffer = nullptr;
};

#endif // QB64_MACOSX
