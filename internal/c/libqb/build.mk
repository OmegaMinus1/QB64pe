
libqb-objs-y += $(PATH_LIBQB)/src/threading.o
libqb-objs-y += $(PATH_LIBQB)/src/array-copy.o
libqb-objs-y += $(PATH_LIBQB)/src/buffer.o
libqb-objs-y += $(PATH_LIBQB)/src/command.o
libqb-objs-y += $(PATH_LIBQB)/src/environ.o
libqb-objs-y += $(PATH_LIBQB)/src/file-fields.o
libqb-objs-y += $(PATH_LIBQB)/src/filepath.o
libqb-objs-y += $(PATH_LIBQB)/src/filesystem.o
libqb-objs-y += $(PATH_LIBQB)/src/datetime.o
libqb-objs-y += $(PATH_LIBQB)/src/error_handle.o
libqb-objs-y += $(PATH_LIBQB)/src/gfs.o
libqb-objs-y += $(PATH_LIBQB)/src/qblist.o
libqb-objs-y += $(PATH_LIBQB)/src/hexoctbin.o
libqb-objs-y += $(PATH_LIBQB)/src/keyboard.o
libqb-objs-y += $(PATH_LIBQB)/src/mouse.o
libqb-objs-y += $(PATH_LIBQB)/src/console.o
libqb-objs-y += $(PATH_LIBQB)/src/key-events.o
libqb-objs-y += $(PATH_LIBQB)/src/memblock.o
libqb-objs-y += $(PATH_LIBQB)/src/shell.o
libqb-objs-y += $(PATH_LIBQB)/src/unicode.o
libqb-objs-y += $(PATH_LIBQB)/src/qbs.o
libqb-objs-y += $(PATH_LIBQB)/src/qbs_str.o
libqb-objs-y += $(PATH_LIBQB)/src/qbs__tostr.o
libqb-objs-y += $(PATH_LIBQB)/src/qbs_cmem.o
libqb-objs-y += $(PATH_LIBQB)/src/qbs_mk_cv.o
libqb-objs-y += $(PATH_LIBQB)/src/qbs_val.o
libqb-objs-y += $(PATH_LIBQB)/src/string_functions.o
libqb-objs-y += $(PATH_LIBQB)/src/graphics.o
libqb-objs-y += $(PATH_LIBQB)/src/glut-emu.o
libqb-objs-y$(DEP_CONSOLE_ONLY) += $(PATH_LIBQB)/src/window-gui.o
libqb-objs-$(DEP_CONSOLE_ONLY) += $(PATH_LIBQB)/src/window-console.o

libqb-objs-y += $(PATH_LIBQB)/src/logging/logging.o
libqb-objs-y += $(PATH_LIBQB)/src/logging/qb64pe_symbol.o
libqb-objs-y += $(PATH_LIBQB)/src/logging/stacktrace.o
libqb-objs-y += $(PATH_LIBQB)/src/logging/handlers/fp_handler.o

# Windows MinGW symbol resolution
libqb-objs-$(win) += $(PATH_LIBQB)/src/logging/mingw/file.o
libqb-objs-$(win) += $(PATH_LIBQB)/src/logging/mingw/pe.o
libqb-objs-$(win) += $(PATH_LIBQB)/src/logging/mingw/pe_symtab.o
libqb-objs-$(win) += $(PATH_LIBQB)/src/logging/mingw/symbol.o

# Unix symbol resolution
libqb-objs-$(unix) += $(PATH_LIBQB)/src/logging/unix/symbol.o

libqb-objs-$(DEP_HTTP) += $(PATH_LIBQB)/src/qb_http.o
libqb-objs-y$(DEP_HTTP) += $(PATH_LIBQB)/src/qb_http-stub.o

libqb-objs-y += $(PATH_LIBQB)/src/threading-$(PLATFORM).o

libqb-objs-y$(DEP_CONSOLE_ONLY) += $(PATH_LIBQB)/src/main-thread-gui.o
libqb-objs-$(DEP_CONSOLE_ONLY) += $(PATH_LIBQB)/src/main-thread-console.o

# The graphics APIs. Vulkan is used on Windows only so far, Metal exists on macOS only.
libqb-objs-y += $(PATH_LIBQB)/src/graphics-api.o
libqb-objs-y$(DEP_CONSOLE_ONLY) += $(PATH_LIBQB)/src/renderer.o
libqb-objs-y$(DEP_CONSOLE_ONLY) += $(PATH_LIBQB)/src/renderer-gl.o
libqb-objs-y += $(PATH_LIBQB)/src/window-surface.o
libqb-objs-y += $(PATH_LIBQB)/src/window-surface-gl.o
ifeq ($(OS),win)
libqb-objs-y$(DEP_CONSOLE_ONLY) += $(PATH_LIBQB)/src/renderer-vk.o
libqb-objs-y += $(PATH_LIBQB)/src/window-surface-vk.o
libqb-objs-y += $(PATH_LIBQB)/src/vulkan-context.o
endif
ifeq ($(OS),osx)
libqb-objs-y$(DEP_CONSOLE_ONLY) += $(PATH_LIBQB)/src/renderer-mtl.o
libqb-objs-y += $(PATH_LIBQB)/src/window-surface-mtl.o
libqb-objs-y += $(PATH_LIBQB)/src/metal-context.o
libqb-objs-y += $(PATH_LIBQB)/src/mac-offscreen-gl.o
libqb-objs-y += $(PATH_LIBQB)/src/mac-gl-window.o
endif

