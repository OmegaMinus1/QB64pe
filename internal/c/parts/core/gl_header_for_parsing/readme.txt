Do not replace the copies of 'gl.h' and 'glext.h' in this folder.
They are parsed by the QB64 compiler purely for constants and function definitions.
They are parsed once on each QB64 start-up.
Other copies of these files will not be parsed properly.
For all current implementations of QB64 (32 or 64 bit, Linux/Windows/MacOSX) these copies will suffice.

If a function definition or constant has been missed please feel free to update these files.

'gl.h' has OpenGL 1.1, 'glext.h' adds everything from OpenGL 1.2 to 4.6 (compatibility profile). The
functions in 'glext.h' must also exist in '../glad/include/glad/gl.h', as that is what the calls use.
New types must be added to gl2qb_type_convert$ in 'opengl_methods.bas', and only used in 'glext.h'. The
older compiler in './internal/source' reads 'gl.h' too, but it does stop on unknown types.
