// Private OpenGL drawable for the GLUT emulation layer.
// GLFW continues to own the top-level window and HGLRC. This helper owns only
// the DC of the child window (win-child-window.h). Use it on the GLFW/window
// owner thread, and destroy it before glfwDestroyWindow.
#pragma once

#include "libqb-common.h"

#if defined(QB64_WINDOWS)
#include "logging.h"
#include "win-child-window.h"
#include <windows.h>
#include <versionhelpers.h>
#include <bit>

class WinWglSurface {
  public:
    WinWglSurface() = default;
    WinWglSurface(const WinWglSurface &) = delete;
    WinWglSurface &operator=(const WinWglSurface &) = delete;
    ~WinWglSurface() { Destroy(); }

    bool Create(GLFWwindow *owner, WinChildWindow::RefreshFunction refresh = nullptr, WinChildWindow::DpiChangeFunction dpiChange = nullptr,
                WinChildWindow::TrackingLimitsFunction trackingLimits = nullptr) {
        // Transparent/EGL windows retain GLFW's original drawable path. This
        // helper never accesses GLFW private structures or changes its sources.
        if (glfwGetWindowAttrib(owner, GLFW_TRANSPARENT_FRAMEBUFFER) == GLFW_TRUE ||
            glfwGetWindowAttrib(owner, GLFW_CONTEXT_CREATION_API) != GLFW_NATIVE_CONTEXT_API)
            return true;

        window = owner;
        context = glfwGetWGLContext(owner);
        if (!context)
            return Fail("cannot obtain the native context");
        if (!childWindow.Create(owner, refresh, dpiChange, trackingLimits)) {
            Destroy();
            return false;
        }

        dc = GetDC(childWindow.Handle());
        if (!dc)
            return Fail("cannot obtain the drawable DC");

        // Reuse the exact pixel-format index selected by GLFW (including its
        // multisample/depth/stencil choice), not a separately chosen format.
        // WGL permits the same HGLRC on another DC on the same device when its
        // pixel format matches. GLFW still owns and destroys that HGLRC.
        const HDC parentDC = GetDC(childWindow.Parent()); // GLFW's CS_OWNDC; no release needed.
        PIXELFORMATDESCRIPTOR pfd = {};
        const int format = parentDC ? GetPixelFormat(parentDC) : 0;
        if (!format || !DescribePixelFormat(parentDC, format, sizeof(pfd), &pfd) || !SetPixelFormat(dc, format, &pfd))
            return Fail("cannot copy the GLFW pixel format");

        // Match GLFW's Windows 7 DWM swap pacing. Modern Windows uses the WGL
        // swap interval directly. These APIs are optional and dynamically loaded.
        if (!IsWindows8OrGreater()) {
            dwmModule = LoadLibraryW(L"dwmapi.dll");
            if (dwmModule) {
                dwmComposition = LoadAPI<DwmCompositionFn>(dwmModule, "DwmIsCompositionEnabled");
                dwmFlush = LoadAPI<DwmFlushFn>(dwmModule, "DwmFlush");
            }
        }

        if (!Bind()) {
            Destroy();
            return false;
        }
        return true;
    }

    bool Active() const { return dc != nullptr; }

    bool Bind() const {
        if (!Active())
            return true;
        // Keep GLFW's public current-context bookkeeping in agreement with the
        // HGLRC, then select our DC. Native rebinds do not change the HGLRC.
        if (glfwGetCurrentContext() != window)
            glfwMakeContextCurrent(window);
        if (wglGetCurrentContext() == context && wglGetCurrentDC() == dc)
            return true;
        if (wglMakeCurrent(dc, context))
            return true;
        const DWORD error = GetLastError();
        glfwMakeContextCurrent(nullptr);
        libqb_log_error("Windows WGL surface: cannot bind the drawable (%lu)", static_cast<unsigned long>(error));
        return false;
    }

    bool Resize() { return !Active() || childWindow.Resize(); }

    void RequestRefresh() { childWindow.RequestRefresh(); }

    void Swap() const {
        if (!Bind())
            return;
        // GLUTEmu uses interval 1. GLFW disables that WGL interval on a
        // composited Windows 7 desktop, so preserve its DwmFlush path here.
        BOOL composition = FALSE;
        if (!glfwGetWindowMonitor(window) && dwmComposition && dwmFlush &&
            SUCCEEDED(dwmComposition(&composition)) && composition)
            dwmFlush();
        if (!::SwapBuffers(dc))
            libqb_log_error("Windows WGL surface: cannot swap the drawable (%lu)", static_cast<unsigned long>(GetLastError()));
    }

    void Destroy() {
        // Unbind before releasing the DC or destroying its HWND. Do not delete
        // the HGLRC: its owner is the unmodified GLFW context implementation.
        if (dc && wglGetCurrentDC() == dc)
            glfwMakeContextCurrent(nullptr);
        if (dc) {
            ReleaseDC(childWindow.Handle(), dc);
            dc = nullptr;
        }
        childWindow.Destroy();
        if (dwmModule) {
            FreeLibrary(dwmModule);
            dwmModule = nullptr;
        }
        window = nullptr;
        context = nullptr;
        dwmComposition = nullptr;
        dwmFlush = nullptr;
    }

  private:
    using DwmCompositionFn = HRESULT(WINAPI *)(BOOL *);
    using DwmFlushFn = HRESULT(WINAPI *)();

    template <typename Function> static Function LoadAPI(HMODULE module, const char *name) {
        // Windows loader function pointers have the target pointer width. Copy
        // that representation into the exact WINAPI prototype without a
        // mismatched-function-type cast or a 32-bit integer intermediate.
        return std::bit_cast<Function>(GetProcAddress(module, name));
    }

    bool Fail(const char *reason) {
        const DWORD error = GetLastError();
        libqb_log_error("Windows WGL surface: %s (%lu)", reason, static_cast<unsigned long>(error));
        Destroy();
        return false;
    }

    WinChildWindow childWindow;
    GLFWwindow *window = nullptr;
    HDC dc = nullptr;
    HGLRC context = nullptr;
    HMODULE dwmModule = nullptr;
    DwmCompositionFn dwmComposition = nullptr;
    DwmFlushFn dwmFlush = nullptr;
};
#endif
