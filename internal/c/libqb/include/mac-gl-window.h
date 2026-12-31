//----------------------------------------------------------------------------------------------------------------------
// A framebuffer object which behaves like the window of an OpenGL context (macOS)
//
// SUB _GL needs this if the window itself can not be used, see mac-core-gl.h and mac-offscreen-gl.h. The picture is
// exchanged by an IOSurface, that is memory which other contexts and Metal can use as a texture.
//
// It is multisampled like the real window. Some functions of GLAD are replaced to make it appear as framebuffer 0, and to
// allow reading its pixels.
//----------------------------------------------------------------------------------------------------------------------

#pragma once

#include <glad/gl.h>

#include <IOSurface/IOSurface.h>
#include <OpenGL/OpenGL.h>

// For GLAD. GLFW can only do this if the window uses OpenGL.
GLADapiproc MacGL_GetProcAddress(const char *name);

// To be called whenever GLAD has loaded the functions
void MacGL_ReplaceFunctions();

// Returns NULL if there is not enough memory
IOSurfaceRef MacGL_NewSurface(int width, int height);

// Makes the surface available as a rectangle texture, which is created if it is 0
bool MacGL_AttachSurface(CGLContextObj context, IOSurfaceRef surface, GLuint &texture);

// All functions need the context to be active
class MacGLWindow {
  public:
    ~MacGLWindow() {
        Destroy();
    }

    // Uses the active context
    void Create();
    // The objects are deleted together with the context
    void Destroy();
    // Uses another surface, and its size. The bindings of the program are kept.
    bool SetSurface(IOSurfaceRef surface);

    // Copies from the surface to the window
    void Load();
    // Copies from the window to the surface. This changes the framebuffer bindings.
    void Resolve(GLbitfield buffers);
    // The same for the picture, and makes it available to others. Selects the window as framebuffer.
    void Store();

    CGLContextObj Context() const {
        return context;
    }

    GLuint Framebuffer() const {
        return framebuffer;
    }

    GLuint SurfaceFramebuffer() const {
        return surface_framebuffer;
    }

    GLuint SurfaceTexture() const {
        return surface_texture;
    }

  private:
    static constexpr GLsizei samples = 4;

    CGLContextObj context = nullptr;
    GLsizei width = 0;
    GLsizei height = 0;
    GLuint framebuffer = 0;
    GLuint color_buffer = 0;
    GLuint depth_buffer = 0;
    GLuint surface_framebuffer = 0; // not multisampled
    GLuint surface_texture = 0;
    GLuint surface_depth_buffer = 0;
};
