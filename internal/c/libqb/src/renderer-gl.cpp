//----------------------------------------------------------------------------------------------------------------------
// OpenGL implementation of the drawing interface
//
// This uses the fixed-function pipeline and hence needs a compatibility profile context.
//----------------------------------------------------------------------------------------------------------------------

#include "libqb-common.h"

#include "extended_math.h"
#include "glut-emu.h"
#include "graphics.h"
#include "gui.h"
#include "logging.h"
#include "renderer.h"
#include "window.h"

#ifdef QB64_WINDOWS
#    include <windows.h> // required by glu.h
#endif
#include <glad/gl.h>
#ifdef QB64_MACOSX
#    include <OpenGL/glu.h>

#    include "mac-core-gl.h"
#else
#    include <GL/glu.h>
#endif

#include <cstdlib>
#include <cstring>
#include <utility>

static int32_t force_NPO2_fix = 0; // This should only be set to 1 for debugging QB64

// Expands the image to power of 2 dimensions. The result is only valid until the next call.
static const uint32_t *NPO2_texture_generate(int32_t *px, int32_t *py, const uint32_t *pixels) {
    static uint32_t *buffer = nullptr;
    static int32_t buffer_size_in_pixels = 0;

    const int32_t ox = *px;
    const int32_t oy = *py;

    // assume not negative & not 0
    const auto nx = int32_t(Math_RoundUpToPowerOf2(uint32_t(ox)));
    const auto ny = int32_t(Math_RoundUpToPowerOf2(uint32_t(oy)));

    if (nx == ox && ny == oy) {
        // no action required
        return pixels;
    }

    if (!pixels) { // no content, only the size matters
        *px = nx;
        *py = ny;
        return nullptr;
    }

    const int32_t size_in_pixels = nx * ny;
    if (size_in_pixels > buffer_size_in_pixels) {
        buffer = (uint32_t *)realloc(buffer, size_in_pixels * 4);
        buffer_size_in_pixels = size_in_pixels;
    }

    // copy source NPO2 rectangle into destination PO2 rectangle
    if (nx == ox) { // can copy as a single block
        memcpy(buffer, pixels, ox * oy * 4);
    } else {
        for (int32_t y = 0; y < oy; y++) {
            memcpy(buffer + nx * y, pixels + ox * y, ox * 4);
        }
    }

    // tidy edges - extend the right-most column and bottom-most row to avoid
    // pixel/color bleeding rhs column
    if (ox != nx) {
        for (int32_t y = 0; y < oy; y++) {
            buffer[ox + nx * y] = buffer[ox + nx * y - 1];
        }
    }
    // bottom row + 1 pixel for corner
    if (oy != ny) {
        const int32_t columns = (ox != nx) ? ox + 1 : ox;
        for (int32_t x = 0; x < columns; x++) {
            buffer[nx * oy + x] = buffer[nx * oy + x - nx];
        }
    }

    *px = nx;
    *py = ny;

    return buffer;
}

class RendererGL final : public Renderer {
  public:
    void Initialize() override {
        if (GLAD_GL_EXT_framebuffer_object) {
            framebufferobjects_supported = true;

            libqb_log_trace("GLAD_GL_EXT_framebuffer_object supported");
        }

        // GLFW_TODO: check implementation - glutInitDisplayMode(GLUT_RGB | GLUT_DOUBLE | GLUT_DEPTH | GLUT_MULTISAMPLE);
        glEnable(GL_MULTISAMPLE);
        glEnable(GL_DEPTH_TEST);
        glDepthFunc(GL_LESS);
        glClearColor(0.0f, 0.0f, 0.0f, 1.0f);
    }

    bool SupportsRenderTargets() const override {
        return framebufferobjects_supported;
    }

    Renderer_Texture CreateTexture(int32_t w, int32_t h, const uint32_t *pixels) override {
        // note: non power-of-2 dimensioned textures are supported on modern 3D cards and
        //      even on some older cards, as long as mip-mapping is not being used
        //      therefore, no attempt is made to convert the non-power-of-2 SCREEN
        //      sizes via software to avoid the performance hit this would incur
        GLuint handle = 0;
        glGenTextures(1, &handle);
        glBindTexture(GL_TEXTURE_2D, handle);

        Renderer_Texture texture = {int32_t(handle), PO2_FIX__OFF, w, h};

        // non-power of 2 dimensions fallback support
        glGetError(); // clear any previous errors
        if (force_NPO2_fix == 0)
            glTexImage2D(GL_TEXTURE_2D, 0, GL_RGBA, w, h, 0, GL_BGRA, GL_UNSIGNED_BYTE, pixels);
        if (glGetError() != 0 || force_NPO2_fix == 1) {
            const uint32_t *expanded_pixels = NPO2_texture_generate(&texture.w, &texture.h, pixels);
            glTexImage2D(GL_TEXTURE_2D, 0, GL_RGBA, texture.w, texture.h, 0, GL_BGRA, GL_UNSIGNED_BYTE, expanded_pixels);
            texture.PO2_fix = PO2_FIX__EXPANDED;
            if (glGetError() != 0) {
                gluBuild2DMipmaps(GL_TEXTURE_2D, GL_RGBA, w, h, GL_BGRA, GL_UNSIGNED_BYTE, pixels);
                const int error = glGetError();
                if (error) {
                    gui_alert("gluBuild2DMipmaps failed: %i", error);
                }
                texture.PO2_fix = PO2_FIX__MIPMAPPED;
                texture.w = w;
                texture.h = h;
            }
        }

        return texture;
    }

