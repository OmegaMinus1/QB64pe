'Commands and constants newer than OpenGL 1.1. This is only compiled, as the
'build agents have no graphics driver which could run it.
SUB _GL STATIC
    DIM program AS _UNSIGNED LONG, shader AS _UNSIGNED LONG, buffer AS _UNSIGNED LONG
    DIM source AS STRING, sourcePtr AS _OFFSET, sync AS _OFFSET, mapped AS _OFFSET

    program = _glCreateProgram
    shader = _glCreateShader(_GL_VERTEX_SHADER)
    source = "void main(){}" + CHR$(0): sourcePtr = _OFFSET(source)
    _glShaderSource shader, 1, _OFFSET(sourcePtr), 0

    'input text is a regular STRING, sizes and offsets are regular numbers
    _glBindAttribLocation program, 0, "position"
    _glUniform1f _glGetUniformLocation(program, "scale"), 1.5
    _glGenBuffers 1, _OFFSET(buffer)
    _glBindBuffer _GL_ARRAY_BUFFER, buffer
    _glBufferData _GL_ARRAY_BUFFER, LEN(source), _OFFSET(source), _GL_STATIC_DRAW
    _glVertexAttribPointer 0, 2, _GL_FLOAT, _GL_FALSE, 0, 0

    'pointer and string results
    mapped = _glMapBuffer(_GL_ARRAY_BUFFER, _GL_READ_ONLY)
    sync = _glFenceSync(_GL_SYNC_GPU_COMMANDS_COMPLETE, 0)
    _glWaitSync sync, 0, _GL_TIMEOUT_IGNORED
    source = _glGetStringi(_GL_EXTENSIONS, 0)

    'names longer than the usual 40 characters limit
    _glDrawElementsInstancedBaseVertexBaseInstance _GL_TRIANGLES, 3, _GL_UNSIGNED_INT, 0, 1, 0, 0
    _glGetProgramiv program, _GL_ATOMIC_COUNTER_BUFFER_REFERENCED_BY_TESS_EVALUATION_SHADER, _OFFSET(buffer)
END SUB