# The Windows drawable is header-only; changing it must rebuild its owner.
ifeq ($(OS),win)
$(PATH_LIBQB)/src/window-surface-gl.o: $(PATH_LIBQB)/include/win-wgl-surface.h
$(PATH_LIBQB)/src/window-surface-gl.o $(PATH_LIBQB)/src/window-surface-vk.o: $(PATH_LIBQB)/include/win-child-window.h
endif

# The same goes for the additional OpenGL context on macOS
ifeq ($(OS),osx)
$(PATH_LIBQB)/src/renderer-gl.o: $(PATH_LIBQB)/include/mac-core-gl.h
$(PATH_LIBQB)/src/renderer-gl.o $(PATH_LIBQB)/src/mac-gl-window.o $(PATH_LIBQB)/src/mac-offscreen-gl.o $(PATH_LIBQB)/src/renderer-mtl.o $(PATH_LIBQB)/src/window-surface-mtl.o: $(PATH_LIBQB)/include/mac-gl-window.h
$(PATH_LIBQB)/src/mac-offscreen-gl.o $(PATH_LIBQB)/src/renderer-mtl.o $(PATH_LIBQB)/src/window-surface-mtl.o: $(PATH_LIBQB)/include/mac-offscreen-gl.h
endif

# The native-damage query is shared by the window owner and refresh wrapper.
$(PATH_LIBQB)/src/glut-emu.o $(PATH_LIBQB)/src/main-thread-gui.o $(PATH_LIBQB)/src/window-gui.o: $(PATH_LIBQB)/include/glut-emu.h

# The drawing interface is shared by its implementations and the initialization.
$(PATH_LIBQB)/src/renderer.o $(PATH_LIBQB)/src/renderer-gl.o $(PATH_LIBQB)/src/renderer-vk.o $(PATH_LIBQB)/src/renderer-mtl.o $(PATH_LIBQB)/src/main-thread-gui.o: $(PATH_LIBQB)/include/renderer.h

# The window surface is shared by its implementations and the window owner.
$(PATH_LIBQB)/src/window-surface.o $(PATH_LIBQB)/src/window-surface-gl.o $(PATH_LIBQB)/src/window-surface-vk.o $(PATH_LIBQB)/src/window-surface-mtl.o $(PATH_LIBQB)/src/glut-emu.o: \
	$(PATH_LIBQB)/include/window-surface.h $(PATH_LIBQB)/include/graphics-api.h
$(PATH_LIBQB)/src/graphics-api.o $(PATH_LIBQB)/src/renderer.o: $(PATH_LIBQB)/include/graphics-api.h

# The Vulkan device is shared by the window surface and the renderer.
$(PATH_LIBQB)/src/vulkan-context.o $(PATH_LIBQB)/src/renderer-vk.o $(PATH_LIBQB)/src/window-surface-vk.o: $(PATH_LIBQB)/include/vulkan-context.h
$(PATH_LIBQB)/src/renderer-vk.o: $(PATH_LIBQB)/include/vulkan-shaders.h

# The same goes for the Metal device
$(PATH_LIBQB)/src/metal-context.o $(PATH_LIBQB)/src/renderer-mtl.o $(PATH_LIBQB)/src/window-surface-mtl.o: $(PATH_LIBQB)/include/metal-context.h
$(PATH_LIBQB)/src/metal-context.o: $(PATH_LIBQB)/include/window-surface.h $(PATH_LIBQB)/include/graphics-api.h
$(PATH_LIBQB)/src/renderer-mtl.o: $(PATH_LIBQB)/include/metal-shaders.h

$(PATH_LIBQB)/src/%.o: $(PATH_LIBQB)/src/%.cpp
	$(CXX) -O3 $(CXXFLAGS) -Wall -Wextra $< -c -o $@

ifeq ($(OS),osx)
$(PATH_LIBQB)/src/%.o: $(PATH_LIBQB)/src/%.mm
	$(CXX) -O3 $(CXXFLAGS) -fobjc-arc -Wall -Wextra $< -c -o $@
endif

CLEAN_LIST += $(libqb-objs-y) $(libqb-objs-yy) $(libqb-objs-)
