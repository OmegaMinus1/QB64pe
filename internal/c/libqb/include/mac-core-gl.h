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
#    include "mac-gl-window.h"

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
        coreWindow.Load();
        return true;
    }

    // Goes back to the context of the window and puts the picture there. Only to be called if Begin() was successful.
    void End() {
        coreWindow.Store();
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
        coreVersion = gladLoadGL(MacGL_GetProcAddress);
        libqb_log_trace("OpenGL version for SUB _GL: %s", glGetString(GL_VERSION));
        coreWindow.Create();
        CGLSetCurrentContext(oldContext);
        const auto getStringi = glad_glGetStringi;
        glad_glGetStringi = nullptr; // GLAD would use this to list the extensions, which needs OpenGL 3.0
        gladLoadGL(MacGL_GetProcAddress);
        glad_glGetStringi = getStringi;
        MacGL_ReplaceFunctions();

        return true;
    }

    // Called with the context of the window being active
    bool CreateSurface(int newWidth, int newHeight) {
        width = newWidth;
        height = newHeight;

        auto surface = MacGL_NewSurface(width, height);
        if (!surface)
            return false;

        // The textures keep the surface alive
        auto ok = MacGL_AttachSurface(windowContext, surface, windowTexture);
        CGLSetCurrentContext(coreContext);
        ok = coreWindow.SetSurface(surface) && ok;
        CFRelease(surface);
        CGLSetCurrentContext(windowContext);
        return ok;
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

        glBindFramebuffer(GL_FRAMEBUFFER, 0);
        glDisable(GL_SCISSOR_TEST); // it would limit the clearing
        glClearBufferfi(GL_DEPTH_STENCIL, 0, 1.0f, 0);
        glViewport(viewport[0], viewport[1], viewport[2], viewport[3]);
    }

    bool failed = false;
    CGLContextObj windowContext = nullptr;
    CGLContextObj coreContext = nullptr;
    int coreVersion = 0;
    int width = 0;
    int height = 0;
    GLint viewport[4] = {};
    MacGLWindow coreWindow;
    GLuint windowTexture = 0; // the same surface in the context of the window
};

#endif // QB64_MACOSX
