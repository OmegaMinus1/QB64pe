//----------------------------------------------------------------------------------------------------------------------
// OpenGL implementation of the window surface
//----------------------------------------------------------------------------------------------------------------------

#include "libqb-common.h"

#include "logging.h"
#include "window-surface.h"

#include <glad/gl.h>

#include <chrono>
#include <thread>

#if defined(QB64_WINDOWS)
#    define GLFW_EXPOSE_NATIVE_WIN32
#    define GLFW_EXPOSE_NATIVE_WGL
#elif defined(QB64_MACOSX)
#    define GLFW_EXPOSE_NATIVE_NSGL
#elif defined(QB64_LINUX)
#    define GLFW_EXPOSE_NATIVE_GLX
#endif
#include <GLFW/glfw3native.h>

#if defined(QB64_WINDOWS)
#    include "win-wgl-surface.h"
#endif

// Is there a SUB _GL? See libqb.cpp
extern const bool program_uses_opengl;

class WindowSurfaceGL final : public WindowSurface {
  public:
    void SetWindowHints() override {
        glfwWindowHint(GLFW_CLIENT_API, GLFW_OPENGL_API);
    }

#if defined(QB64_WINDOWS)
    bool Create(GLFWwindow *owner, const Events &events) override {
#else
    bool Create(GLFWwindow *owner) override {
#endif
        window = owner;
        glfwMakeContextCurrent(window);

#if defined(QB64_WINDOWS)
        // Keep the PR #785 drawable separate from GLFW's top-level HWND and HGLRC.
        // In a native move/size loop the child or subclass can repaint a cached frame.
        if (!winSurface.Create(window, events.refresh, events.dpi_change, events.tracking_limits)) {
            window = nullptr;
            return false;
        }
#endif

        auto version = gladLoadGL(glfwGetProcAddress);
        if (version == 0) {
            libqb_log_error("Failed to initialize OpenGL context");
            Destroy();
            return false;
        }

        libqb_log_trace("GLAD %s initialized", GLAD_GENERATOR_VERSION);
        libqb_log_trace("GLAD loaded with OpenGL %d.%d", GLAD_VERSION_MAJOR(version), GLAD_VERSION_MINOR(version));
        libqb_log_trace("OpenGL renderer: %s", glGetString(GL_RENDERER));
        libqb_log_trace("OpenGL vendor: %s", glGetString(GL_VENDOR));
        libqb_log_trace("OpenGL version: %s", glGetString(GL_VERSION));
        libqb_log_trace("OpenGL shading language version: %s", glGetString(GL_SHADING_LANGUAGE_VERSION));

        glfwSwapInterval(1);
        waits = true;
#if defined(QB64_MACOSX)
        last_frame = nullptr; // of a former window, and gone with its context
#endif

        return true;
    }

    void Destroy() override {
#if defined(QB64_WINDOWS)
        // Detach the subclass and unbind/release the child DC while the
        // GLFW parent/context are still alive. GLFW destroys its HGLRC.
        winSurface.Destroy();
#endif
        window = nullptr;
    }

    bool Present() override {
        if (const bool wait = WindowSurface_WaitsForScreen(); wait != waits) {
            waits = wait;
            glfwSwapInterval(wait ? 1 : 0);
        }
#if defined(QB64_WINDOWS)
        // GLFW's unmodified swap function targets its parent DC. Present
        // the drawable actually used for rendering when libqb owns one.
        if (winSurface.Active()) {
            winSurface.Swap();
            FinishFrame();
            return true;
        }
#endif
        glfwSwapBuffers(window);
        FinishFrame();
        return true;
    }

    const void *GetNativeContext() const override {
#if defined(QB64_WINDOWS)
        return reinterpret_cast<const void *>(glfwGetWGLContext(window));
#elif defined(QB64_MACOSX)
        return reinterpret_cast<const void *>(glfwGetNSGLContext(window));
#else
    return reinterpret_cast<const void *>(glfwGetGLXContext(window));
#endif
    }

    const void *GetNativeDrawable() const override {
#if defined(QB64_LINUX)
        return reinterpret_cast<const void *>(glfwGetGLXWindow(window));
#else
        return nullptr;
#endif
    }

#if defined(QB64_WINDOWS)
    bool Bind() override {
        return winSurface.Bind();
    }

    bool HasChildWindow() const override {
        return winSurface.Active();
    }

    bool Resize() override {
        return winSurface.Resize();
    }

    void RequestRefresh() override {
        winSurface.RequestRefresh();
    }
#endif

  private:
    // Drivers may return from swapping at once, and wait for the screen in one of the next OpenGL calls. With a
    // SUB _GL that would be inside of it, where the BASIC program is paused: it would get to run a few statements
    // a frame only. So the waiting is done here, while the program runs. macOS only waits for the frame before, as heavy
    // scenes get slower if the processor and the graphics card never work at the same time.
    void FinishFrame() {
        if (!program_uses_opengl)
            return;
#if defined(QB64_MACOSX)
        if (!glFenceSync || !glClientWaitSync || !glDeleteSync)
            return;
        if (last_frame) {
            // The driver would keep the processor busy if it was asked to wait. At most a second.
            for (int i = 0; i < 5000 && glClientWaitSync(last_frame, 0, 0) == GL_TIMEOUT_EXPIRED; i++)
                std::this_thread::sleep_for(std::chrono::microseconds(200));
            glDeleteSync(last_frame);
        }
        last_frame = glFenceSync(GL_SYNC_GPU_COMMANDS_COMPLETE, 0);
        glFlush();
#else
        glFinish();
#endif
    }

    GLFWwindow *window = nullptr;
    bool waits = true; // for the screen, before showing a frame
#if defined(QB64_MACOSX)
    GLsync last_frame = nullptr; // signaled when the graphics card has finished it
#endif
#if defined(QB64_WINDOWS)
    WinWglSurface winSurface; // libqb owns the drawable, GLFW owns the context
#endif
};

std::unique_ptr<WindowSurface> WindowSurface_NewOpenGL() {
    return std::make_unique<WindowSurfaceGL>();
}