    void DestroyTexture(int32_t texture) override {
        const auto handle = GLuint(texture);
        glDeleteTextures(1, &handle);
    }

    void BindTexture(int32_t texture) override {
        glBindTexture(GL_TEXTURE_2D, texture);
    }

    void SetTextureFilter(int32_t shrunk, int32_t stretched, int32_t PO2_fix) override {
        // Use _MAPTRIANGLE's _SMOOTHSHRUNK to apply linear filtering
        const bool always_linear = (PO2_fix == PO2_FIX__MIPMAPPED);
        glTexParameterf(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, (always_linear || shrunk == SMOOTH_MODE__SMOOTH) ? GL_LINEAR : GL_NEAREST);
        glTexParameterf(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, (always_linear || stretched == SMOOTH_MODE__SMOOTH) ? GL_LINEAR : GL_NEAREST);
    }

    void SetTextureWrap(int32_t mode) override {
        const GLint wrap = (mode == TEXTURE_WRAP_MODE__WRAP) ? GL_REPEAT : GL_CLAMP_TO_EDGE;
        glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, wrap);
        glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, wrap);
    }

    int32_t CreateRenderTarget(int32_t texture) override {
        GLuint handle = 0;
        glGenFramebuffersEXT(1, &handle);
        glBindFramebufferEXT(GL_FRAMEBUFFER, handle);
        glFramebufferTexture2DEXT(GL_FRAMEBUFFER, GL_COLOR_ATTACHMENT0, GL_TEXTURE_2D, texture, 0);
        glColor4f(1.f, 1.f, 1.f, 1.f);
        return int32_t(handle);
    }

    void DestroyRenderTarget(int32_t target) override {
        const auto handle = GLuint(target);
        glDeleteFramebuffersEXT(1, &handle);
    }

    void BindRenderTarget(int32_t target) override {
        if (target || framebufferobjects_supported)
            glBindFramebufferEXT(GL_FRAMEBUFFER, target);
    }

    int32_t CreateDepthBuffer(int32_t w, int32_t h) override {
        // inspiration...
        // http://www.opengl.org/wiki/Framebuffer_Object_Examples#Color_texture.2C_Depth_texture
        GLuint handle = 0;
        glGenTextures(1, &handle);
        glBindTexture(GL_TEXTURE_2D, handle);
        glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, GL_REPEAT);
        glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_REPEAT);
        glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_NEAREST);
        glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, GL_NEAREST);
        glTexParameteri(GL_TEXTURE_2D, GL_DEPTH_TEXTURE_MODE, GL_INTENSITY);
        glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_COMPARE_MODE, GL_COMPARE_R_TO_TEXTURE);
        glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_COMPARE_FUNC, GL_LEQUAL);
        // NULL means reserve texture memory, but texels are undefined
        glTexImage2D(GL_TEXTURE_2D, 0, GL_DEPTH_COMPONENT24, w, h, 0, GL_DEPTH_COMPONENT, GL_UNSIGNED_BYTE, NULL);
        glFramebufferTexture2DEXT(GL_FRAMEBUFFER_EXT, GL_DEPTH_ATTACHMENT_EXT, GL_TEXTURE_2D, handle, 0 /*mipmap level*/);
        ClearDepth();
        return int32_t(handle);
    }

    void DestroyDepthBuffer(int32_t depth_buffer) override {
        DestroyTexture(depth_buffer);
    }

    void ClearColorAndDepth() override {
        Clear(GL_COLOR_BUFFER_BIT | GL_DEPTH_BUFFER_BIT);
    }

    void ClearDepth() override {
        Clear(GL_DEPTH_BUFFER_BIT);
    }

    void BeginTriangles() override {
        glColor4f(1.0f, 1.0f, 1.0f, 1.0f);
        glDisable(GL_COLOR_MATERIAL);
        glDisable(GL_LIGHTING);
        glEnable(GL_TEXTURE_2D);
        glEnableClientState(GL_VERTEX_ARRAY);
        glEnableClientState(GL_TEXTURE_COORD_ARRAY);
        glCullFace(GL_BACK);
    }

    void SetAlpha(int32_t mode) override {
        if (mode == ALPHA_MODE__DONT_BLEND) {
            glDisable(GL_BLEND);
        }
        if (mode == ALPHA_MODE__BLEND) {
            glEnable(GL_BLEND);
            if (framebufferobjects_supported) {
                glBlendFuncSeparateEXT(GL_SRC_ALPHA, GL_ONE_MINUS_SRC_ALPHA, GL_ONE, GL_ONE);
            } else {
                glBlendFunc(GL_SRC_ALPHA, GL_ONE_MINUS_SRC_ALPHA);
            }
        }
    }

    void SetDepthBuffer(int32_t mode) override {
        depth_locked = (mode == DEPTHBUFFER_MODE__LOCKED);
        if (mode == DEPTHBUFFER_MODE__OFF) {
            glDisable(GL_DEPTH_TEST);
            glAlphaFunc(GL_ALWAYS, 0);
        }
        if (mode == DEPTHBUFFER_MODE__ON) {
            glEnable(GL_DEPTH_TEST);
            glDepthMask(GL_TRUE);
            glAlphaFunc(GL_GREATER, 0.001);
            glEnable(GL_ALPHA_TEST);
        }
        if (mode == DEPTHBUFFER_MODE__LOCKED) {
            glEnable(GL_DEPTH_TEST);
            glDepthMask(GL_FALSE);
            glAlphaFunc(GL_ALWAYS, 0);
        }
    }

    void SetCull(int32_t mode, int32_t previous_mode) override {
        if (mode == CULL_MODE__NONE) {
            glDisable(GL_CULL_FACE);
        }
        if (mode == CULL_MODE__CLOCKWISE_ONLY) {
            glFrontFace(GL_CW);
            if (previous_mode != CULL_MODE__ANTICLOCKWISE_ONLY)
                glEnable(GL_CULL_FACE);
        }
        if (mode == CULL_MODE__ANTICLOCKWISE_ONLY) {
            glFrontFace(GL_CCW);
            if (previous_mode != CULL_MODE__CLOCKWISE_ONLY)
                glEnable(GL_CULL_FACE);
        }
    }

    void SetView2D(int32_t w, int32_t h, int32_t viewport_w, int32_t viewport_h, bool is_window) override {
        glMatrixMode(GL_PROJECTION);
        glLoadIdentity();
        glOrtho(0.0, w, 0.0, h, -1.0, 1.0);
        glMatrixMode(GL_MODELVIEW);
        glLoadIdentity();
        if (is_window) {
            glScalef(1, -1, 1);     // flip vertically
            glTranslatef(0, -h, 0); // move to new vertical position
        }
        glViewport(0, 0, viewport_w, viewport_h);
        has_texture_view = !is_window;
    }

    void SetView3D(int32_t w, int32_t h, int32_t viewport_w, int32_t viewport_h, float fov, bool is_window) override {
        glViewport(0, 0, viewport_w, viewport_h);
        has_texture_view = !is_window;
        glMatrixMode(GL_PROJECTION);
        glLoadIdentity();
        if (!is_window)
            glScalef(1.0, -1.0, 1.0);
        // Set the Field of view angle (in degrees), the aspect ratio, and the near and far planes
        gluPerspective(fov, (GLfloat)w / (GLfloat)h, 0.1, 10000.0);
        glMatrixMode(GL_MODELVIEW);
        glLoadIdentity();
    }

    void DrawTriangles(const float *vertices, int32_t components, const float *texcoords, int32_t vertex_count) override {
        // ref:
        // http://stackoverflow.com/questions/5009014/draw-square-with-opengl-es-for-ios
        glVertexPointer(components, GL_FLOAT, components * sizeof(float), vertices); // http://www.opengl.org/sdk/docs/man2/xhtml/glVertexPointer.xml
        glTexCoordPointer(2, GL_FLOAT, 2 * sizeof(float), texcoords);                // http://www.opengl.org/sdk/docs/man2/xhtml/glTexCoordPointer.xml
        glDrawArrays(GL_TRIANGLES, 0, vertex_count);                                 // start index, number of indexes
    }

    void ResetState() override {
        depth_locked = false;
        glDisable(GL_TEXTURE_2D);
        glDisable(GL_ALPHA_TEST);
        glDisable(GL_BLEND);
        glDisable(GL_COLOR_MATERIAL);
        glDisable(GL_DEPTH_TEST);
        glDepthMask(GL_TRUE);
        glDisable(GL_LIGHTING);
        glFrontFace(GL_CCW);
        glCullFace(GL_BACK);
        glDisable(GL_CULL_FACE);
        glDisableClientState(GL_VERTEX_ARRAY);
        glDisableClientState(GL_TEXTURE_COORD_ARRAY);
        glAlphaFunc(GL_ALWAYS, 0);
        BindRenderTarget(0);
        glBindTexture(GL_TEXTURE_2D, 0);
        glClear(GL_DEPTH_BUFFER_BIT);
        glColor4f(1.f, 1.f, 1.f, 1.f);
        glMatrixMode(GL_PROJECTION);
        glLoadIdentity();
        glMatrixMode(GL_MODELVIEW);
        glLoadIdentity();
    }

    void BeginUserCode() override {
        // The viewport must fit the window. But the program may have set its own one, which stays until
        // something else is drawn or the size changes.
        const auto size = GLUTEmu_WindowGetFramebufferSize();
        if (size.first > 0 && size.second > 0 && (has_texture_view || size != user_window_size)) {
            glViewport(0, 0, size.first, size.second);
            has_texture_view = false;
            user_window_size = size;
        }
#ifdef QB64_MACOSX
        core_active = (GLVersion > 21) && core.Begin();
#endif
    }

    // Our own layers are drawn with the fixed-function pipeline and client side
    // arrays. Anything SUB _GL left active which overrides these must be turned off,
    // otherwise the layers vanish or their array pointers are taken as buffer offsets.
    void EndUserCode() override {
#ifdef QB64_MACOSX
        if (core_active) { // the state of the window was not touched
            core.End();
            core_active = false;
            return;
        }
#endif
        if (GLAD_GL_VERSION_2_0) {
            glUseProgram(0);
            glBlendEquation(GL_FUNC_ADD);
        }
        if (GLAD_GL_VERSION_4_1)
            glBindProgramPipeline(0);
        if (GLAD_GL_VERSION_3_0) {
            glBindVertexArray(0);
            glDisable(GL_RASTERIZER_DISCARD);
            glDisable(GL_FRAMEBUFFER_SRGB);
        }
        if (GLAD_GL_VERSION_2_0) {
            static GLint attributes = 0;
            if (!attributes)
                glGetIntegerv(GL_MAX_VERTEX_ATTRIBS, &attributes);
            for (GLint i = 0; i < attributes; i++)
                glDisableVertexAttribArray(i);
        }
        if (GLAD_GL_VERSION_1_5) {
            glBindBuffer(GL_ARRAY_BUFFER, 0);
            glBindBuffer(GL_ELEMENT_ARRAY_BUFFER, 0);
        }
        if (GLAD_GL_VERSION_2_1) {
            glBindBuffer(GL_PIXEL_PACK_BUFFER, 0);
            glBindBuffer(GL_PIXEL_UNPACK_BUFFER, 0);
        }
        BindRenderTarget(0);
        if (GLAD_GL_VERSION_1_3) {
            static GLint units = 0;
            if (!units)
                glGetIntegerv(GL_MAX_TEXTURE_UNITS, &units);
            for (GLint i = units - 1; i >= 0; i--) { // ends with unit 0 being active
                glActiveTexture(GL_TEXTURE0 + i);
                glDisable(GL_TEXTURE_CUBE_MAP);
                glDisable(GL_TEXTURE_3D);
                glClientActiveTexture(GL_TEXTURE0 + i);
                if (i) {
                    glDisable(GL_TEXTURE_2D);
                    glDisable(GL_TEXTURE_1D);
                    glDisableClientState(GL_TEXTURE_COORD_ARRAY);
                }
            }
            glActiveTexture(GL_TEXTURE0);
            glClientActiveTexture(GL_TEXTURE0);
        }
        if (GLAD_GL_VERSION_3_3)
            glBindSampler(0, 0);
    }

  private:
    // glClear() ignores the depth buffer while writing to it is turned off
    void Clear(GLbitfield buffers) {
        glDepthMask(GL_TRUE);
        glClear(buffers);
        if (depth_locked)
            glDepthMask(GL_FALSE);
    }

    bool framebufferobjects_supported = false;
    bool depth_locked = false;
    bool has_texture_view = false;             // is the viewport the one of a texture?
    std::pair<int, int> user_window_size = {}; // for the last SUB _GL
#ifdef QB64_MACOSX
    MacCoreGL core;
    bool core_active = false;
#endif
};

Renderer &Renderer_GetOpenGL() {
    static RendererGL renderer;
    return renderer;
}
