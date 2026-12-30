/*
** Copyright (c) 2013-2018 The Khronos Group Inc.
**
** Permission is hereby granted, free of charge, to any person obtaining a
** copy of this software and/or associated documentation files (the
** "Materials"), to deal in the Materials without restriction, including
** without limitation the rights to use, copy, modify, merge, publish,
** distribute, sublicense, and/or sell copies of the Materials, and to
** permit persons to whom the Materials are furnished to do so, subject to
** the following conditions:
**
** The above copyright notice and this permission notice shall be included
** in all copies or substantial portions of the Materials.
**
** THE MATERIALS ARE PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND,
** EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF
** MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT.
** IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY
** CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT,
** TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE
** MATERIALS OR THE USE OR OTHER DEALINGS IN THE MATERIALS.
*/

// OpenGL 1.2 - 4.6 commands and constants which are not part of gl.h.
//
// Like gl.h this file is never compiled. QB64-PE parses it at start-up to create
// the _gl commands and _GL_ constants, so see readme.txt before changing it.

// OpenGL 1.0
#define GL_VERSION_1_0 1


// OpenGL 1.2
#define GL_VERSION_1_2 1
#define GL_UNSIGNED_BYTE_3_3_2 0x8032
#define GL_UNSIGNED_SHORT_4_4_4_4 0x8033
#define GL_UNSIGNED_SHORT_5_5_5_1 0x8034
#define GL_UNSIGNED_INT_8_8_8_8 0x8035
#define GL_UNSIGNED_INT_10_10_10_2 0x8036
#define GL_TEXTURE_BINDING_3D 0x806A
#define GL_PACK_SKIP_IMAGES 0x806B
#define GL_PACK_IMAGE_HEIGHT 0x806C
#define GL_UNPACK_SKIP_IMAGES 0x806D
#define GL_UNPACK_IMAGE_HEIGHT 0x806E
#define GL_TEXTURE_3D 0x806F
#define GL_PROXY_TEXTURE_3D 0x8070
#define GL_TEXTURE_DEPTH 0x8071
#define GL_TEXTURE_WRAP_R 0x8072
#define GL_MAX_3D_TEXTURE_SIZE 0x8073
#define GL_UNSIGNED_BYTE_2_3_3_REV 0x8362
#define GL_UNSIGNED_SHORT_5_6_5 0x8363
#define GL_UNSIGNED_SHORT_5_6_5_REV 0x8364
#define GL_UNSIGNED_SHORT_4_4_4_4_REV 0x8365
#define GL_UNSIGNED_SHORT_1_5_5_5_REV 0x8366
#define GL_UNSIGNED_INT_8_8_8_8_REV 0x8367
#define GL_UNSIGNED_INT_2_10_10_10_REV 0x8368
#define GL_BGR 0x80E0
#define GL_BGRA 0x80E1
#define GL_MAX_ELEMENTS_VERTICES 0x80E8
#define GL_MAX_ELEMENTS_INDICES 0x80E9
#define GL_CLAMP_TO_EDGE 0x812F
#define GL_TEXTURE_MIN_LOD 0x813A
#define GL_TEXTURE_MAX_LOD 0x813B
#define GL_TEXTURE_BASE_LEVEL 0x813C
#define GL_TEXTURE_MAX_LEVEL 0x813D
#define GL_SMOOTH_POINT_SIZE_RANGE 0x0B12
#define GL_SMOOTH_POINT_SIZE_GRANULARITY 0x0B13
#define GL_SMOOTH_LINE_WIDTH_RANGE 0x0B22
#define GL_SMOOTH_LINE_WIDTH_GRANULARITY 0x0B23
#define GL_ALIASED_LINE_WIDTH_RANGE 0x846E
#define GL_RESCALE_NORMAL 0x803A
#define GL_LIGHT_MODEL_COLOR_CONTROL 0x81F8
#define GL_SINGLE_COLOR 0x81F9
#define GL_SEPARATE_SPECULAR_COLOR 0x81FA
#define GL_ALIASED_POINT_SIZE_RANGE 0x846D

WINGDIAPI void APIENTRY glCopyTexSubImage3D(GLenum target,GLint level,GLint xoffset,GLint yoffset,GLint zoffset,GLint x,GLint y,GLsizei width,GLsizei height);
WINGDIAPI void APIENTRY glDrawRangeElements(GLenum mode,GLuint start,GLuint end,GLsizei count,GLenum type,const GLvoid *indices);
WINGDIAPI void APIENTRY glTexImage3D(GLenum target,GLint level,GLint internalformat,GLsizei width,GLsizei height,GLsizei depth,GLint border,GLenum format,GLenum type,const GLvoid *pixels);
WINGDIAPI void APIENTRY glTexSubImage3D(GLenum target,GLint level,GLint xoffset,GLint yoffset,GLint zoffset,GLsizei width,GLsizei height,GLsizei depth,GLenum format,GLenum type,const GLvoid *pixels);

// OpenGL 1.3
#define GL_TEXTURE0 0x84C0
#define GL_TEXTURE1 0x84C1
#define GL_TEXTURE2 0x84C2
#define GL_TEXTURE3 0x84C3
#define GL_TEXTURE4 0x84C4
#define GL_TEXTURE5 0x84C5
#define GL_TEXTURE6 0x84C6
#define GL_TEXTURE7 0x84C7
#define GL_TEXTURE8 0x84C8
#define GL_TEXTURE9 0x84C9
#define GL_TEXTURE10 0x84CA
#define GL_TEXTURE11 0x84CB
#define GL_TEXTURE12 0x84CC
#define GL_TEXTURE13 0x84CD
#define GL_TEXTURE14 0x84CE
#define GL_TEXTURE15 0x84CF
#define GL_TEXTURE16 0x84D0
#define GL_TEXTURE17 0x84D1
#define GL_TEXTURE18 0x84D2
#define GL_TEXTURE19 0x84D3
#define GL_TEXTURE20 0x84D4
#define GL_TEXTURE21 0x84D5
#define GL_TEXTURE22 0x84D6
#define GL_TEXTURE23 0x84D7
#define GL_TEXTURE24 0x84D8
#define GL_TEXTURE25 0x84D9
#define GL_TEXTURE26 0x84DA
#define GL_TEXTURE27 0x84DB
#define GL_TEXTURE28 0x84DC
#define GL_TEXTURE29 0x84DD
#define GL_TEXTURE30 0x84DE
#define GL_TEXTURE31 0x84DF
#define GL_ACTIVE_TEXTURE 0x84E0
#define GL_SAMPLE_ALPHA_TO_COVERAGE 0x809E
#define GL_SAMPLE_ALPHA_TO_ONE 0x809F
#define GL_SAMPLE_COVERAGE 0x80A0
#define GL_SAMPLE_BUFFERS 0x80A8
#define GL_SAMPLES 0x80A9
#define GL_SAMPLE_COVERAGE_VALUE 0x80AA
#define GL_SAMPLE_COVERAGE_INVERT 0x80AB
#define GL_TEXTURE_CUBE_MAP 0x8513
#define GL_TEXTURE_BINDING_CUBE_MAP 0x8514
#define GL_TEXTURE_CUBE_MAP_POSITIVE_X 0x8515
#define GL_TEXTURE_CUBE_MAP_NEGATIVE_X 0x8516
#define GL_TEXTURE_CUBE_MAP_POSITIVE_Y 0x8517
#define GL_TEXTURE_CUBE_MAP_NEGATIVE_Y 0x8518
#define GL_TEXTURE_CUBE_MAP_POSITIVE_Z 0x8519
#define GL_TEXTURE_CUBE_MAP_NEGATIVE_Z 0x851A
#define GL_PROXY_TEXTURE_CUBE_MAP 0x851B
#define GL_MAX_CUBE_MAP_TEXTURE_SIZE 0x851C
#define GL_COMPRESSED_RGB 0x84ED
#define GL_COMPRESSED_RGBA 0x84EE
#define GL_TEXTURE_COMPRESSION_HINT 0x84EF
#define GL_TEXTURE_COMPRESSED_IMAGE_SIZE 0x86A0
#define GL_TEXTURE_COMPRESSED 0x86A1
#define GL_NUM_COMPRESSED_TEXTURE_FORMATS 0x86A2
#define GL_COMPRESSED_TEXTURE_FORMATS 0x86A3
#define GL_CLAMP_TO_BORDER 0x812D
#define GL_CLIENT_ACTIVE_TEXTURE 0x84E1
#define GL_MAX_TEXTURE_UNITS 0x84E2
#define GL_TRANSPOSE_MODELVIEW_MATRIX 0x84E3
#define GL_TRANSPOSE_PROJECTION_MATRIX 0x84E4
#define GL_TRANSPOSE_TEXTURE_MATRIX 0x84E5
#define GL_TRANSPOSE_COLOR_MATRIX 0x84E6
#define GL_MULTISAMPLE_BIT 0x20000000
#define GL_NORMAL_MAP 0x8511
#define GL_REFLECTION_MAP 0x8512
#define GL_COMPRESSED_ALPHA 0x84E9
#define GL_COMPRESSED_LUMINANCE 0x84EA
#define GL_COMPRESSED_LUMINANCE_ALPHA 0x84EB
#define GL_COMPRESSED_INTENSITY 0x84EC
#define GL_COMBINE 0x8570
#define GL_COMBINE_RGB 0x8571
#define GL_COMBINE_ALPHA 0x8572
#define GL_SOURCE0_RGB 0x8580
#define GL_SOURCE1_RGB 0x8581
#define GL_SOURCE2_RGB 0x8582
#define GL_SOURCE0_ALPHA 0x8588
#define GL_SOURCE1_ALPHA 0x8589
#define GL_SOURCE2_ALPHA 0x858A
#define GL_OPERAND0_RGB 0x8590
#define GL_OPERAND1_RGB 0x8591
#define GL_OPERAND2_RGB 0x8592
#define GL_OPERAND0_ALPHA 0x8598
#define GL_OPERAND1_ALPHA 0x8599
#define GL_OPERAND2_ALPHA 0x859A
#define GL_RGB_SCALE 0x8573
#define GL_ADD_SIGNED 0x8574
#define GL_INTERPOLATE 0x8575
#define GL_SUBTRACT 0x84E7
#define GL_CONSTANT 0x8576
#define GL_PRIMARY_COLOR 0x8577
#define GL_PREVIOUS 0x8578
#define GL_DOT3_RGB 0x86AE
#define GL_DOT3_RGBA 0x86AF

WINGDIAPI void APIENTRY glActiveTexture(GLenum texture);
WINGDIAPI void APIENTRY glClientActiveTexture(GLenum texture);
WINGDIAPI void APIENTRY glCompressedTexImage1D(GLenum target,GLint level,GLenum internalformat,GLsizei width,GLint border,GLsizei imageSize,const GLvoid *data);
WINGDIAPI void APIENTRY glCompressedTexImage2D(GLenum target,GLint level,GLenum internalformat,GLsizei width,GLsizei height,GLint border,GLsizei imageSize,const GLvoid *data);
WINGDIAPI void APIENTRY glCompressedTexImage3D(GLenum target,GLint level,GLenum internalformat,GLsizei width,GLsizei height,GLsizei depth,GLint border,GLsizei imageSize,const GLvoid *data);
WINGDIAPI void APIENTRY glCompressedTexSubImage1D(GLenum target,GLint level,GLint xoffset,GLsizei width,GLenum format,GLsizei imageSize,const GLvoid *data);
WINGDIAPI void APIENTRY glCompressedTexSubImage2D(GLenum target,GLint level,GLint xoffset,GLint yoffset,GLsizei width,GLsizei height,GLenum format,GLsizei imageSize,const GLvoid *data);
WINGDIAPI void APIENTRY glCompressedTexSubImage3D(GLenum target,GLint level,GLint xoffset,GLint yoffset,GLint zoffset,GLsizei width,GLsizei height,GLsizei depth,GLenum format,GLsizei imageSize,const GLvoid *data);
WINGDIAPI void APIENTRY glGetCompressedTexImage(GLenum target,GLint level,GLvoid *img);
WINGDIAPI void APIENTRY glLoadTransposeMatrixd(const GLdouble *m);
WINGDIAPI void APIENTRY glLoadTransposeMatrixf(const GLfloat *m);
WINGDIAPI void APIENTRY glMultTransposeMatrixd(const GLdouble *m);
WINGDIAPI void APIENTRY glMultTransposeMatrixf(const GLfloat *m);
WINGDIAPI void APIENTRY glMultiTexCoord1d(GLenum target,GLdouble s);
WINGDIAPI void APIENTRY glMultiTexCoord1dv(GLenum target,const GLdouble *v);
WINGDIAPI void APIENTRY glMultiTexCoord1f(GLenum target,GLfloat s);
WINGDIAPI void APIENTRY glMultiTexCoord1fv(GLenum target,const GLfloat *v);
WINGDIAPI void APIENTRY glMultiTexCoord1i(GLenum target,GLint s);
WINGDIAPI void APIENTRY glMultiTexCoord1iv(GLenum target,const GLint *v);
WINGDIAPI void APIENTRY glMultiTexCoord1s(GLenum target,GLshort s);
WINGDIAPI void APIENTRY glMultiTexCoord1sv(GLenum target,const GLshort *v);
WINGDIAPI void APIENTRY glMultiTexCoord2d(GLenum target,GLdouble s,GLdouble t);
WINGDIAPI void APIENTRY glMultiTexCoord2dv(GLenum target,const GLdouble *v);
WINGDIAPI void APIENTRY glMultiTexCoord2f(GLenum target,GLfloat s,GLfloat t);
WINGDIAPI void APIENTRY glMultiTexCoord2fv(GLenum target,const GLfloat *v);
WINGDIAPI void APIENTRY glMultiTexCoord2i(GLenum target,GLint s,GLint t);
WINGDIAPI void APIENTRY glMultiTexCoord2iv(GLenum target,const GLint *v);
WINGDIAPI void APIENTRY glMultiTexCoord2s(GLenum target,GLshort s,GLshort t);
WINGDIAPI void APIENTRY glMultiTexCoord2sv(GLenum target,const GLshort *v);
WINGDIAPI void APIENTRY glMultiTexCoord3d(GLenum target,GLdouble s,GLdouble t,GLdouble r);
WINGDIAPI void APIENTRY glMultiTexCoord3dv(GLenum target,const GLdouble *v);
WINGDIAPI void APIENTRY glMultiTexCoord3f(GLenum target,GLfloat s,GLfloat t,GLfloat r);
WINGDIAPI void APIENTRY glMultiTexCoord3fv(GLenum target,const GLfloat *v);
WINGDIAPI void APIENTRY glMultiTexCoord3i(GLenum target,GLint s,GLint t,GLint r);
WINGDIAPI void APIENTRY glMultiTexCoord3iv(GLenum target,const GLint *v);
WINGDIAPI void APIENTRY glMultiTexCoord3s(GLenum target,GLshort s,GLshort t,GLshort r);
WINGDIAPI void APIENTRY glMultiTexCoord3sv(GLenum target,const GLshort *v);
WINGDIAPI void APIENTRY glMultiTexCoord4d(GLenum target,GLdouble s,GLdouble t,GLdouble r,GLdouble q);
WINGDIAPI void APIENTRY glMultiTexCoord4dv(GLenum target,const GLdouble *v);
WINGDIAPI void APIENTRY glMultiTexCoord4f(GLenum target,GLfloat s,GLfloat t,GLfloat r,GLfloat q);
WINGDIAPI void APIENTRY glMultiTexCoord4fv(GLenum target,const GLfloat *v);
WINGDIAPI void APIENTRY glMultiTexCoord4i(GLenum target,GLint s,GLint t,GLint r,GLint q);
WINGDIAPI void APIENTRY glMultiTexCoord4iv(GLenum target,const GLint *v);
WINGDIAPI void APIENTRY glMultiTexCoord4s(GLenum target,GLshort s,GLshort t,GLshort r,GLshort q);
WINGDIAPI void APIENTRY glMultiTexCoord4sv(GLenum target,const GLshort *v);
WINGDIAPI void APIENTRY glSampleCoverage(GLfloat value,GLboolean invert);

// OpenGL 1.4
#define GL_VERSION_1_4 1
#define GL_BLEND_DST_RGB 0x80C8
#define GL_BLEND_SRC_RGB 0x80C9
#define GL_BLEND_DST_ALPHA 0x80CA
#define GL_BLEND_SRC_ALPHA 0x80CB
#define GL_POINT_FADE_THRESHOLD_SIZE 0x8128
#define GL_DEPTH_COMPONENT16 0x81A5
#define GL_DEPTH_COMPONENT24 0x81A6
#define GL_DEPTH_COMPONENT32 0x81A7
#define GL_MIRRORED_REPEAT 0x8370
#define GL_MAX_TEXTURE_LOD_BIAS 0x84FD
#define GL_TEXTURE_LOD_BIAS 0x8501
#define GL_INCR_WRAP 0x8507
#define GL_DECR_WRAP 0x8508
#define GL_TEXTURE_DEPTH_SIZE 0x884A
#define GL_TEXTURE_COMPARE_MODE 0x884C
#define GL_TEXTURE_COMPARE_FUNC 0x884D
#define GL_POINT_SIZE_MIN 0x8126
#define GL_POINT_SIZE_MAX 0x8127
#define GL_POINT_DISTANCE_ATTENUATION 0x8129
#define GL_GENERATE_MIPMAP 0x8191
#define GL_GENERATE_MIPMAP_HINT 0x8192
#define GL_FOG_COORDINATE_SOURCE 0x8450
#define GL_FOG_COORDINATE 0x8451
#define GL_FRAGMENT_DEPTH 0x8452
#define GL_CURRENT_FOG_COORDINATE 0x8453
#define GL_FOG_COORDINATE_ARRAY_TYPE 0x8454
#define GL_FOG_COORDINATE_ARRAY_STRIDE 0x8455
#define GL_FOG_COORDINATE_ARRAY_POINTER 0x8456
#define GL_FOG_COORDINATE_ARRAY 0x8457
#define GL_COLOR_SUM 0x8458
#define GL_CURRENT_SECONDARY_COLOR 0x8459
#define GL_SECONDARY_COLOR_ARRAY_SIZE 0x845A
#define GL_SECONDARY_COLOR_ARRAY_TYPE 0x845B
#define GL_SECONDARY_COLOR_ARRAY_STRIDE 0x845C
#define GL_SECONDARY_COLOR_ARRAY_POINTER 0x845D
#define GL_SECONDARY_COLOR_ARRAY 0x845E
#define GL_TEXTURE_FILTER_CONTROL 0x8500
#define GL_DEPTH_TEXTURE_MODE 0x884B
#define GL_COMPARE_R_TO_TEXTURE 0x884E
#define GL_BLEND_COLOR 0x8005
#define GL_BLEND_EQUATION 0x8009
#define GL_CONSTANT_COLOR 0x8001
#define GL_ONE_MINUS_CONSTANT_COLOR 0x8002
#define GL_CONSTANT_ALPHA 0x8003
#define GL_ONE_MINUS_CONSTANT_ALPHA 0x8004
#define GL_FUNC_ADD 0x8006
#define GL_FUNC_REVERSE_SUBTRACT 0x800B
#define GL_FUNC_SUBTRACT 0x800A
#define GL_MIN 0x8007
#define GL_MAX 0x8008

WINGDIAPI void APIENTRY glBlendColor(GLfloat red,GLfloat green,GLfloat blue,GLfloat alpha);
WINGDIAPI void APIENTRY glBlendEquation(GLenum mode);
WINGDIAPI void APIENTRY glBlendFuncSeparate(GLenum sfactorRGB,GLenum dfactorRGB,GLenum sfactorAlpha,GLenum dfactorAlpha);
WINGDIAPI void APIENTRY glFogCoordPointer(GLenum type,GLsizei stride,const GLvoid *pointer);
WINGDIAPI void APIENTRY glFogCoordd(GLdouble coord);
WINGDIAPI void APIENTRY glFogCoorddv(const GLdouble *coord);
WINGDIAPI void APIENTRY glFogCoordf(GLfloat coord);
WINGDIAPI void APIENTRY glFogCoordfv(const GLfloat *coord);
WINGDIAPI void APIENTRY glMultiDrawArrays(GLenum mode,const GLint *first,const GLsizei *count,GLsizei drawcount);
WINGDIAPI void APIENTRY glMultiDrawElements(GLenum mode,const GLsizei *count,GLenum type,const GLvoid **indices,GLsizei drawcount);
WINGDIAPI void APIENTRY glPointParameterf(GLenum pname,GLfloat param);
WINGDIAPI void APIENTRY glPointParameterfv(GLenum pname,const GLfloat *params);
WINGDIAPI void APIENTRY glPointParameteri(GLenum pname,GLint param);
WINGDIAPI void APIENTRY glPointParameteriv(GLenum pname,const GLint *params);
WINGDIAPI void APIENTRY glSecondaryColor3b(GLbyte red,GLbyte green,GLbyte blue);
WINGDIAPI void APIENTRY glSecondaryColor3bv(const GLbyte *v);
WINGDIAPI void APIENTRY glSecondaryColor3d(GLdouble red,GLdouble green,GLdouble blue);
WINGDIAPI void APIENTRY glSecondaryColor3dv(const GLdouble *v);
WINGDIAPI void APIENTRY glSecondaryColor3f(GLfloat red,GLfloat green,GLfloat blue);
WINGDIAPI void APIENTRY glSecondaryColor3fv(const GLfloat *v);
WINGDIAPI void APIENTRY glSecondaryColor3i(GLint red,GLint green,GLint blue);
WINGDIAPI void APIENTRY glSecondaryColor3iv(const GLint *v);
WINGDIAPI void APIENTRY glSecondaryColor3s(GLshort red,GLshort green,GLshort blue);
WINGDIAPI void APIENTRY glSecondaryColor3sv(const GLshort *v);
WINGDIAPI void APIENTRY glSecondaryColor3ub(GLubyte red,GLubyte green,GLubyte blue);
WINGDIAPI void APIENTRY glSecondaryColor3ubv(const GLubyte *v);
WINGDIAPI void APIENTRY glSecondaryColor3ui(GLuint red,GLuint green,GLuint blue);
WINGDIAPI void APIENTRY glSecondaryColor3uiv(const GLuint *v);
WINGDIAPI void APIENTRY glSecondaryColor3us(GLushort red,GLushort green,GLushort blue);
WINGDIAPI void APIENTRY glSecondaryColor3usv(const GLushort *v);
WINGDIAPI void APIENTRY glSecondaryColorPointer(GLint size,GLenum type,GLsizei stride,const GLvoid *pointer);
WINGDIAPI void APIENTRY glWindowPos2d(GLdouble x,GLdouble y);
WINGDIAPI void APIENTRY glWindowPos2dv(const GLdouble *v);
WINGDIAPI void APIENTRY glWindowPos2f(GLfloat x,GLfloat y);
WINGDIAPI void APIENTRY glWindowPos2fv(const GLfloat *v);
WINGDIAPI void APIENTRY glWindowPos2i(GLint x,GLint y);
WINGDIAPI void APIENTRY glWindowPos2iv(const GLint *v);
WINGDIAPI void APIENTRY glWindowPos2s(GLshort x,GLshort y);
WINGDIAPI void APIENTRY glWindowPos2sv(const GLshort *v);
WINGDIAPI void APIENTRY glWindowPos3d(GLdouble x,GLdouble y,GLdouble z);
WINGDIAPI void APIENTRY glWindowPos3dv(const GLdouble *v);
WINGDIAPI void APIENTRY glWindowPos3f(GLfloat x,GLfloat y,GLfloat z);
WINGDIAPI void APIENTRY glWindowPos3fv(const GLfloat *v);
WINGDIAPI void APIENTRY glWindowPos3i(GLint x,GLint y,GLint z);
WINGDIAPI void APIENTRY glWindowPos3iv(const GLint *v);
WINGDIAPI void APIENTRY glWindowPos3s(GLshort x,GLshort y,GLshort z);
WINGDIAPI void APIENTRY glWindowPos3sv(const GLshort *v);

// OpenGL 1.5
#define GL_VERSION_1_5 1
#define GL_BUFFER_SIZE 0x8764
#define GL_BUFFER_USAGE 0x8765
#define GL_QUERY_COUNTER_BITS 0x8864
#define GL_CURRENT_QUERY 0x8865
#define GL_QUERY_RESULT 0x8866
#define GL_QUERY_RESULT_AVAILABLE 0x8867
#define GL_ARRAY_BUFFER 0x8892
#define GL_ELEMENT_ARRAY_BUFFER 0x8893
#define GL_ARRAY_BUFFER_BINDING 0x8894
#define GL_ELEMENT_ARRAY_BUFFER_BINDING 0x8895
#define GL_VERTEX_ATTRIB_ARRAY_BUFFER_BINDING 0x889F
#define GL_READ_ONLY 0x88B8
#define GL_WRITE_ONLY 0x88B9
#define GL_READ_WRITE 0x88BA
#define GL_BUFFER_ACCESS 0x88BB
#define GL_BUFFER_MAPPED 0x88BC
#define GL_BUFFER_MAP_POINTER 0x88BD
#define GL_STREAM_DRAW 0x88E0
#define GL_STREAM_READ 0x88E1
#define GL_STREAM_COPY 0x88E2
#define GL_STATIC_DRAW 0x88E4
#define GL_STATIC_READ 0x88E5
#define GL_STATIC_COPY 0x88E6
#define GL_DYNAMIC_DRAW 0x88E8
#define GL_DYNAMIC_READ 0x88E9
#define GL_DYNAMIC_COPY 0x88EA
#define GL_SAMPLES_PASSED 0x8914
#define GL_SRC1_ALPHA 0x8589
#define GL_VERTEX_ARRAY_BUFFER_BINDING 0x8896
#define GL_NORMAL_ARRAY_BUFFER_BINDING 0x8897
#define GL_COLOR_ARRAY_BUFFER_BINDING 0x8898
#define GL_INDEX_ARRAY_BUFFER_BINDING 0x8899
#define GL_TEXTURE_COORD_ARRAY_BUFFER_BINDING 0x889A
#define GL_EDGE_FLAG_ARRAY_BUFFER_BINDING 0x889B
#define GL_SECONDARY_COLOR_ARRAY_BUFFER_BINDING 0x889C
#define GL_FOG_COORDINATE_ARRAY_BUFFER_BINDING 0x889D
#define GL_WEIGHT_ARRAY_BUFFER_BINDING 0x889E
#define GL_FOG_COORD_SRC 0x8450
#define GL_FOG_COORD 0x8451
#define GL_CURRENT_FOG_COORD 0x8453
#define GL_FOG_COORD_ARRAY_TYPE 0x8454
#define GL_FOG_COORD_ARRAY_STRIDE 0x8455
#define GL_FOG_COORD_ARRAY_POINTER 0x8456
#define GL_FOG_COORD_ARRAY 0x8457
#define GL_FOG_COORD_ARRAY_BUFFER_BINDING 0x889D
#define GL_SRC0_RGB 0x8580
#define GL_SRC1_RGB 0x8581
#define GL_SRC2_RGB 0x8582
#define GL_SRC0_ALPHA 0x8588
#define GL_SRC2_ALPHA 0x858A

WINGDIAPI GLboolean APIENTRY glIsBuffer(GLuint buffer);
WINGDIAPI GLboolean APIENTRY glIsQuery(GLuint id);
WINGDIAPI GLboolean APIENTRY glUnmapBuffer(GLenum target);
WINGDIAPI GLvoid *APIENTRY glMapBuffer(GLenum target,GLenum access);
WINGDIAPI void APIENTRY glBeginQuery(GLenum target,GLuint id);
WINGDIAPI void APIENTRY glBindBuffer(GLenum target,GLuint buffer);
WINGDIAPI void APIENTRY glBufferData(GLenum target,GLsizeiptr size,const GLvoid *data,GLenum usage);
WINGDIAPI void APIENTRY glBufferSubData(GLenum target,GLintptr offset,GLsizeiptr size,const GLvoid *data);
WINGDIAPI void APIENTRY glDeleteBuffers(GLsizei n,const GLuint *buffers);
WINGDIAPI void APIENTRY glDeleteQueries(GLsizei n,const GLuint *ids);
WINGDIAPI void APIENTRY glEndQuery(GLenum target);
WINGDIAPI void APIENTRY glGenBuffers(GLsizei n,GLuint *buffers);
WINGDIAPI void APIENTRY glGenQueries(GLsizei n,GLuint *ids);
WINGDIAPI void APIENTRY glGetBufferParameteriv(GLenum target,GLenum pname,GLint *params);
WINGDIAPI void APIENTRY glGetBufferPointerv(GLenum target,GLenum pname,GLvoid **params);
WINGDIAPI void APIENTRY glGetBufferSubData(GLenum target,GLintptr offset,GLsizeiptr size,GLvoid *data);
WINGDIAPI void APIENTRY glGetQueryObjectiv(GLuint id,GLenum pname,GLint *params);
WINGDIAPI void APIENTRY glGetQueryObjectuiv(GLuint id,GLenum pname,GLuint *params);
WINGDIAPI void APIENTRY glGetQueryiv(GLenum target,GLenum pname,GLint *params);

// OpenGL 2.0
#define GL_VERSION_2_0 1
#define GL_BLEND_EQUATION_RGB 0x8009
#define GL_VERTEX_ATTRIB_ARRAY_ENABLED 0x8622
#define GL_VERTEX_ATTRIB_ARRAY_SIZE 0x8623
#define GL_VERTEX_ATTRIB_ARRAY_STRIDE 0x8624
#define GL_VERTEX_ATTRIB_ARRAY_TYPE 0x8625
#define GL_CURRENT_VERTEX_ATTRIB 0x8626
#define GL_VERTEX_PROGRAM_POINT_SIZE 0x8642
#define GL_VERTEX_ATTRIB_ARRAY_POINTER 0x8645
#define GL_STENCIL_BACK_FUNC 0x8800
#define GL_STENCIL_BACK_FAIL 0x8801
#define GL_STENCIL_BACK_PASS_DEPTH_FAIL 0x8802
#define GL_STENCIL_BACK_PASS_DEPTH_PASS 0x8803
#define GL_MAX_DRAW_BUFFERS 0x8824
#define GL_DRAW_BUFFER0 0x8825
#define GL_DRAW_BUFFER1 0x8826
#define GL_DRAW_BUFFER2 0x8827
#define GL_DRAW_BUFFER3 0x8828
#define GL_DRAW_BUFFER4 0x8829
#define GL_DRAW_BUFFER5 0x882A
#define GL_DRAW_BUFFER6 0x882B
#define GL_DRAW_BUFFER7 0x882C
#define GL_DRAW_BUFFER8 0x882D
#define GL_DRAW_BUFFER9 0x882E
#define GL_DRAW_BUFFER10 0x882F
#define GL_DRAW_BUFFER11 0x8830
#define GL_DRAW_BUFFER12 0x8831
#define GL_DRAW_BUFFER13 0x8832
#define GL_DRAW_BUFFER14 0x8833
#define GL_DRAW_BUFFER15 0x8834
#define GL_BLEND_EQUATION_ALPHA 0x883D
#define GL_MAX_VERTEX_ATTRIBS 0x8869
#define GL_VERTEX_ATTRIB_ARRAY_NORMALIZED 0x886A
#define GL_MAX_TEXTURE_IMAGE_UNITS 0x8872
#define GL_FRAGMENT_SHADER 0x8B30
#define GL_VERTEX_SHADER 0x8B31
#define GL_MAX_FRAGMENT_UNIFORM_COMPONENTS 0x8B49
#define GL_MAX_VERTEX_UNIFORM_COMPONENTS 0x8B4A
#define GL_MAX_VARYING_FLOATS 0x8B4B
#define GL_MAX_VERTEX_TEXTURE_IMAGE_UNITS 0x8B4C
#define GL_MAX_COMBINED_TEXTURE_IMAGE_UNITS 0x8B4D
#define GL_SHADER_TYPE 0x8B4F
#define GL_FLOAT_VEC2 0x8B50
#define GL_FLOAT_VEC3 0x8B51
#define GL_FLOAT_VEC4 0x8B52
#define GL_INT_VEC2 0x8B53
#define GL_INT_VEC3 0x8B54
#define GL_INT_VEC4 0x8B55
#define GL_BOOL 0x8B56
#define GL_BOOL_VEC2 0x8B57
#define GL_BOOL_VEC3 0x8B58
#define GL_BOOL_VEC4 0x8B59
#define GL_FLOAT_MAT2 0x8B5A
#define GL_FLOAT_MAT3 0x8B5B
#define GL_FLOAT_MAT4 0x8B5C
#define GL_SAMPLER_1D 0x8B5D
#define GL_SAMPLER_2D 0x8B5E
#define GL_SAMPLER_3D 0x8B5F
#define GL_SAMPLER_CUBE 0x8B60
#define GL_SAMPLER_1D_SHADOW 0x8B61
#define GL_SAMPLER_2D_SHADOW 0x8B62
#define GL_DELETE_STATUS 0x8B80
#define GL_COMPILE_STATUS 0x8B81
#define GL_LINK_STATUS 0x8B82
#define GL_VALIDATE_STATUS 0x8B83
#define GL_INFO_LOG_LENGTH 0x8B84
#define GL_ATTACHED_SHADERS 0x8B85
#define GL_ACTIVE_UNIFORMS 0x8B86
#define GL_ACTIVE_UNIFORM_MAX_LENGTH 0x8B87
#define GL_SHADER_SOURCE_LENGTH 0x8B88
#define GL_ACTIVE_ATTRIBUTES 0x8B89
#define GL_ACTIVE_ATTRIBUTE_MAX_LENGTH 0x8B8A
#define GL_FRAGMENT_SHADER_DERIVATIVE_HINT 0x8B8B
#define GL_SHADING_LANGUAGE_VERSION 0x8B8C
#define GL_CURRENT_PROGRAM 0x8B8D
#define GL_POINT_SPRITE_COORD_ORIGIN 0x8CA0
#define GL_LOWER_LEFT 0x8CA1
#define GL_UPPER_LEFT 0x8CA2
#define GL_STENCIL_BACK_REF 0x8CA3
#define GL_STENCIL_BACK_VALUE_MASK 0x8CA4
#define GL_STENCIL_BACK_WRITEMASK 0x8CA5
#define GL_VERTEX_PROGRAM_TWO_SIDE 0x8643
#define GL_POINT_SPRITE 0x8861
#define GL_COORD_REPLACE 0x8862
#define GL_MAX_TEXTURE_COORDS 0x8871

WINGDIAPI GLboolean APIENTRY glIsProgram(GLuint program);
WINGDIAPI GLboolean APIENTRY glIsShader(GLuint shader);
WINGDIAPI GLint APIENTRY glGetAttribLocation(GLuint program,const GLchar *name);
WINGDIAPI GLint APIENTRY glGetUniformLocation(GLuint program,const GLchar *name);
WINGDIAPI GLuint APIENTRY glCreateProgram(void);
WINGDIAPI GLuint APIENTRY glCreateShader(GLenum type);
WINGDIAPI void APIENTRY glAttachShader(GLuint program,GLuint shader);
WINGDIAPI void APIENTRY glBindAttribLocation(GLuint program,GLuint index,const GLchar *name);
WINGDIAPI void APIENTRY glBlendEquationSeparate(GLenum modeRGB,GLenum modeAlpha);
WINGDIAPI void APIENTRY glCompileShader(GLuint shader);
WINGDIAPI void APIENTRY glDeleteProgram(GLuint program);
WINGDIAPI void APIENTRY glDeleteShader(GLuint shader);
WINGDIAPI void APIENTRY glDetachShader(GLuint program,GLuint shader);
WINGDIAPI void APIENTRY glDisableVertexAttribArray(GLuint index);
WINGDIAPI void APIENTRY glDrawBuffers(GLsizei n,const GLenum *bufs);
WINGDIAPI void APIENTRY glEnableVertexAttribArray(GLuint index);
WINGDIAPI void APIENTRY glGetActiveAttrib(GLuint program,GLuint index,GLsizei bufSize,GLsizei *length,GLint *size,GLenum *type,GLchar *name);
WINGDIAPI void APIENTRY glGetActiveUniform(GLuint program,GLuint index,GLsizei bufSize,GLsizei *length,GLint *size,GLenum *type,GLchar *name);
WINGDIAPI void APIENTRY glGetAttachedShaders(GLuint program,GLsizei maxCount,GLsizei *count,GLuint *shaders);
WINGDIAPI void APIENTRY glGetProgramInfoLog(GLuint program,GLsizei bufSize,GLsizei *length,GLchar *infoLog);
WINGDIAPI void APIENTRY glGetProgramiv(GLuint program,GLenum pname,GLint *params);
WINGDIAPI void APIENTRY glGetShaderInfoLog(GLuint shader,GLsizei bufSize,GLsizei *length,GLchar *infoLog);
WINGDIAPI void APIENTRY glGetShaderSource(GLuint shader,GLsizei bufSize,GLsizei *length,GLchar *source);
WINGDIAPI void APIENTRY glGetShaderiv(GLuint shader,GLenum pname,GLint *params);
WINGDIAPI void APIENTRY glGetUniformfv(GLuint program,GLint location,GLfloat *params);
WINGDIAPI void APIENTRY glGetUniformiv(GLuint program,GLint location,GLint *params);
WINGDIAPI void APIENTRY glGetVertexAttribPointerv(GLuint index,GLenum pname,GLvoid **pointer);
WINGDIAPI void APIENTRY glGetVertexAttribdv(GLuint index,GLenum pname,GLdouble *params);
WINGDIAPI void APIENTRY glGetVertexAttribfv(GLuint index,GLenum pname,GLfloat *params);
WINGDIAPI void APIENTRY glGetVertexAttribiv(GLuint index,GLenum pname,GLint *params);
WINGDIAPI void APIENTRY glLinkProgram(GLuint program);
WINGDIAPI void APIENTRY glShaderSource(GLuint shader,GLsizei count,const GLchar **string,const GLint *length);
WINGDIAPI void APIENTRY glStencilFuncSeparate(GLenum face,GLenum func,GLint ref,GLuint mask);
WINGDIAPI void APIENTRY glStencilMaskSeparate(GLenum face,GLuint mask);
WINGDIAPI void APIENTRY glStencilOpSeparate(GLenum face,GLenum sfail,GLenum dpfail,GLenum dppass);
WINGDIAPI void APIENTRY glUniform1f(GLint location,GLfloat v0);
WINGDIAPI void APIENTRY glUniform1fv(GLint location,GLsizei count,const GLfloat *value);
WINGDIAPI void APIENTRY glUniform1i(GLint location,GLint v0);
WINGDIAPI void APIENTRY glUniform1iv(GLint location,GLsizei count,const GLint *value);
WINGDIAPI void APIENTRY glUniform2f(GLint location,GLfloat v0,GLfloat v1);
WINGDIAPI void APIENTRY glUniform2fv(GLint location,GLsizei count,const GLfloat *value);
WINGDIAPI void APIENTRY glUniform2i(GLint location,GLint v0,GLint v1);
WINGDIAPI void APIENTRY glUniform2iv(GLint location,GLsizei count,const GLint *value);
WINGDIAPI void APIENTRY glUniform3f(GLint location,GLfloat v0,GLfloat v1,GLfloat v2);
WINGDIAPI void APIENTRY glUniform3fv(GLint location,GLsizei count,const GLfloat *value);
WINGDIAPI void APIENTRY glUniform3i(GLint location,GLint v0,GLint v1,GLint v2);
WINGDIAPI void APIENTRY glUniform3iv(GLint location,GLsizei count,const GLint *value);
WINGDIAPI void APIENTRY glUniform4f(GLint location,GLfloat v0,GLfloat v1,GLfloat v2,GLfloat v3);
WINGDIAPI void APIENTRY glUniform4fv(GLint location,GLsizei count,const GLfloat *value);
WINGDIAPI void APIENTRY glUniform4i(GLint location,GLint v0,GLint v1,GLint v2,GLint v3);
WINGDIAPI void APIENTRY glUniform4iv(GLint location,GLsizei count,const GLint *value);
WINGDIAPI void APIENTRY glUniformMatrix2fv(GLint location,GLsizei count,GLboolean transpose,const GLfloat *value);
WINGDIAPI void APIENTRY glUniformMatrix3fv(GLint location,GLsizei count,GLboolean transpose,const GLfloat *value);
WINGDIAPI void APIENTRY glUniformMatrix4fv(GLint location,GLsizei count,GLboolean transpose,const GLfloat *value);
WINGDIAPI void APIENTRY glUseProgram(GLuint program);
WINGDIAPI void APIENTRY glValidateProgram(GLuint program);
WINGDIAPI void APIENTRY glVertexAttrib1d(GLuint index,GLdouble x);
WINGDIAPI void APIENTRY glVertexAttrib1dv(GLuint index,const GLdouble *v);
WINGDIAPI void APIENTRY glVertexAttrib1f(GLuint index,GLfloat x);
WINGDIAPI void APIENTRY glVertexAttrib1fv(GLuint index,const GLfloat *v);
WINGDIAPI void APIENTRY glVertexAttrib1s(GLuint index,GLshort x);
WINGDIAPI void APIENTRY glVertexAttrib1sv(GLuint index,const GLshort *v);
WINGDIAPI void APIENTRY glVertexAttrib2d(GLuint index,GLdouble x,GLdouble y);
WINGDIAPI void APIENTRY glVertexAttrib2dv(GLuint index,const GLdouble *v);
WINGDIAPI void APIENTRY glVertexAttrib2f(GLuint index,GLfloat x,GLfloat y);
WINGDIAPI void APIENTRY glVertexAttrib2fv(GLuint index,const GLfloat *v);
WINGDIAPI void APIENTRY glVertexAttrib2s(GLuint index,GLshort x,GLshort y);
WINGDIAPI void APIENTRY glVertexAttrib2sv(GLuint index,const GLshort *v);
WINGDIAPI void APIENTRY glVertexAttrib3d(GLuint index,GLdouble x,GLdouble y,GLdouble z);
WINGDIAPI void APIENTRY glVertexAttrib3dv(GLuint index,const GLdouble *v);
WINGDIAPI void APIENTRY glVertexAttrib3f(GLuint index,GLfloat x,GLfloat y,GLfloat z);
WINGDIAPI void APIENTRY glVertexAttrib3fv(GLuint index,const GLfloat *v);
WINGDIAPI void APIENTRY glVertexAttrib3s(GLuint index,GLshort x,GLshort y,GLshort z);
WINGDIAPI void APIENTRY glVertexAttrib3sv(GLuint index,const GLshort *v);
WINGDIAPI void APIENTRY glVertexAttrib4Nbv(GLuint index,const GLbyte *v);
WINGDIAPI void APIENTRY glVertexAttrib4Niv(GLuint index,const GLint *v);
WINGDIAPI void APIENTRY glVertexAttrib4Nsv(GLuint index,const GLshort *v);
WINGDIAPI void APIENTRY glVertexAttrib4Nub(GLuint index,GLubyte x,GLubyte y,GLubyte z,GLubyte w);
WINGDIAPI void APIENTRY glVertexAttrib4Nubv(GLuint index,const GLubyte *v);
WINGDIAPI void APIENTRY glVertexAttrib4Nuiv(GLuint index,const GLuint *v);
WINGDIAPI void APIENTRY glVertexAttrib4Nusv(GLuint index,const GLushort *v);
WINGDIAPI void APIENTRY glVertexAttrib4bv(GLuint index,const GLbyte *v);
WINGDIAPI void APIENTRY glVertexAttrib4d(GLuint index,GLdouble x,GLdouble y,GLdouble z,GLdouble w);
WINGDIAPI void APIENTRY glVertexAttrib4dv(GLuint index,const GLdouble *v);
WINGDIAPI void APIENTRY glVertexAttrib4f(GLuint index,GLfloat x,GLfloat y,GLfloat z,GLfloat w);
WINGDIAPI void APIENTRY glVertexAttrib4fv(GLuint index,const GLfloat *v);
WINGDIAPI void APIENTRY glVertexAttrib4iv(GLuint index,const GLint *v);
WINGDIAPI void APIENTRY glVertexAttrib4s(GLuint index,GLshort x,GLshort y,GLshort z,GLshort w);
WINGDIAPI void APIENTRY glVertexAttrib4sv(GLuint index,const GLshort *v);
WINGDIAPI void APIENTRY glVertexAttrib4ubv(GLuint index,const GLubyte *v);
WINGDIAPI void APIENTRY glVertexAttrib4uiv(GLuint index,const GLuint *v);
WINGDIAPI void APIENTRY glVertexAttrib4usv(GLuint index,const GLushort *v);
WINGDIAPI void APIENTRY glVertexAttribPointer(GLuint index,GLint size,GLenum type,GLboolean normalized,GLsizei stride,const GLvoid *pointer);

// OpenGL 2.1
#define GL_VERSION_2_1 1
#define GL_PIXEL_PACK_BUFFER 0x88EB
#define GL_PIXEL_UNPACK_BUFFER 0x88EC
#define GL_PIXEL_PACK_BUFFER_BINDING 0x88ED
#define GL_PIXEL_UNPACK_BUFFER_BINDING 0x88EF
#define GL_SRGB 0x8C40
#define GL_SRGB8 0x8C41
#define GL_SRGB_ALPHA 0x8C42
#define GL_SRGB8_ALPHA8 0x8C43
#define GL_COMPRESSED_SRGB 0x8C48
#define GL_COMPRESSED_SRGB_ALPHA 0x8C49
#define GL_CURRENT_RASTER_SECONDARY_COLOR 0x845F
#define GL_SLUMINANCE_ALPHA 0x8C44
#define GL_SLUMINANCE8_ALPHA8 0x8C45
#define GL_SLUMINANCE 0x8C46
#define GL_SLUMINANCE8 0x8C47
#define GL_COMPRESSED_SLUMINANCE 0x8C4A
#define GL_COMPRESSED_SLUMINANCE_ALPHA 0x8C4B

WINGDIAPI void APIENTRY glUniformMatrix2x3fv(GLint location,GLsizei count,GLboolean transpose,const GLfloat *value);
WINGDIAPI void APIENTRY glUniformMatrix2x4fv(GLint location,GLsizei count,GLboolean transpose,const GLfloat *value);
WINGDIAPI void APIENTRY glUniformMatrix3x2fv(GLint location,GLsizei count,GLboolean transpose,const GLfloat *value);
WINGDIAPI void APIENTRY glUniformMatrix3x4fv(GLint location,GLsizei count,GLboolean transpose,const GLfloat *value);
WINGDIAPI void APIENTRY glUniformMatrix4x2fv(GLint location,GLsizei count,GLboolean transpose,const GLfloat *value);
WINGDIAPI void APIENTRY glUniformMatrix4x3fv(GLint location,GLsizei count,GLboolean transpose,const GLfloat *value);

// OpenGL 3.0
#define GL_VERSION_3_0 1
#define GL_COMPARE_REF_TO_TEXTURE 0x884E
#define GL_CLIP_DISTANCE0 0x3000
#define GL_CLIP_DISTANCE1 0x3001
#define GL_CLIP_DISTANCE2 0x3002
#define GL_CLIP_DISTANCE3 0x3003
#define GL_CLIP_DISTANCE4 0x3004
#define GL_CLIP_DISTANCE5 0x3005
#define GL_CLIP_DISTANCE6 0x3006
#define GL_CLIP_DISTANCE7 0x3007
#define GL_MAX_CLIP_DISTANCES 0x0D32
#define GL_MAJOR_VERSION 0x821B
#define GL_MINOR_VERSION 0x821C
#define GL_NUM_EXTENSIONS 0x821D
#define GL_CONTEXT_FLAGS 0x821E
#define GL_COMPRESSED_RED 0x8225
#define GL_COMPRESSED_RG 0x8226
#define GL_CONTEXT_FLAG_FORWARD_COMPATIBLE_BIT 1
#define GL_RGBA32F 0x8814
#define GL_RGB32F 0x8815
#define GL_RGBA16F 0x881A
#define GL_RGB16F 0x881B
#define GL_VERTEX_ATTRIB_ARRAY_INTEGER 0x88FD
#define GL_MAX_ARRAY_TEXTURE_LAYERS 0x88FF
#define GL_MIN_PROGRAM_TEXEL_OFFSET 0x8904
#define GL_MAX_PROGRAM_TEXEL_OFFSET 0x8905
#define GL_CLAMP_READ_COLOR 0x891C
#define GL_FIXED_ONLY 0x891D
#define GL_MAX_VARYING_COMPONENTS 0x8B4B
#define GL_TEXTURE_1D_ARRAY 0x8C18
#define GL_PROXY_TEXTURE_1D_ARRAY 0x8C19
#define GL_TEXTURE_2D_ARRAY 0x8C1A
#define GL_PROXY_TEXTURE_2D_ARRAY 0x8C1B
#define GL_TEXTURE_BINDING_1D_ARRAY 0x8C1C
#define GL_TEXTURE_BINDING_2D_ARRAY 0x8C1D
#define GL_R11F_G11F_B10F 0x8C3A
#define GL_UNSIGNED_INT_10F_11F_11F_REV 0x8C3B
#define GL_RGB9_E5 0x8C3D
#define GL_UNSIGNED_INT_5_9_9_9_REV 0x8C3E
#define GL_TEXTURE_SHARED_SIZE 0x8C3F
#define GL_TRANSFORM_FEEDBACK_VARYING_MAX_LENGTH 0x8C76
#define GL_TRANSFORM_FEEDBACK_BUFFER_MODE 0x8C7F
#define GL_MAX_TRANSFORM_FEEDBACK_SEPARATE_COMPONENTS 0x8C80
#define GL_TRANSFORM_FEEDBACK_VARYINGS 0x8C83
#define GL_TRANSFORM_FEEDBACK_BUFFER_START 0x8C84
#define GL_TRANSFORM_FEEDBACK_BUFFER_SIZE 0x8C85
#define GL_PRIMITIVES_GENERATED 0x8C87
#define GL_TRANSFORM_FEEDBACK_PRIMITIVES_WRITTEN 0x8C88
#define GL_RASTERIZER_DISCARD 0x8C89
#define GL_MAX_TRANSFORM_FEEDBACK_INTERLEAVED_COMPONENTS 0x8C8A
#define GL_MAX_TRANSFORM_FEEDBACK_SEPARATE_ATTRIBS 0x8C8B
#define GL_INTERLEAVED_ATTRIBS 0x8C8C
#define GL_SEPARATE_ATTRIBS 0x8C8D
#define GL_TRANSFORM_FEEDBACK_BUFFER 0x8C8E
#define GL_TRANSFORM_FEEDBACK_BUFFER_BINDING 0x8C8F
#define GL_RGBA32UI 0x8D70
#define GL_RGB32UI 0x8D71
#define GL_RGBA16UI 0x8D76
#define GL_RGB16UI 0x8D77
#define GL_RGBA8UI 0x8D7C
#define GL_RGB8UI 0x8D7D
#define GL_RGBA32I 0x8D82
#define GL_RGB32I 0x8D83
#define GL_RGBA16I 0x8D88
#define GL_RGB16I 0x8D89
#define GL_RGBA8I 0x8D8E
#define GL_RGB8I 0x8D8F
#define GL_RED_INTEGER 0x8D94
#define GL_GREEN_INTEGER 0x8D95
#define GL_BLUE_INTEGER 0x8D96
#define GL_RGB_INTEGER 0x8D98
#define GL_RGBA_INTEGER 0x8D99
#define GL_BGR_INTEGER 0x8D9A
#define GL_BGRA_INTEGER 0x8D9B
#define GL_SAMPLER_1D_ARRAY 0x8DC0
#define GL_SAMPLER_2D_ARRAY 0x8DC1
#define GL_SAMPLER_1D_ARRAY_SHADOW 0x8DC3
#define GL_SAMPLER_2D_ARRAY_SHADOW 0x8DC4
#define GL_SAMPLER_CUBE_SHADOW 0x8DC5
#define GL_UNSIGNED_INT_VEC2 0x8DC6
#define GL_UNSIGNED_INT_VEC3 0x8DC7
#define GL_UNSIGNED_INT_VEC4 0x8DC8
#define GL_INT_SAMPLER_1D 0x8DC9
#define GL_INT_SAMPLER_2D 0x8DCA
#define GL_INT_SAMPLER_3D 0x8DCB
#define GL_INT_SAMPLER_CUBE 0x8DCC
#define GL_INT_SAMPLER_1D_ARRAY 0x8DCE
#define GL_INT_SAMPLER_2D_ARRAY 0x8DCF
#define GL_UNSIGNED_INT_SAMPLER_1D 0x8DD1
#define GL_UNSIGNED_INT_SAMPLER_2D 0x8DD2
#define GL_UNSIGNED_INT_SAMPLER_3D 0x8DD3
#define GL_UNSIGNED_INT_SAMPLER_CUBE 0x8DD4
#define GL_UNSIGNED_INT_SAMPLER_1D_ARRAY 0x8DD6
#define GL_UNSIGNED_INT_SAMPLER_2D_ARRAY 0x8DD7
#define GL_QUERY_WAIT 0x8E13
#define GL_QUERY_NO_WAIT 0x8E14
#define GL_QUERY_BY_REGION_WAIT 0x8E15
#define GL_QUERY_BY_REGION_NO_WAIT 0x8E16
#define GL_BUFFER_ACCESS_FLAGS 0x911F
#define GL_BUFFER_MAP_LENGTH 0x9120
#define GL_BUFFER_MAP_OFFSET 0x9121
#define GL_DEPTH_COMPONENT32F 0x8CAC
#define GL_DEPTH32F_STENCIL8 0x8CAD
#define GL_FLOAT_32_UNSIGNED_INT_24_8_REV 0x8DAD
#define GL_INVALID_FRAMEBUFFER_OPERATION 0x0506
#define GL_FRAMEBUFFER_ATTACHMENT_COLOR_ENCODING 0x8210
#define GL_FRAMEBUFFER_ATTACHMENT_COMPONENT_TYPE 0x8211
#define GL_FRAMEBUFFER_ATTACHMENT_RED_SIZE 0x8212
#define GL_FRAMEBUFFER_ATTACHMENT_GREEN_SIZE 0x8213
#define GL_FRAMEBUFFER_ATTACHMENT_BLUE_SIZE 0x8214
#define GL_FRAMEBUFFER_ATTACHMENT_ALPHA_SIZE 0x8215
#define GL_FRAMEBUFFER_ATTACHMENT_DEPTH_SIZE 0x8216
#define GL_FRAMEBUFFER_ATTACHMENT_STENCIL_SIZE 0x8217
#define GL_FRAMEBUFFER_DEFAULT 0x8218
#define GL_FRAMEBUFFER_UNDEFINED 0x8219
#define GL_DEPTH_STENCIL_ATTACHMENT 0x821A
#define GL_MAX_RENDERBUFFER_SIZE 0x84E8
#define GL_DEPTH_STENCIL 0x84F9
#define GL_UNSIGNED_INT_24_8 0x84FA
#define GL_DEPTH24_STENCIL8 0x88F0
#define GL_TEXTURE_STENCIL_SIZE 0x88F1
#define GL_TEXTURE_RED_TYPE 0x8C10
#define GL_TEXTURE_GREEN_TYPE 0x8C11
#define GL_TEXTURE_BLUE_TYPE 0x8C12
#define GL_TEXTURE_ALPHA_TYPE 0x8C13
#define GL_TEXTURE_DEPTH_TYPE 0x8C16
#define GL_UNSIGNED_NORMALIZED 0x8C17
#define GL_FRAMEBUFFER_BINDING 0x8CA6
#define GL_DRAW_FRAMEBUFFER_BINDING 0x8CA6
#define GL_RENDERBUFFER_BINDING 0x8CA7
#define GL_READ_FRAMEBUFFER 0x8CA8
#define GL_DRAW_FRAMEBUFFER 0x8CA9
#define GL_READ_FRAMEBUFFER_BINDING 0x8CAA
#define GL_RENDERBUFFER_SAMPLES 0x8CAB
#define GL_FRAMEBUFFER_ATTACHMENT_OBJECT_TYPE 0x8CD0
#define GL_FRAMEBUFFER_ATTACHMENT_OBJECT_NAME 0x8CD1
#define GL_FRAMEBUFFER_ATTACHMENT_TEXTURE_LEVEL 0x8CD2
#define GL_FRAMEBUFFER_ATTACHMENT_TEXTURE_CUBE_MAP_FACE 0x8CD3
#define GL_FRAMEBUFFER_ATTACHMENT_TEXTURE_LAYER 0x8CD4
#define GL_FRAMEBUFFER_COMPLETE 0x8CD5
#define GL_FRAMEBUFFER_INCOMPLETE_ATTACHMENT 0x8CD6
#define GL_FRAMEBUFFER_INCOMPLETE_MISSING_ATTACHMENT 0x8CD7
#define GL_FRAMEBUFFER_INCOMPLETE_DRAW_BUFFER 0x8CDB
#define GL_FRAMEBUFFER_INCOMPLETE_READ_BUFFER 0x8CDC
#define GL_FRAMEBUFFER_UNSUPPORTED 0x8CDD
#define GL_MAX_COLOR_ATTACHMENTS 0x8CDF
#define GL_COLOR_ATTACHMENT0 0x8CE0
#define GL_COLOR_ATTACHMENT1 0x8CE1
#define GL_COLOR_ATTACHMENT2 0x8CE2
#define GL_COLOR_ATTACHMENT3 0x8CE3
#define GL_COLOR_ATTACHMENT4 0x8CE4
#define GL_COLOR_ATTACHMENT5 0x8CE5
#define GL_COLOR_ATTACHMENT6 0x8CE6
#define GL_COLOR_ATTACHMENT7 0x8CE7
#define GL_COLOR_ATTACHMENT8 0x8CE8
#define GL_COLOR_ATTACHMENT9 0x8CE9
#define GL_COLOR_ATTACHMENT10 0x8CEA
#define GL_COLOR_ATTACHMENT11 0x8CEB
#define GL_COLOR_ATTACHMENT12 0x8CEC
#define GL_COLOR_ATTACHMENT13 0x8CED
#define GL_COLOR_ATTACHMENT14 0x8CEE
#define GL_COLOR_ATTACHMENT15 0x8CEF
#define GL_COLOR_ATTACHMENT16 0x8CF0
#define GL_COLOR_ATTACHMENT17 0x8CF1
#define GL_COLOR_ATTACHMENT18 0x8CF2
#define GL_COLOR_ATTACHMENT19 0x8CF3
#define GL_COLOR_ATTACHMENT20 0x8CF4
#define GL_COLOR_ATTACHMENT21 0x8CF5
#define GL_COLOR_ATTACHMENT22 0x8CF6
#define GL_COLOR_ATTACHMENT23 0x8CF7
#define GL_COLOR_ATTACHMENT24 0x8CF8
#define GL_COLOR_ATTACHMENT25 0x8CF9
#define GL_COLOR_ATTACHMENT26 0x8CFA
#define GL_COLOR_ATTACHMENT27 0x8CFB
#define GL_COLOR_ATTACHMENT28 0x8CFC
#define GL_COLOR_ATTACHMENT29 0x8CFD
#define GL_COLOR_ATTACHMENT30 0x8CFE
#define GL_COLOR_ATTACHMENT31 0x8CFF
#define GL_DEPTH_ATTACHMENT 0x8D00
#define GL_STENCIL_ATTACHMENT 0x8D20
#define GL_FRAMEBUFFER 0x8D40
#define GL_RENDERBUFFER 0x8D41
#define GL_RENDERBUFFER_WIDTH 0x8D42
#define GL_RENDERBUFFER_HEIGHT 0x8D43
#define GL_RENDERBUFFER_INTERNAL_FORMAT 0x8D44
#define GL_STENCIL_INDEX1 0x8D46
#define GL_STENCIL_INDEX4 0x8D47
#define GL_STENCIL_INDEX8 0x8D48
#define GL_STENCIL_INDEX16 0x8D49
#define GL_RENDERBUFFER_RED_SIZE 0x8D50
#define GL_RENDERBUFFER_GREEN_SIZE 0x8D51
#define GL_RENDERBUFFER_BLUE_SIZE 0x8D52
#define GL_RENDERBUFFER_ALPHA_SIZE 0x8D53
#define GL_RENDERBUFFER_DEPTH_SIZE 0x8D54
#define GL_RENDERBUFFER_STENCIL_SIZE 0x8D55
#define GL_FRAMEBUFFER_INCOMPLETE_MULTISAMPLE 0x8D56
#define GL_MAX_SAMPLES 0x8D57
#define GL_INDEX 0x8222
#define GL_TEXTURE_LUMINANCE_TYPE 0x8C14
#define GL_TEXTURE_INTENSITY_TYPE 0x8C15
#define GL_FRAMEBUFFER_SRGB 0x8DB9
#define GL_HALF_FLOAT 0x140B
#define GL_MAP_READ_BIT 1
#define GL_MAP_WRITE_BIT 0x0002
#define GL_MAP_INVALIDATE_RANGE_BIT 0x0004
#define GL_MAP_INVALIDATE_BUFFER_BIT 0x0008
#define GL_MAP_FLUSH_EXPLICIT_BIT 0x0010
#define GL_MAP_UNSYNCHRONIZED_BIT 0x0020
#define GL_COMPRESSED_RED_RGTC1 0x8DBB
#define GL_COMPRESSED_SIGNED_RED_RGTC1 0x8DBC
#define GL_COMPRESSED_RG_RGTC2 0x8DBD
#define GL_COMPRESSED_SIGNED_RG_RGTC2 0x8DBE
#define GL_RG 0x8227
#define GL_RG_INTEGER 0x8228
#define GL_R8 0x8229
#define GL_R16 0x822A
#define GL_RG8 0x822B
#define GL_RG16 0x822C
#define GL_R16F 0x822D
#define GL_R32F 0x822E
#define GL_RG16F 0x822F
#define GL_RG32F 0x8230
#define GL_R8I 0x8231
#define GL_R8UI 0x8232
#define GL_R16I 0x8233
#define GL_R16UI 0x8234
#define GL_R32I 0x8235
#define GL_R32UI 0x8236
#define GL_RG8I 0x8237
#define GL_RG8UI 0x8238
#define GL_RG16I 0x8239
#define GL_RG16UI 0x823A
#define GL_RG32I 0x823B
#define GL_RG32UI 0x823C
#define GL_VERTEX_ARRAY_BINDING 0x85B5
#define GL_CLAMP_VERTEX_COLOR 0x891A
#define GL_CLAMP_FRAGMENT_COLOR 0x891B
#define GL_ALPHA_INTEGER 0x8D97

WINGDIAPI GLboolean APIENTRY glIsEnabledi(GLenum target,GLuint index);
WINGDIAPI GLboolean APIENTRY glIsFramebuffer(GLuint framebuffer);
WINGDIAPI GLboolean APIENTRY glIsRenderbuffer(GLuint renderbuffer);
WINGDIAPI GLboolean APIENTRY glIsVertexArray(GLuint array);
WINGDIAPI GLenum APIENTRY glCheckFramebufferStatus(GLenum target);
WINGDIAPI GLint APIENTRY glGetFragDataLocation(GLuint program,const GLchar *name);
WINGDIAPI GLvoid *APIENTRY glMapBufferRange(GLenum target,GLintptr offset,GLsizeiptr length,GLbitfield access);
WINGDIAPI const GLubyte *APIENTRY glGetStringi(GLenum name,GLuint index);
WINGDIAPI void APIENTRY glBeginConditionalRender(GLuint id,GLenum mode);
WINGDIAPI void APIENTRY glBeginTransformFeedback(GLenum primitiveMode);
WINGDIAPI void APIENTRY glBindBufferBase(GLenum target,GLuint index,GLuint buffer);
WINGDIAPI void APIENTRY glBindBufferRange(GLenum target,GLuint index,GLuint buffer,GLintptr offset,GLsizeiptr size);
WINGDIAPI void APIENTRY glBindFragDataLocation(GLuint program,GLuint color,const GLchar *name);
WINGDIAPI void APIENTRY glBindFramebuffer(GLenum target,GLuint framebuffer);
WINGDIAPI void APIENTRY glBindRenderbuffer(GLenum target,GLuint renderbuffer);
WINGDIAPI void APIENTRY glBindVertexArray(GLuint array);
WINGDIAPI void APIENTRY glBlitFramebuffer(GLint srcX0,GLint srcY0,GLint srcX1,GLint srcY1,GLint dstX0,GLint dstY0,GLint dstX1,GLint dstY1,GLbitfield mask,GLenum filter);
WINGDIAPI void APIENTRY glClampColor(GLenum target,GLenum clamp);
WINGDIAPI void APIENTRY glClearBufferfi(GLenum buffer,GLint drawbuffer,GLfloat depth,GLint stencil);
WINGDIAPI void APIENTRY glClearBufferfv(GLenum buffer,GLint drawbuffer,const GLfloat *value);
WINGDIAPI void APIENTRY glClearBufferiv(GLenum buffer,GLint drawbuffer,const GLint *value);
WINGDIAPI void APIENTRY glClearBufferuiv(GLenum buffer,GLint drawbuffer,const GLuint *value);
WINGDIAPI void APIENTRY glColorMaski(GLuint index,GLboolean r,GLboolean g,GLboolean b,GLboolean a);
WINGDIAPI void APIENTRY glDeleteFramebuffers(GLsizei n,const GLuint *framebuffers);
WINGDIAPI void APIENTRY glDeleteRenderbuffers(GLsizei n,const GLuint *renderbuffers);
WINGDIAPI void APIENTRY glDeleteVertexArrays(GLsizei n,const GLuint *arrays);
WINGDIAPI void APIENTRY glDisablei(GLenum target,GLuint index);
WINGDIAPI void APIENTRY glEnablei(GLenum target,GLuint index);
WINGDIAPI void APIENTRY glEndConditionalRender(void);
WINGDIAPI void APIENTRY glEndTransformFeedback(void);
WINGDIAPI void APIENTRY glFlushMappedBufferRange(GLenum target,GLintptr offset,GLsizeiptr length);
WINGDIAPI void APIENTRY glFramebufferRenderbuffer(GLenum target,GLenum attachment,GLenum renderbuffertarget,GLuint renderbuffer);
WINGDIAPI void APIENTRY glFramebufferTexture1D(GLenum target,GLenum attachment,GLenum textarget,GLuint texture,GLint level);
WINGDIAPI void APIENTRY glFramebufferTexture2D(GLenum target,GLenum attachment,GLenum textarget,GLuint texture,GLint level);
WINGDIAPI void APIENTRY glFramebufferTexture3D(GLenum target,GLenum attachment,GLenum textarget,GLuint texture,GLint level,GLint zoffset);
WINGDIAPI void APIENTRY glFramebufferTextureLayer(GLenum target,GLenum attachment,GLuint texture,GLint level,GLint layer);
WINGDIAPI void APIENTRY glGenFramebuffers(GLsizei n,GLuint *framebuffers);
WINGDIAPI void APIENTRY glGenRenderbuffers(GLsizei n,GLuint *renderbuffers);
WINGDIAPI void APIENTRY glGenVertexArrays(GLsizei n,GLuint *arrays);
WINGDIAPI void APIENTRY glGenerateMipmap(GLenum target);
WINGDIAPI void APIENTRY glGetBooleani_v(GLenum target,GLuint index,GLboolean *data);
WINGDIAPI void APIENTRY glGetFramebufferAttachmentParameteriv(GLenum target,GLenum attachment,GLenum pname,GLint *params);
WINGDIAPI void APIENTRY glGetIntegeri_v(GLenum target,GLuint index,GLint *data);
WINGDIAPI void APIENTRY glGetRenderbufferParameteriv(GLenum target,GLenum pname,GLint *params);
WINGDIAPI void APIENTRY glGetTexParameterIiv(GLenum target,GLenum pname,GLint *params);
WINGDIAPI void APIENTRY glGetTexParameterIuiv(GLenum target,GLenum pname,GLuint *params);
WINGDIAPI void APIENTRY glGetTransformFeedbackVarying(GLuint program,GLuint index,GLsizei bufSize,GLsizei *length,GLsizei *size,GLenum *type,GLchar *name);
WINGDIAPI void APIENTRY glGetUniformuiv(GLuint program,GLint location,GLuint *params);
WINGDIAPI void APIENTRY glGetVertexAttribIiv(GLuint index,GLenum pname,GLint *params);
WINGDIAPI void APIENTRY glGetVertexAttribIuiv(GLuint index,GLenum pname,GLuint *params);
WINGDIAPI void APIENTRY glRenderbufferStorage(GLenum target,GLenum internalformat,GLsizei width,GLsizei height);
WINGDIAPI void APIENTRY glRenderbufferStorageMultisample(GLenum target,GLsizei samples,GLenum internalformat,GLsizei width,GLsizei height);
WINGDIAPI void APIENTRY glTexParameterIiv(GLenum target,GLenum pname,const GLint *params);
WINGDIAPI void APIENTRY glTexParameterIuiv(GLenum target,GLenum pname,const GLuint *params);
WINGDIAPI void APIENTRY glTransformFeedbackVaryings(GLuint program,GLsizei count,const GLchar **varyings,GLenum bufferMode);
WINGDIAPI void APIENTRY glUniform1ui(GLint location,GLuint v0);
WINGDIAPI void APIENTRY glUniform1uiv(GLint location,GLsizei count,const GLuint *value);
WINGDIAPI void APIENTRY glUniform2ui(GLint location,GLuint v0,GLuint v1);
WINGDIAPI void APIENTRY glUniform2uiv(GLint location,GLsizei count,const GLuint *value);
WINGDIAPI void APIENTRY glUniform3ui(GLint location,GLuint v0,GLuint v1,GLuint v2);
WINGDIAPI void APIENTRY glUniform3uiv(GLint location,GLsizei count,const GLuint *value);
WINGDIAPI void APIENTRY glUniform4ui(GLint location,GLuint v0,GLuint v1,GLuint v2,GLuint v3);
WINGDIAPI void APIENTRY glUniform4uiv(GLint location,GLsizei count,const GLuint *value);
WINGDIAPI void APIENTRY glVertexAttribI1i(GLuint index,GLint x);
WINGDIAPI void APIENTRY glVertexAttribI1iv(GLuint index,const GLint *v);
WINGDIAPI void APIENTRY glVertexAttribI1ui(GLuint index,GLuint x);
WINGDIAPI void APIENTRY glVertexAttribI1uiv(GLuint index,const GLuint *v);
WINGDIAPI void APIENTRY glVertexAttribI2i(GLuint index,GLint x,GLint y);
WINGDIAPI void APIENTRY glVertexAttribI2iv(GLuint index,const GLint *v);
WINGDIAPI void APIENTRY glVertexAttribI2ui(GLuint index,GLuint x,GLuint y);
WINGDIAPI void APIENTRY glVertexAttribI2uiv(GLuint index,const GLuint *v);
WINGDIAPI void APIENTRY glVertexAttribI3i(GLuint index,GLint x,GLint y,GLint z);
WINGDIAPI void APIENTRY glVertexAttribI3iv(GLuint index,const GLint *v);
WINGDIAPI void APIENTRY glVertexAttribI3ui(GLuint index,GLuint x,GLuint y,GLuint z);
WINGDIAPI void APIENTRY glVertexAttribI3uiv(GLuint index,const GLuint *v);
WINGDIAPI void APIENTRY glVertexAttribI4bv(GLuint index,const GLbyte *v);
WINGDIAPI void APIENTRY glVertexAttribI4i(GLuint index,GLint x,GLint y,GLint z,GLint w);
WINGDIAPI void APIENTRY glVertexAttribI4iv(GLuint index,const GLint *v);
WINGDIAPI void APIENTRY glVertexAttribI4sv(GLuint index,const GLshort *v);
WINGDIAPI void APIENTRY glVertexAttribI4ubv(GLuint index,const GLubyte *v);
WINGDIAPI void APIENTRY glVertexAttribI4ui(GLuint index,GLuint x,GLuint y,GLuint z,GLuint w);
WINGDIAPI void APIENTRY glVertexAttribI4uiv(GLuint index,const GLuint *v);
WINGDIAPI void APIENTRY glVertexAttribI4usv(GLuint index,const GLushort *v);
WINGDIAPI void APIENTRY glVertexAttribIPointer(GLuint index,GLint size,GLenum type,GLsizei stride,const GLvoid *pointer);

// OpenGL 3.1
#define GL_VERSION_3_1 1
#define GL_SAMPLER_2D_RECT 0x8B63
#define GL_SAMPLER_2D_RECT_SHADOW 0x8B64
#define GL_SAMPLER_BUFFER 0x8DC2
#define GL_INT_SAMPLER_2D_RECT 0x8DCD
#define GL_INT_SAMPLER_BUFFER 0x8DD0
#define GL_UNSIGNED_INT_SAMPLER_2D_RECT 0x8DD5
#define GL_UNSIGNED_INT_SAMPLER_BUFFER 0x8DD8
#define GL_TEXTURE_BUFFER 0x8C2A
#define GL_MAX_TEXTURE_BUFFER_SIZE 0x8C2B
#define GL_TEXTURE_BINDING_BUFFER 0x8C2C
#define GL_TEXTURE_BUFFER_DATA_STORE_BINDING 0x8C2D
#define GL_TEXTURE_RECTANGLE 0x84F5
#define GL_TEXTURE_BINDING_RECTANGLE 0x84F6
#define GL_PROXY_TEXTURE_RECTANGLE 0x84F7
#define GL_MAX_RECTANGLE_TEXTURE_SIZE 0x84F8
#define GL_R8_SNORM 0x8F94
#define GL_RG8_SNORM 0x8F95
#define GL_RGB8_SNORM 0x8F96
#define GL_RGBA8_SNORM 0x8F97
#define GL_R16_SNORM 0x8F98
#define GL_RG16_SNORM 0x8F99
#define GL_RGB16_SNORM 0x8F9A
#define GL_RGBA16_SNORM 0x8F9B
#define GL_SIGNED_NORMALIZED 0x8F9C
#define GL_PRIMITIVE_RESTART 0x8F9D
#define GL_PRIMITIVE_RESTART_INDEX 0x8F9E
#define GL_COPY_READ_BUFFER 0x8F36
#define GL_COPY_WRITE_BUFFER 0x8F37
#define GL_UNIFORM_BUFFER 0x8A11
#define GL_UNIFORM_BUFFER_BINDING 0x8A28
#define GL_UNIFORM_BUFFER_START 0x8A29
#define GL_UNIFORM_BUFFER_SIZE 0x8A2A
#define GL_MAX_VERTEX_UNIFORM_BLOCKS 0x8A2B
#define GL_MAX_GEOMETRY_UNIFORM_BLOCKS 0x8A2C
#define GL_MAX_FRAGMENT_UNIFORM_BLOCKS 0x8A2D
#define GL_MAX_COMBINED_UNIFORM_BLOCKS 0x8A2E
#define GL_MAX_UNIFORM_BUFFER_BINDINGS 0x8A2F
#define GL_MAX_UNIFORM_BLOCK_SIZE 0x8A30
#define GL_MAX_COMBINED_VERTEX_UNIFORM_COMPONENTS 0x8A31
#define GL_MAX_COMBINED_GEOMETRY_UNIFORM_COMPONENTS 0x8A32
#define GL_MAX_COMBINED_FRAGMENT_UNIFORM_COMPONENTS 0x8A33
#define GL_UNIFORM_BUFFER_OFFSET_ALIGNMENT 0x8A34
#define GL_ACTIVE_UNIFORM_BLOCK_MAX_NAME_LENGTH 0x8A35
#define GL_ACTIVE_UNIFORM_BLOCKS 0x8A36
#define GL_UNIFORM_TYPE 0x8A37
#define GL_UNIFORM_SIZE 0x8A38
#define GL_UNIFORM_NAME_LENGTH 0x8A39
#define GL_UNIFORM_BLOCK_INDEX 0x8A3A
#define GL_UNIFORM_OFFSET 0x8A3B
#define GL_UNIFORM_ARRAY_STRIDE 0x8A3C
#define GL_UNIFORM_MATRIX_STRIDE 0x8A3D
#define GL_UNIFORM_IS_ROW_MAJOR 0x8A3E
#define GL_UNIFORM_BLOCK_BINDING 0x8A3F
#define GL_UNIFORM_BLOCK_DATA_SIZE 0x8A40
#define GL_UNIFORM_BLOCK_NAME_LENGTH 0x8A41
#define GL_UNIFORM_BLOCK_ACTIVE_UNIFORMS 0x8A42
#define GL_UNIFORM_BLOCK_ACTIVE_UNIFORM_INDICES 0x8A43
#define GL_UNIFORM_BLOCK_REFERENCED_BY_VERTEX_SHADER 0x8A44
#define GL_UNIFORM_BLOCK_REFERENCED_BY_GEOMETRY_SHADER 0x8A45
#define GL_UNIFORM_BLOCK_REFERENCED_BY_FRAGMENT_SHADER 0x8A46
#define GL_INVALID_INDEX 0xFFFFFFFF

WINGDIAPI GLuint APIENTRY glGetUniformBlockIndex(GLuint program,const GLchar *uniformBlockName);
WINGDIAPI void APIENTRY glCopyBufferSubData(GLenum readTarget,GLenum writeTarget,GLintptr readOffset,GLintptr writeOffset,GLsizeiptr size);
WINGDIAPI void APIENTRY glDrawArraysInstanced(GLenum mode,GLint first,GLsizei count,GLsizei instancecount);
WINGDIAPI void APIENTRY glDrawElementsInstanced(GLenum mode,GLsizei count,GLenum type,const GLvoid *indices,GLsizei instancecount);
WINGDIAPI void APIENTRY glGetActiveUniformBlockName(GLuint program,GLuint uniformBlockIndex,GLsizei bufSize,GLsizei *length,GLchar *uniformBlockName);
WINGDIAPI void APIENTRY glGetActiveUniformBlockiv(GLuint program,GLuint uniformBlockIndex,GLenum pname,GLint *params);
WINGDIAPI void APIENTRY glGetActiveUniformName(GLuint program,GLuint uniformIndex,GLsizei bufSize,GLsizei *length,GLchar *uniformName);
WINGDIAPI void APIENTRY glGetActiveUniformsiv(GLuint program,GLsizei uniformCount,const GLuint *uniformIndices,GLenum pname,GLint *params);
WINGDIAPI void APIENTRY glGetUniformIndices(GLuint program,GLsizei uniformCount,const GLchar **uniformNames,GLuint *uniformIndices);
WINGDIAPI void APIENTRY glPrimitiveRestartIndex(GLuint index);
WINGDIAPI void APIENTRY glTexBuffer(GLenum target,GLenum internalformat,GLuint buffer);
WINGDIAPI void APIENTRY glUniformBlockBinding(GLuint program,GLuint uniformBlockIndex,GLuint uniformBlockBinding);

// OpenGL 3.2
#define GL_VERSION_3_2 1
#define GL_CONTEXT_CORE_PROFILE_BIT 1
#define GL_CONTEXT_COMPATIBILITY_PROFILE_BIT 0x0002
#define GL_LINES_ADJACENCY 0x000A
#define GL_LINE_STRIP_ADJACENCY 0x000B
#define GL_TRIANGLES_ADJACENCY 0x000C
#define GL_TRIANGLE_STRIP_ADJACENCY 0x000D
#define GL_PROGRAM_POINT_SIZE 0x8642
#define GL_MAX_GEOMETRY_TEXTURE_IMAGE_UNITS 0x8C29
#define GL_FRAMEBUFFER_ATTACHMENT_LAYERED 0x8DA7
#define GL_FRAMEBUFFER_INCOMPLETE_LAYER_TARGETS 0x8DA8
#define GL_GEOMETRY_SHADER 0x8DD9
#define GL_GEOMETRY_VERTICES_OUT 0x8916
#define GL_GEOMETRY_INPUT_TYPE 0x8917
#define GL_GEOMETRY_OUTPUT_TYPE 0x8918
#define GL_MAX_GEOMETRY_UNIFORM_COMPONENTS 0x8DDF
#define GL_MAX_GEOMETRY_OUTPUT_VERTICES 0x8DE0
#define GL_MAX_GEOMETRY_TOTAL_OUTPUT_COMPONENTS 0x8DE1
#define GL_MAX_VERTEX_OUTPUT_COMPONENTS 0x9122
#define GL_MAX_GEOMETRY_INPUT_COMPONENTS 0x9123
#define GL_MAX_GEOMETRY_OUTPUT_COMPONENTS 0x9124
#define GL_MAX_FRAGMENT_INPUT_COMPONENTS 0x9125
#define GL_CONTEXT_PROFILE_MASK 0x9126
#define GL_DEPTH_CLAMP 0x864F
#define GL_QUADS_FOLLOW_PROVOKING_VERTEX_CONVENTION 0x8E4C
#define GL_FIRST_VERTEX_CONVENTION 0x8E4D
#define GL_LAST_VERTEX_CONVENTION 0x8E4E
#define GL_PROVOKING_VERTEX 0x8E4F
#define GL_TEXTURE_CUBE_MAP_SEAMLESS 0x884F
#define GL_MAX_SERVER_WAIT_TIMEOUT 0x9111
#define GL_OBJECT_TYPE 0x9112
#define GL_SYNC_CONDITION 0x9113
#define GL_SYNC_STATUS 0x9114
#define GL_SYNC_FLAGS 0x9115
#define GL_SYNC_FENCE 0x9116
#define GL_SYNC_GPU_COMMANDS_COMPLETE 0x9117
#define GL_UNSIGNALED 0x9118
#define GL_SIGNALED 0x9119
#define GL_ALREADY_SIGNALED 0x911A
#define GL_TIMEOUT_EXPIRED 0x911B
#define GL_CONDITION_SATISFIED 0x911C
#define GL_WAIT_FAILED 0x911D
#define GL_TIMEOUT_IGNORED 0xFFFFFFFFFFFFFFFF
#define GL_SYNC_FLUSH_COMMANDS_BIT 1
#define GL_SAMPLE_POSITION 0x8E50
#define GL_SAMPLE_MASK 0x8E51
#define GL_SAMPLE_MASK_VALUE 0x8E52
#define GL_MAX_SAMPLE_MASK_WORDS 0x8E59
#define GL_TEXTURE_2D_MULTISAMPLE 0x9100
#define GL_PROXY_TEXTURE_2D_MULTISAMPLE 0x9101
#define GL_TEXTURE_2D_MULTISAMPLE_ARRAY 0x9102
#define GL_PROXY_TEXTURE_2D_MULTISAMPLE_ARRAY 0x9103
#define GL_TEXTURE_BINDING_2D_MULTISAMPLE 0x9104
#define GL_TEXTURE_BINDING_2D_MULTISAMPLE_ARRAY 0x9105
#define GL_TEXTURE_SAMPLES 0x9106
#define GL_TEXTURE_FIXED_SAMPLE_LOCATIONS 0x9107
#define GL_SAMPLER_2D_MULTISAMPLE 0x9108
#define GL_INT_SAMPLER_2D_MULTISAMPLE 0x9109
#define GL_UNSIGNED_INT_SAMPLER_2D_MULTISAMPLE 0x910A
#define GL_SAMPLER_2D_MULTISAMPLE_ARRAY 0x910B
#define GL_INT_SAMPLER_2D_MULTISAMPLE_ARRAY 0x910C
#define GL_UNSIGNED_INT_SAMPLER_2D_MULTISAMPLE_ARRAY 0x910D
#define GL_MAX_COLOR_TEXTURE_SAMPLES 0x910E
#define GL_MAX_DEPTH_TEXTURE_SAMPLES 0x910F
#define GL_MAX_INTEGER_SAMPLES 0x9110

WINGDIAPI GLboolean APIENTRY glIsSync(GLsync sync);
WINGDIAPI GLenum APIENTRY glClientWaitSync(GLsync sync,GLbitfield flags,GLuint64 timeout);
WINGDIAPI GLsync APIENTRY glFenceSync(GLenum condition,GLbitfield flags);
WINGDIAPI void APIENTRY glDeleteSync(GLsync sync);
WINGDIAPI void APIENTRY glDrawElementsBaseVertex(GLenum mode,GLsizei count,GLenum type,const GLvoid *indices,GLint basevertex);
WINGDIAPI void APIENTRY glDrawElementsInstancedBaseVertex(GLenum mode,GLsizei count,GLenum type,const GLvoid *indices,GLsizei instancecount,GLint basevertex);
WINGDIAPI void APIENTRY glDrawRangeElementsBaseVertex(GLenum mode,GLuint start,GLuint end,GLsizei count,GLenum type,const GLvoid *indices,GLint basevertex);
WINGDIAPI void APIENTRY glFramebufferTexture(GLenum target,GLenum attachment,GLuint texture,GLint level);
WINGDIAPI void APIENTRY glGetBufferParameteri64v(GLenum target,GLenum pname,GLint64 *params);
WINGDIAPI void APIENTRY glGetInteger64i_v(GLenum target,GLuint index,GLint64 *data);
WINGDIAPI void APIENTRY glGetInteger64v(GLenum pname,GLint64 *data);
WINGDIAPI void APIENTRY glGetMultisamplefv(GLenum pname,GLuint index,GLfloat *val);
WINGDIAPI void APIENTRY glGetSynciv(GLsync sync,GLenum pname,GLsizei count,GLsizei *length,GLint *values);
WINGDIAPI void APIENTRY glMultiDrawElementsBaseVertex(GLenum mode,const GLsizei *count,GLenum type,const GLvoid **indices,GLsizei drawcount,const GLint *basevertex);
WINGDIAPI void APIENTRY glProvokingVertex(GLenum mode);
WINGDIAPI void APIENTRY glSampleMaski(GLuint maskNumber,GLbitfield mask);
WINGDIAPI void APIENTRY glTexImage2DMultisample(GLenum target,GLsizei samples,GLenum internalformat,GLsizei width,GLsizei height,GLboolean fixedsamplelocations);
WINGDIAPI void APIENTRY glTexImage3DMultisample(GLenum target,GLsizei samples,GLenum internalformat,GLsizei width,GLsizei height,GLsizei depth,GLboolean fixedsamplelocations);
WINGDIAPI void APIENTRY glWaitSync(GLsync sync,GLbitfield flags,GLuint64 timeout);

// OpenGL 3.3
#define GL_VERSION_3_3 1
#define GL_VERTEX_ATTRIB_ARRAY_DIVISOR 0x88FE
#define GL_SRC1_COLOR 0x88F9
#define GL_ONE_MINUS_SRC1_COLOR 0x88FA
#define GL_ONE_MINUS_SRC1_ALPHA 0x88FB
#define GL_MAX_DUAL_SOURCE_DRAW_BUFFERS 0x88FC
#define GL_ANY_SAMPLES_PASSED 0x8C2F
#define GL_SAMPLER_BINDING 0x8919
#define GL_RGB10_A2UI 0x906F
#define GL_TEXTURE_SWIZZLE_R 0x8E42
#define GL_TEXTURE_SWIZZLE_G 0x8E43
#define GL_TEXTURE_SWIZZLE_B 0x8E44
#define GL_TEXTURE_SWIZZLE_A 0x8E45
#define GL_TEXTURE_SWIZZLE_RGBA 0x8E46
#define GL_TIME_ELAPSED 0x88BF
#define GL_TIMESTAMP 0x8E28
#define GL_INT_2_10_10_10_REV 0x8D9F

WINGDIAPI GLboolean APIENTRY glIsSampler(GLuint sampler);
WINGDIAPI GLint APIENTRY glGetFragDataIndex(GLuint program,const GLchar *name);
WINGDIAPI void APIENTRY glBindFragDataLocationIndexed(GLuint program,GLuint colorNumber,GLuint index,const GLchar *name);
WINGDIAPI void APIENTRY glBindSampler(GLuint unit,GLuint sampler);
WINGDIAPI void APIENTRY glColorP3ui(GLenum type,GLuint color);
WINGDIAPI void APIENTRY glColorP3uiv(GLenum type,const GLuint *color);
WINGDIAPI void APIENTRY glColorP4ui(GLenum type,GLuint color);
WINGDIAPI void APIENTRY glColorP4uiv(GLenum type,const GLuint *color);
WINGDIAPI void APIENTRY glDeleteSamplers(GLsizei count,const GLuint *samplers);
WINGDIAPI void APIENTRY glGenSamplers(GLsizei count,GLuint *samplers);
WINGDIAPI void APIENTRY glGetQueryObjecti64v(GLuint id,GLenum pname,GLint64 *params);
WINGDIAPI void APIENTRY glGetQueryObjectui64v(GLuint id,GLenum pname,GLuint64 *params);
WINGDIAPI void APIENTRY glGetSamplerParameterIiv(GLuint sampler,GLenum pname,GLint *params);
WINGDIAPI void APIENTRY glGetSamplerParameterIuiv(GLuint sampler,GLenum pname,GLuint *params);
WINGDIAPI void APIENTRY glGetSamplerParameterfv(GLuint sampler,GLenum pname,GLfloat *params);
WINGDIAPI void APIENTRY glGetSamplerParameteriv(GLuint sampler,GLenum pname,GLint *params);
WINGDIAPI void APIENTRY glMultiTexCoordP1ui(GLenum texture,GLenum type,GLuint coords);
WINGDIAPI void APIENTRY glMultiTexCoordP1uiv(GLenum texture,GLenum type,const GLuint *coords);
WINGDIAPI void APIENTRY glMultiTexCoordP2ui(GLenum texture,GLenum type,GLuint coords);
WINGDIAPI void APIENTRY glMultiTexCoordP2uiv(GLenum texture,GLenum type,const GLuint *coords);
WINGDIAPI void APIENTRY glMultiTexCoordP3ui(GLenum texture,GLenum type,GLuint coords);
WINGDIAPI void APIENTRY glMultiTexCoordP3uiv(GLenum texture,GLenum type,const GLuint *coords);
WINGDIAPI void APIENTRY glMultiTexCoordP4ui(GLenum texture,GLenum type,GLuint coords);
WINGDIAPI void APIENTRY glMultiTexCoordP4uiv(GLenum texture,GLenum type,const GLuint *coords);
WINGDIAPI void APIENTRY glNormalP3ui(GLenum type,GLuint coords);
WINGDIAPI void APIENTRY glNormalP3uiv(GLenum type,const GLuint *coords);
WINGDIAPI void APIENTRY glQueryCounter(GLuint id,GLenum target);
WINGDIAPI void APIENTRY glSamplerParameterIiv(GLuint sampler,GLenum pname,const GLint *param);
WINGDIAPI void APIENTRY glSamplerParameterIuiv(GLuint sampler,GLenum pname,const GLuint *param);
WINGDIAPI void APIENTRY glSamplerParameterf(GLuint sampler,GLenum pname,GLfloat param);
WINGDIAPI void APIENTRY glSamplerParameterfv(GLuint sampler,GLenum pname,const GLfloat *param);
WINGDIAPI void APIENTRY glSamplerParameteri(GLuint sampler,GLenum pname,GLint param);
WINGDIAPI void APIENTRY glSamplerParameteriv(GLuint sampler,GLenum pname,const GLint *param);
WINGDIAPI void APIENTRY glSecondaryColorP3ui(GLenum type,GLuint color);
WINGDIAPI void APIENTRY glSecondaryColorP3uiv(GLenum type,const GLuint *color);
WINGDIAPI void APIENTRY glTexCoordP1ui(GLenum type,GLuint coords);
WINGDIAPI void APIENTRY glTexCoordP1uiv(GLenum type,const GLuint *coords);
WINGDIAPI void APIENTRY glTexCoordP2ui(GLenum type,GLuint coords);
WINGDIAPI void APIENTRY glTexCoordP2uiv(GLenum type,const GLuint *coords);
WINGDIAPI void APIENTRY glTexCoordP3ui(GLenum type,GLuint coords);
WINGDIAPI void APIENTRY glTexCoordP3uiv(GLenum type,const GLuint *coords);
WINGDIAPI void APIENTRY glTexCoordP4ui(GLenum type,GLuint coords);
WINGDIAPI void APIENTRY glTexCoordP4uiv(GLenum type,const GLuint *coords);
WINGDIAPI void APIENTRY glVertexAttribDivisor(GLuint index,GLuint divisor);
WINGDIAPI void APIENTRY glVertexAttribP1ui(GLuint index,GLenum type,GLboolean normalized,GLuint value);
WINGDIAPI void APIENTRY glVertexAttribP1uiv(GLuint index,GLenum type,GLboolean normalized,const GLuint *value);
WINGDIAPI void APIENTRY glVertexAttribP2ui(GLuint index,GLenum type,GLboolean normalized,GLuint value);
WINGDIAPI void APIENTRY glVertexAttribP2uiv(GLuint index,GLenum type,GLboolean normalized,const GLuint *value);
WINGDIAPI void APIENTRY glVertexAttribP3ui(GLuint index,GLenum type,GLboolean normalized,GLuint value);
WINGDIAPI void APIENTRY glVertexAttribP3uiv(GLuint index,GLenum type,GLboolean normalized,const GLuint *value);
WINGDIAPI void APIENTRY glVertexAttribP4ui(GLuint index,GLenum type,GLboolean normalized,GLuint value);
WINGDIAPI void APIENTRY glVertexAttribP4uiv(GLuint index,GLenum type,GLboolean normalized,const GLuint *value);
WINGDIAPI void APIENTRY glVertexP2ui(GLenum type,GLuint value);
WINGDIAPI void APIENTRY glVertexP2uiv(GLenum type,const GLuint *value);
WINGDIAPI void APIENTRY glVertexP3ui(GLenum type,GLuint value);
WINGDIAPI void APIENTRY glVertexP3uiv(GLenum type,const GLuint *value);
WINGDIAPI void APIENTRY glVertexP4ui(GLenum type,GLuint value);
WINGDIAPI void APIENTRY glVertexP4uiv(GLenum type,const GLuint *value);

// OpenGL 4.0
#define GL_VERSION_4_0 1
#define GL_SAMPLE_SHADING 0x8C36
#define GL_MIN_SAMPLE_SHADING_VALUE 0x8C37
#define GL_MIN_PROGRAM_TEXTURE_GATHER_OFFSET 0x8E5E
#define GL_MAX_PROGRAM_TEXTURE_GATHER_OFFSET 0x8E5F
#define GL_TEXTURE_CUBE_MAP_ARRAY 0x9009
#define GL_TEXTURE_BINDING_CUBE_MAP_ARRAY 0x900A
#define GL_PROXY_TEXTURE_CUBE_MAP_ARRAY 0x900B
#define GL_SAMPLER_CUBE_MAP_ARRAY 0x900C
#define GL_SAMPLER_CUBE_MAP_ARRAY_SHADOW 0x900D
#define GL_INT_SAMPLER_CUBE_MAP_ARRAY 0x900E
#define GL_UNSIGNED_INT_SAMPLER_CUBE_MAP_ARRAY 0x900F
#define GL_DRAW_INDIRECT_BUFFER 0x8F3F
#define GL_DRAW_INDIRECT_BUFFER_BINDING 0x8F43
#define GL_GEOMETRY_SHADER_INVOCATIONS 0x887F
#define GL_MAX_GEOMETRY_SHADER_INVOCATIONS 0x8E5A
#define GL_MIN_FRAGMENT_INTERPOLATION_OFFSET 0x8E5B
#define GL_MAX_FRAGMENT_INTERPOLATION_OFFSET 0x8E5C
#define GL_FRAGMENT_INTERPOLATION_OFFSET_BITS 0x8E5D
#define GL_MAX_VERTEX_STREAMS 0x8E71
#define GL_DOUBLE_VEC2 0x8FFC
#define GL_DOUBLE_VEC3 0x8FFD
#define GL_DOUBLE_VEC4 0x8FFE
#define GL_DOUBLE_MAT2 0x8F46
#define GL_DOUBLE_MAT3 0x8F47
#define GL_DOUBLE_MAT4 0x8F48
#define GL_ACTIVE_SUBROUTINES 0x8DE5
#define GL_ACTIVE_SUBROUTINE_UNIFORMS 0x8DE6
#define GL_ACTIVE_SUBROUTINE_UNIFORM_LOCATIONS 0x8E47
#define GL_ACTIVE_SUBROUTINE_MAX_LENGTH 0x8E48
#define GL_ACTIVE_SUBROUTINE_UNIFORM_MAX_LENGTH 0x8E49
#define GL_MAX_SUBROUTINES 0x8DE7
#define GL_MAX_SUBROUTINE_UNIFORM_LOCATIONS 0x8DE8
#define GL_NUM_COMPATIBLE_SUBROUTINES 0x8E4A
#define GL_COMPATIBLE_SUBROUTINES 0x8E4B
#define GL_PATCHES 0x000E
#define GL_PATCH_VERTICES 0x8E72
#define GL_PATCH_DEFAULT_INNER_LEVEL 0x8E73
#define GL_PATCH_DEFAULT_OUTER_LEVEL 0x8E74
#define GL_TESS_CONTROL_OUTPUT_VERTICES 0x8E75
#define GL_TESS_GEN_MODE 0x8E76
#define GL_TESS_GEN_SPACING 0x8E77
#define GL_TESS_GEN_VERTEX_ORDER 0x8E78
#define GL_TESS_GEN_POINT_MODE 0x8E79
#define GL_ISOLINES 0x8E7A
#define GL_FRACTIONAL_ODD 0x8E7B
#define GL_FRACTIONAL_EVEN 0x8E7C
#define GL_MAX_PATCH_VERTICES 0x8E7D
#define GL_MAX_TESS_GEN_LEVEL 0x8E7E
#define GL_MAX_TESS_CONTROL_UNIFORM_COMPONENTS 0x8E7F
#define GL_MAX_TESS_EVALUATION_UNIFORM_COMPONENTS 0x8E80
#define GL_MAX_TESS_CONTROL_TEXTURE_IMAGE_UNITS 0x8E81
#define GL_MAX_TESS_EVALUATION_TEXTURE_IMAGE_UNITS 0x8E82
#define GL_MAX_TESS_CONTROL_OUTPUT_COMPONENTS 0x8E83
#define GL_MAX_TESS_PATCH_COMPONENTS 0x8E84
#define GL_MAX_TESS_CONTROL_TOTAL_OUTPUT_COMPONENTS 0x8E85
#define GL_MAX_TESS_EVALUATION_OUTPUT_COMPONENTS 0x8E86
#define GL_MAX_TESS_CONTROL_UNIFORM_BLOCKS 0x8E89
#define GL_MAX_TESS_EVALUATION_UNIFORM_BLOCKS 0x8E8A
#define GL_MAX_TESS_CONTROL_INPUT_COMPONENTS 0x886C
#define GL_MAX_TESS_EVALUATION_INPUT_COMPONENTS 0x886D
#define GL_MAX_COMBINED_TESS_CONTROL_UNIFORM_COMPONENTS 0x8E1E
#define GL_MAX_COMBINED_TESS_EVALUATION_UNIFORM_COMPONENTS 0x8E1F
#define GL_UNIFORM_BLOCK_REFERENCED_BY_TESS_CONTROL_SHADER 0x84F0
#define GL_UNIFORM_BLOCK_REFERENCED_BY_TESS_EVALUATION_SHADER 0x84F1
#define GL_TESS_EVALUATION_SHADER 0x8E87
#define GL_TESS_CONTROL_SHADER 0x8E88
#define GL_TRANSFORM_FEEDBACK 0x8E22
#define GL_TRANSFORM_FEEDBACK_BUFFER_PAUSED 0x8E23
#define GL_TRANSFORM_FEEDBACK_BUFFER_ACTIVE 0x8E24
#define GL_TRANSFORM_FEEDBACK_BINDING 0x8E25
#define GL_MAX_TRANSFORM_FEEDBACK_BUFFERS 0x8E70

WINGDIAPI GLboolean APIENTRY glIsTransformFeedback(GLuint id);
WINGDIAPI GLint APIENTRY glGetSubroutineUniformLocation(GLuint program,GLenum shadertype,const GLchar *name);
WINGDIAPI GLuint APIENTRY glGetSubroutineIndex(GLuint program,GLenum shadertype,const GLchar *name);
WINGDIAPI void APIENTRY glBeginQueryIndexed(GLenum target,GLuint index,GLuint id);
WINGDIAPI void APIENTRY glBindTransformFeedback(GLenum target,GLuint id);
WINGDIAPI void APIENTRY glBlendEquationSeparatei(GLuint buf,GLenum modeRGB,GLenum modeAlpha);
WINGDIAPI void APIENTRY glBlendEquationi(GLuint buf,GLenum mode);
WINGDIAPI void APIENTRY glBlendFuncSeparatei(GLuint buf,GLenum srcRGB,GLenum dstRGB,GLenum srcAlpha,GLenum dstAlpha);
WINGDIAPI void APIENTRY glBlendFunci(GLuint buf,GLenum src,GLenum dst);
WINGDIAPI void APIENTRY glDeleteTransformFeedbacks(GLsizei n,const GLuint *ids);
WINGDIAPI void APIENTRY glDrawArraysIndirect(GLenum mode,const GLvoid *indirect);
WINGDIAPI void APIENTRY glDrawElementsIndirect(GLenum mode,GLenum type,const GLvoid *indirect);
WINGDIAPI void APIENTRY glDrawTransformFeedback(GLenum mode,GLuint id);
WINGDIAPI void APIENTRY glDrawTransformFeedbackStream(GLenum mode,GLuint id,GLuint stream);
WINGDIAPI void APIENTRY glEndQueryIndexed(GLenum target,GLuint index);
WINGDIAPI void APIENTRY glGenTransformFeedbacks(GLsizei n,GLuint *ids);
WINGDIAPI void APIENTRY glGetActiveSubroutineName(GLuint program,GLenum shadertype,GLuint index,GLsizei bufSize,GLsizei *length,GLchar *name);
WINGDIAPI void APIENTRY glGetActiveSubroutineUniformName(GLuint program,GLenum shadertype,GLuint index,GLsizei bufSize,GLsizei *length,GLchar *name);
WINGDIAPI void APIENTRY glGetActiveSubroutineUniformiv(GLuint program,GLenum shadertype,GLuint index,GLenum pname,GLint *values);
WINGDIAPI void APIENTRY glGetProgramStageiv(GLuint program,GLenum shadertype,GLenum pname,GLint *values);
WINGDIAPI void APIENTRY glGetQueryIndexediv(GLenum target,GLuint index,GLenum pname,GLint *params);
WINGDIAPI void APIENTRY glGetUniformSubroutineuiv(GLenum shadertype,GLint location,GLuint *params);
WINGDIAPI void APIENTRY glGetUniformdv(GLuint program,GLint location,GLdouble *params);
WINGDIAPI void APIENTRY glMinSampleShading(GLfloat value);
WINGDIAPI void APIENTRY glPatchParameterfv(GLenum pname,const GLfloat *values);
WINGDIAPI void APIENTRY glPatchParameteri(GLenum pname,GLint value);
WINGDIAPI void APIENTRY glPauseTransformFeedback(void);
WINGDIAPI void APIENTRY glResumeTransformFeedback(void);
WINGDIAPI void APIENTRY glUniform1d(GLint location,GLdouble x);
WINGDIAPI void APIENTRY glUniform1dv(GLint location,GLsizei count,const GLdouble *value);
WINGDIAPI void APIENTRY glUniform2d(GLint location,GLdouble x,GLdouble y);
WINGDIAPI void APIENTRY glUniform2dv(GLint location,GLsizei count,const GLdouble *value);
WINGDIAPI void APIENTRY glUniform3d(GLint location,GLdouble x,GLdouble y,GLdouble z);
WINGDIAPI void APIENTRY glUniform3dv(GLint location,GLsizei count,const GLdouble *value);
WINGDIAPI void APIENTRY glUniform4d(GLint location,GLdouble x,GLdouble y,GLdouble z,GLdouble w);
WINGDIAPI void APIENTRY glUniform4dv(GLint location,GLsizei count,const GLdouble *value);
WINGDIAPI void APIENTRY glUniformMatrix2dv(GLint location,GLsizei count,GLboolean transpose,const GLdouble *value);
WINGDIAPI void APIENTRY glUniformMatrix2x3dv(GLint location,GLsizei count,GLboolean transpose,const GLdouble *value);
WINGDIAPI void APIENTRY glUniformMatrix2x4dv(GLint location,GLsizei count,GLboolean transpose,const GLdouble *value);
WINGDIAPI void APIENTRY glUniformMatrix3dv(GLint location,GLsizei count,GLboolean transpose,const GLdouble *value);
WINGDIAPI void APIENTRY glUniformMatrix3x2dv(GLint location,GLsizei count,GLboolean transpose,const GLdouble *value);
WINGDIAPI void APIENTRY glUniformMatrix3x4dv(GLint location,GLsizei count,GLboolean transpose,const GLdouble *value);
WINGDIAPI void APIENTRY glUniformMatrix4dv(GLint location,GLsizei count,GLboolean transpose,const GLdouble *value);
WINGDIAPI void APIENTRY glUniformMatrix4x2dv(GLint location,GLsizei count,GLboolean transpose,const GLdouble *value);
WINGDIAPI void APIENTRY glUniformMatrix4x3dv(GLint location,GLsizei count,GLboolean transpose,const GLdouble *value);
WINGDIAPI void APIENTRY glUniformSubroutinesuiv(GLenum shadertype,GLsizei count,const GLuint *indices);

// OpenGL 4.1
#define GL_VERSION_4_1 1
#define GL_FIXED 0x140C
#define GL_IMPLEMENTATION_COLOR_READ_TYPE 0x8B9A
#define GL_IMPLEMENTATION_COLOR_READ_FORMAT 0x8B9B
#define GL_LOW_FLOAT 0x8DF0
#define GL_MEDIUM_FLOAT 0x8DF1
#define GL_HIGH_FLOAT 0x8DF2
#define GL_LOW_INT 0x8DF3
#define GL_MEDIUM_INT 0x8DF4
#define GL_HIGH_INT 0x8DF5
#define GL_SHADER_COMPILER 0x8DFA
#define GL_SHADER_BINARY_FORMATS 0x8DF8
#define GL_NUM_SHADER_BINARY_FORMATS 0x8DF9
#define GL_MAX_VERTEX_UNIFORM_VECTORS 0x8DFB
#define GL_MAX_VARYING_VECTORS 0x8DFC
#define GL_MAX_FRAGMENT_UNIFORM_VECTORS 0x8DFD
#define GL_RGB565 0x8D62
#define GL_PROGRAM_BINARY_RETRIEVABLE_HINT 0x8257
#define GL_PROGRAM_BINARY_LENGTH 0x8741
#define GL_NUM_PROGRAM_BINARY_FORMATS 0x87FE
#define GL_PROGRAM_BINARY_FORMATS 0x87FF
#define GL_VERTEX_SHADER_BIT 1
#define GL_FRAGMENT_SHADER_BIT 0x0002
#define GL_GEOMETRY_SHADER_BIT 0x0004
#define GL_TESS_CONTROL_SHADER_BIT 0x0008
#define GL_TESS_EVALUATION_SHADER_BIT 0x0010
#define GL_ALL_SHADER_BITS 0xFFFFFFFF
#define GL_PROGRAM_SEPARABLE 0x8258
#define GL_ACTIVE_PROGRAM 0x8259
#define GL_PROGRAM_PIPELINE_BINDING 0x825A
#define GL_MAX_VIEWPORTS 0x825B
#define GL_VIEWPORT_SUBPIXEL_BITS 0x825C
#define GL_VIEWPORT_BOUNDS_RANGE 0x825D
#define GL_LAYER_PROVOKING_VERTEX 0x825E
#define GL_VIEWPORT_INDEX_PROVOKING_VERTEX 0x825F
#define GL_UNDEFINED_VERTEX 0x8260

WINGDIAPI GLboolean APIENTRY glIsProgramPipeline(GLuint pipeline);
WINGDIAPI GLuint APIENTRY glCreateShaderProgramv(GLenum type,GLsizei count,const GLchar **strings);
WINGDIAPI void APIENTRY glActiveShaderProgram(GLuint pipeline,GLuint program);
WINGDIAPI void APIENTRY glBindProgramPipeline(GLuint pipeline);
WINGDIAPI void APIENTRY glClearDepthf(GLfloat d);
WINGDIAPI void APIENTRY glDeleteProgramPipelines(GLsizei n,const GLuint *pipelines);
WINGDIAPI void APIENTRY glDepthRangeArrayv(GLuint first,GLsizei count,const GLdouble *v);
WINGDIAPI void APIENTRY glDepthRangeIndexed(GLuint index,GLdouble n,GLdouble f);
WINGDIAPI void APIENTRY glDepthRangef(GLfloat n,GLfloat f);
WINGDIAPI void APIENTRY glGenProgramPipelines(GLsizei n,GLuint *pipelines);
WINGDIAPI void APIENTRY glGetDoublei_v(GLenum target,GLuint index,GLdouble *data);
WINGDIAPI void APIENTRY glGetFloati_v(GLenum target,GLuint index,GLfloat *data);
WINGDIAPI void APIENTRY glGetProgramBinary(GLuint program,GLsizei bufSize,GLsizei *length,GLenum *binaryFormat,GLvoid *binary);
WINGDIAPI void APIENTRY glGetProgramPipelineInfoLog(GLuint pipeline,GLsizei bufSize,GLsizei *length,GLchar *infoLog);
WINGDIAPI void APIENTRY glGetProgramPipelineiv(GLuint pipeline,GLenum pname,GLint *params);
WINGDIAPI void APIENTRY glGetShaderPrecisionFormat(GLenum shadertype,GLenum precisiontype,GLint *range,GLint *precision);
WINGDIAPI void APIENTRY glGetVertexAttribLdv(GLuint index,GLenum pname,GLdouble *params);
WINGDIAPI void APIENTRY glProgramBinary(GLuint program,GLenum binaryFormat,const GLvoid *binary,GLsizei length);
WINGDIAPI void APIENTRY glProgramParameteri(GLuint program,GLenum pname,GLint value);
WINGDIAPI void APIENTRY glProgramUniform1d(GLuint program,GLint location,GLdouble v0);
WINGDIAPI void APIENTRY glProgramUniform1dv(GLuint program,GLint location,GLsizei count,const GLdouble *value);
WINGDIAPI void APIENTRY glProgramUniform1f(GLuint program,GLint location,GLfloat v0);
WINGDIAPI void APIENTRY glProgramUniform1fv(GLuint program,GLint location,GLsizei count,const GLfloat *value);
WINGDIAPI void APIENTRY glProgramUniform1i(GLuint program,GLint location,GLint v0);
WINGDIAPI void APIENTRY glProgramUniform1iv(GLuint program,GLint location,GLsizei count,const GLint *value);
WINGDIAPI void APIENTRY glProgramUniform1ui(GLuint program,GLint location,GLuint v0);
WINGDIAPI void APIENTRY glProgramUniform1uiv(GLuint program,GLint location,GLsizei count,const GLuint *value);
WINGDIAPI void APIENTRY glProgramUniform2d(GLuint program,GLint location,GLdouble v0,GLdouble v1);
WINGDIAPI void APIENTRY glProgramUniform2dv(GLuint program,GLint location,GLsizei count,const GLdouble *value);
WINGDIAPI void APIENTRY glProgramUniform2f(GLuint program,GLint location,GLfloat v0,GLfloat v1);
WINGDIAPI void APIENTRY glProgramUniform2fv(GLuint program,GLint location,GLsizei count,const GLfloat *value);
WINGDIAPI void APIENTRY glProgramUniform2i(GLuint program,GLint location,GLint v0,GLint v1);
WINGDIAPI void APIENTRY glProgramUniform2iv(GLuint program,GLint location,GLsizei count,const GLint *value);
WINGDIAPI void APIENTRY glProgramUniform2ui(GLuint program,GLint location,GLuint v0,GLuint v1);
WINGDIAPI void APIENTRY glProgramUniform2uiv(GLuint program,GLint location,GLsizei count,const GLuint *value);
WINGDIAPI void APIENTRY glProgramUniform3d(GLuint program,GLint location,GLdouble v0,GLdouble v1,GLdouble v2);
WINGDIAPI void APIENTRY glProgramUniform3dv(GLuint program,GLint location,GLsizei count,const GLdouble *value);
WINGDIAPI void APIENTRY glProgramUniform3f(GLuint program,GLint location,GLfloat v0,GLfloat v1,GLfloat v2);
WINGDIAPI void APIENTRY glProgramUniform3fv(GLuint program,GLint location,GLsizei count,const GLfloat *value);
WINGDIAPI void APIENTRY glProgramUniform3i(GLuint program,GLint location,GLint v0,GLint v1,GLint v2);
WINGDIAPI void APIENTRY glProgramUniform3iv(GLuint program,GLint location,GLsizei count,const GLint *value);
WINGDIAPI void APIENTRY glProgramUniform3ui(GLuint program,GLint location,GLuint v0,GLuint v1,GLuint v2);
WINGDIAPI void APIENTRY glProgramUniform3uiv(GLuint program,GLint location,GLsizei count,const GLuint *value);
WINGDIAPI void APIENTRY glProgramUniform4d(GLuint program,GLint location,GLdouble v0,GLdouble v1,GLdouble v2,GLdouble v3);
WINGDIAPI void APIENTRY glProgramUniform4dv(GLuint program,GLint location,GLsizei count,const GLdouble *value);
WINGDIAPI void APIENTRY glProgramUniform4f(GLuint program,GLint location,GLfloat v0,GLfloat v1,GLfloat v2,GLfloat v3);
WINGDIAPI void APIENTRY glProgramUniform4fv(GLuint program,GLint location,GLsizei count,const GLfloat *value);
WINGDIAPI void APIENTRY glProgramUniform4i(GLuint program,GLint location,GLint v0,GLint v1,GLint v2,GLint v3);
WINGDIAPI void APIENTRY glProgramUniform4iv(GLuint program,GLint location,GLsizei count,const GLint *value);
WINGDIAPI void APIENTRY glProgramUniform4ui(GLuint program,GLint location,GLuint v0,GLuint v1,GLuint v2,GLuint v3);
WINGDIAPI void APIENTRY glProgramUniform4uiv(GLuint program,GLint location,GLsizei count,const GLuint *value);
WINGDIAPI void APIENTRY glProgramUniformMatrix2dv(GLuint program,GLint location,GLsizei count,GLboolean transpose,const GLdouble *value);
WINGDIAPI void APIENTRY glProgramUniformMatrix2fv(GLuint program,GLint location,GLsizei count,GLboolean transpose,const GLfloat *value);
WINGDIAPI void APIENTRY glProgramUniformMatrix2x3dv(GLuint program,GLint location,GLsizei count,GLboolean transpose,const GLdouble *value);
WINGDIAPI void APIENTRY glProgramUniformMatrix2x3fv(GLuint program,GLint location,GLsizei count,GLboolean transpose,const GLfloat *value);
WINGDIAPI void APIENTRY glProgramUniformMatrix2x4dv(GLuint program,GLint location,GLsizei count,GLboolean transpose,const GLdouble *value);
WINGDIAPI void APIENTRY glProgramUniformMatrix2x4fv(GLuint program,GLint location,GLsizei count,GLboolean transpose,const GLfloat *value);
WINGDIAPI void APIENTRY glProgramUniformMatrix3dv(GLuint program,GLint location,GLsizei count,GLboolean transpose,const GLdouble *value);
WINGDIAPI void APIENTRY glProgramUniformMatrix3fv(GLuint program,GLint location,GLsizei count,GLboolean transpose,const GLfloat *value);
WINGDIAPI void APIENTRY glProgramUniformMatrix3x2dv(GLuint program,GLint location,GLsizei count,GLboolean transpose,const GLdouble *value);
WINGDIAPI void APIENTRY glProgramUniformMatrix3x2fv(GLuint program,GLint location,GLsizei count,GLboolean transpose,const GLfloat *value);
WINGDIAPI void APIENTRY glProgramUniformMatrix3x4dv(GLuint program,GLint location,GLsizei count,GLboolean transpose,const GLdouble *value);
WINGDIAPI void APIENTRY glProgramUniformMatrix3x4fv(GLuint program,GLint location,GLsizei count,GLboolean transpose,const GLfloat *value);
WINGDIAPI void APIENTRY glProgramUniformMatrix4dv(GLuint program,GLint location,GLsizei count,GLboolean transpose,const GLdouble *value);
WINGDIAPI void APIENTRY glProgramUniformMatrix4fv(GLuint program,GLint location,GLsizei count,GLboolean transpose,const GLfloat *value);
WINGDIAPI void APIENTRY glProgramUniformMatrix4x2dv(GLuint program,GLint location,GLsizei count,GLboolean transpose,const GLdouble *value);
WINGDIAPI void APIENTRY glProgramUniformMatrix4x2fv(GLuint program,GLint location,GLsizei count,GLboolean transpose,const GLfloat *value);
WINGDIAPI void APIENTRY glProgramUniformMatrix4x3dv(GLuint program,GLint location,GLsizei count,GLboolean transpose,const GLdouble *value);
WINGDIAPI void APIENTRY glProgramUniformMatrix4x3fv(GLuint program,GLint location,GLsizei count,GLboolean transpose,const GLfloat *value);
WINGDIAPI void APIENTRY glReleaseShaderCompiler(void);
WINGDIAPI void APIENTRY glScissorArrayv(GLuint first,GLsizei count,const GLint *v);
WINGDIAPI void APIENTRY glScissorIndexed(GLuint index,GLint left,GLint bottom,GLsizei width,GLsizei height);
WINGDIAPI void APIENTRY glScissorIndexedv(GLuint index,const GLint *v);
WINGDIAPI void APIENTRY glShaderBinary(GLsizei count,const GLuint *shaders,GLenum binaryFormat,const GLvoid *binary,GLsizei length);
WINGDIAPI void APIENTRY glUseProgramStages(GLuint pipeline,GLbitfield stages,GLuint program);
WINGDIAPI void APIENTRY glValidateProgramPipeline(GLuint pipeline);
WINGDIAPI void APIENTRY glVertexAttribL1d(GLuint index,GLdouble x);
WINGDIAPI void APIENTRY glVertexAttribL1dv(GLuint index,const GLdouble *v);
WINGDIAPI void APIENTRY glVertexAttribL2d(GLuint index,GLdouble x,GLdouble y);
WINGDIAPI void APIENTRY glVertexAttribL2dv(GLuint index,const GLdouble *v);
WINGDIAPI void APIENTRY glVertexAttribL3d(GLuint index,GLdouble x,GLdouble y,GLdouble z);
WINGDIAPI void APIENTRY glVertexAttribL3dv(GLuint index,const GLdouble *v);
WINGDIAPI void APIENTRY glVertexAttribL4d(GLuint index,GLdouble x,GLdouble y,GLdouble z,GLdouble w);
WINGDIAPI void APIENTRY glVertexAttribL4dv(GLuint index,const GLdouble *v);
WINGDIAPI void APIENTRY glVertexAttribLPointer(GLuint index,GLint size,GLenum type,GLsizei stride,const GLvoid *pointer);
WINGDIAPI void APIENTRY glViewportArrayv(GLuint first,GLsizei count,const GLfloat *v);
WINGDIAPI void APIENTRY glViewportIndexedf(GLuint index,GLfloat x,GLfloat y,GLfloat w,GLfloat h);
WINGDIAPI void APIENTRY glViewportIndexedfv(GLuint index,const GLfloat *v);

// OpenGL 4.2
#define GL_VERSION_4_2 1
#define GL_COPY_READ_BUFFER_BINDING 0x8F36
#define GL_COPY_WRITE_BUFFER_BINDING 0x8F37
#define GL_TRANSFORM_FEEDBACK_ACTIVE 0x8E24
#define GL_TRANSFORM_FEEDBACK_PAUSED 0x8E23
#define GL_UNPACK_COMPRESSED_BLOCK_WIDTH 0x9127
#define GL_UNPACK_COMPRESSED_BLOCK_HEIGHT 0x9128
#define GL_UNPACK_COMPRESSED_BLOCK_DEPTH 0x9129
#define GL_UNPACK_COMPRESSED_BLOCK_SIZE 0x912A
#define GL_PACK_COMPRESSED_BLOCK_WIDTH 0x912B
#define GL_PACK_COMPRESSED_BLOCK_HEIGHT 0x912C
#define GL_PACK_COMPRESSED_BLOCK_DEPTH 0x912D
#define GL_PACK_COMPRESSED_BLOCK_SIZE 0x912E
#define GL_NUM_SAMPLE_COUNTS 0x9380
#define GL_MIN_MAP_BUFFER_ALIGNMENT 0x90BC
#define GL_ATOMIC_COUNTER_BUFFER 0x92C0
#define GL_ATOMIC_COUNTER_BUFFER_BINDING 0x92C1
#define GL_ATOMIC_COUNTER_BUFFER_START 0x92C2
#define GL_ATOMIC_COUNTER_BUFFER_SIZE 0x92C3
#define GL_ATOMIC_COUNTER_BUFFER_DATA_SIZE 0x92C4
#define GL_ATOMIC_COUNTER_BUFFER_ACTIVE_ATOMIC_COUNTERS 0x92C5
#define GL_ATOMIC_COUNTER_BUFFER_ACTIVE_ATOMIC_COUNTER_INDICES 0x92C6
#define GL_ATOMIC_COUNTER_BUFFER_REFERENCED_BY_VERTEX_SHADER 0x92C7
#define GL_ATOMIC_COUNTER_BUFFER_REFERENCED_BY_TESS_CONTROL_SHADER 0x92C8
#define GL_ATOMIC_COUNTER_BUFFER_REFERENCED_BY_TESS_EVALUATION_SHADER 0x92C9
#define GL_ATOMIC_COUNTER_BUFFER_REFERENCED_BY_GEOMETRY_SHADER 0x92CA
#define GL_ATOMIC_COUNTER_BUFFER_REFERENCED_BY_FRAGMENT_SHADER 0x92CB
#define GL_MAX_VERTEX_ATOMIC_COUNTER_BUFFERS 0x92CC
#define GL_MAX_TESS_CONTROL_ATOMIC_COUNTER_BUFFERS 0x92CD
#define GL_MAX_TESS_EVALUATION_ATOMIC_COUNTER_BUFFERS 0x92CE
#define GL_MAX_GEOMETRY_ATOMIC_COUNTER_BUFFERS 0x92CF
#define GL_MAX_FRAGMENT_ATOMIC_COUNTER_BUFFERS 0x92D0
#define GL_MAX_COMBINED_ATOMIC_COUNTER_BUFFERS 0x92D1
#define GL_MAX_VERTEX_ATOMIC_COUNTERS 0x92D2
#define GL_MAX_TESS_CONTROL_ATOMIC_COUNTERS 0x92D3
#define GL_MAX_TESS_EVALUATION_ATOMIC_COUNTERS 0x92D4
#define GL_MAX_GEOMETRY_ATOMIC_COUNTERS 0x92D5
#define GL_MAX_FRAGMENT_ATOMIC_COUNTERS 0x92D6
#define GL_MAX_COMBINED_ATOMIC_COUNTERS 0x92D7
#define GL_MAX_ATOMIC_COUNTER_BUFFER_SIZE 0x92D8
#define GL_MAX_ATOMIC_COUNTER_BUFFER_BINDINGS 0x92DC
#define GL_ACTIVE_ATOMIC_COUNTER_BUFFERS 0x92D9
#define GL_UNIFORM_ATOMIC_COUNTER_BUFFER_INDEX 0x92DA
#define GL_UNSIGNED_INT_ATOMIC_COUNTER 0x92DB
#define GL_VERTEX_ATTRIB_ARRAY_BARRIER_BIT 1
#define GL_ELEMENT_ARRAY_BARRIER_BIT 0x0002
#define GL_UNIFORM_BARRIER_BIT 0x0004
#define GL_TEXTURE_FETCH_BARRIER_BIT 0x0008
#define GL_SHADER_IMAGE_ACCESS_BARRIER_BIT 0x0020
#define GL_COMMAND_BARRIER_BIT 0x0040
#define GL_PIXEL_BUFFER_BARRIER_BIT 0x0080
#define GL_TEXTURE_UPDATE_BARRIER_BIT 0x0100
#define GL_BUFFER_UPDATE_BARRIER_BIT 0x0200
#define GL_FRAMEBUFFER_BARRIER_BIT 0x0400
#define GL_TRANSFORM_FEEDBACK_BARRIER_BIT 0x0800
#define GL_ATOMIC_COUNTER_BARRIER_BIT 0x1000
#define GL_ALL_BARRIER_BITS 0xFFFFFFFF
#define GL_MAX_IMAGE_UNITS 0x8F38
#define GL_MAX_COMBINED_IMAGE_UNITS_AND_FRAGMENT_OUTPUTS 0x8F39
#define GL_IMAGE_BINDING_NAME 0x8F3A
#define GL_IMAGE_BINDING_LEVEL 0x8F3B
#define GL_IMAGE_BINDING_LAYERED 0x8F3C
#define GL_IMAGE_BINDING_LAYER 0x8F3D
#define GL_IMAGE_BINDING_ACCESS 0x8F3E
#define GL_IMAGE_1D 0x904C
#define GL_IMAGE_2D 0x904D
#define GL_IMAGE_3D 0x904E
#define GL_IMAGE_2D_RECT 0x904F
#define GL_IMAGE_CUBE 0x9050
#define GL_IMAGE_BUFFER 0x9051
#define GL_IMAGE_1D_ARRAY 0x9052
#define GL_IMAGE_2D_ARRAY 0x9053
#define GL_IMAGE_CUBE_MAP_ARRAY 0x9054
#define GL_IMAGE_2D_MULTISAMPLE 0x9055
#define GL_IMAGE_2D_MULTISAMPLE_ARRAY 0x9056
#define GL_INT_IMAGE_1D 0x9057
#define GL_INT_IMAGE_2D 0x9058
#define GL_INT_IMAGE_3D 0x9059
#define GL_INT_IMAGE_2D_RECT 0x905A
#define GL_INT_IMAGE_CUBE 0x905B
#define GL_INT_IMAGE_BUFFER 0x905C
#define GL_INT_IMAGE_1D_ARRAY 0x905D
#define GL_INT_IMAGE_2D_ARRAY 0x905E
#define GL_INT_IMAGE_CUBE_MAP_ARRAY 0x905F
#define GL_INT_IMAGE_2D_MULTISAMPLE 0x9060
#define GL_INT_IMAGE_2D_MULTISAMPLE_ARRAY 0x9061
#define GL_UNSIGNED_INT_IMAGE_1D 0x9062
#define GL_UNSIGNED_INT_IMAGE_2D 0x9063
#define GL_UNSIGNED_INT_IMAGE_3D 0x9064
#define GL_UNSIGNED_INT_IMAGE_2D_RECT 0x9065
#define GL_UNSIGNED_INT_IMAGE_CUBE 0x9066
#define GL_UNSIGNED_INT_IMAGE_BUFFER 0x9067
#define GL_UNSIGNED_INT_IMAGE_1D_ARRAY 0x9068
#define GL_UNSIGNED_INT_IMAGE_2D_ARRAY 0x9069
#define GL_UNSIGNED_INT_IMAGE_CUBE_MAP_ARRAY 0x906A
#define GL_UNSIGNED_INT_IMAGE_2D_MULTISAMPLE 0x906B
#define GL_UNSIGNED_INT_IMAGE_2D_MULTISAMPLE_ARRAY 0x906C
#define GL_MAX_IMAGE_SAMPLES 0x906D
#define GL_IMAGE_BINDING_FORMAT 0x906E
#define GL_IMAGE_FORMAT_COMPATIBILITY_TYPE 0x90C7
#define GL_IMAGE_FORMAT_COMPATIBILITY_BY_SIZE 0x90C8
#define GL_IMAGE_FORMAT_COMPATIBILITY_BY_CLASS 0x90C9
#define GL_MAX_VERTEX_IMAGE_UNIFORMS 0x90CA
#define GL_MAX_TESS_CONTROL_IMAGE_UNIFORMS 0x90CB
#define GL_MAX_TESS_EVALUATION_IMAGE_UNIFORMS 0x90CC
#define GL_MAX_GEOMETRY_IMAGE_UNIFORMS 0x90CD
#define GL_MAX_FRAGMENT_IMAGE_UNIFORMS 0x90CE
#define GL_MAX_COMBINED_IMAGE_UNIFORMS 0x90CF
#define GL_COMPRESSED_RGBA_BPTC_UNORM 0x8E8C
#define GL_COMPRESSED_SRGB_ALPHA_BPTC_UNORM 0x8E8D
#define GL_COMPRESSED_RGB_BPTC_SIGNED_FLOAT 0x8E8E
#define GL_COMPRESSED_RGB_BPTC_UNSIGNED_FLOAT 0x8E8F
#define GL_TEXTURE_IMMUTABLE_FORMAT 0x912F

WINGDIAPI void APIENTRY glBindImageTexture(GLuint unit,GLuint texture,GLint level,GLboolean layered,GLint layer,GLenum access,GLenum format);
WINGDIAPI void APIENTRY glDrawArraysInstancedBaseInstance(GLenum mode,GLint first,GLsizei count,GLsizei instancecount,GLuint baseinstance);
WINGDIAPI void APIENTRY glDrawElementsInstancedBaseInstance(GLenum mode,GLsizei count,GLenum type,const GLvoid *indices,GLsizei instancecount,GLuint baseinstance);
WINGDIAPI void APIENTRY glDrawElementsInstancedBaseVertexBaseInstance(GLenum mode,GLsizei count,GLenum type,const GLvoid *indices,GLsizei instancecount,GLint basevertex,GLuint baseinstance);
WINGDIAPI void APIENTRY glDrawTransformFeedbackInstanced(GLenum mode,GLuint id,GLsizei instancecount);
WINGDIAPI void APIENTRY glDrawTransformFeedbackStreamInstanced(GLenum mode,GLuint id,GLuint stream,GLsizei instancecount);
WINGDIAPI void APIENTRY glGetActiveAtomicCounterBufferiv(GLuint program,GLuint bufferIndex,GLenum pname,GLint *params);
WINGDIAPI void APIENTRY glGetInternalformativ(GLenum target,GLenum internalformat,GLenum pname,GLsizei count,GLint *params);
WINGDIAPI void APIENTRY glMemoryBarrier(GLbitfield barriers);
WINGDIAPI void APIENTRY glTexStorage1D(GLenum target,GLsizei levels,GLenum internalformat,GLsizei width);
WINGDIAPI void APIENTRY glTexStorage2D(GLenum target,GLsizei levels,GLenum internalformat,GLsizei width,GLsizei height);
WINGDIAPI void APIENTRY glTexStorage3D(GLenum target,GLsizei levels,GLenum internalformat,GLsizei width,GLsizei height,GLsizei depth);

// OpenGL 4.3
#define GL_VERSION_4_3 1
#define GL_NUM_SHADING_LANGUAGE_VERSIONS 0x82E9
#define GL_VERTEX_ATTRIB_ARRAY_LONG 0x874E
#define GL_COMPRESSED_RGB8_ETC2 0x9274
#define GL_COMPRESSED_SRGB8_ETC2 0x9275
#define GL_COMPRESSED_RGB8_PUNCHTHROUGH_ALPHA1_ETC2 0x9276
#define GL_COMPRESSED_SRGB8_PUNCHTHROUGH_ALPHA1_ETC2 0x9277
#define GL_COMPRESSED_RGBA8_ETC2_EAC 0x9278
#define GL_COMPRESSED_SRGB8_ALPHA8_ETC2_EAC 0x9279
#define GL_COMPRESSED_R11_EAC 0x9270
#define GL_COMPRESSED_SIGNED_R11_EAC 0x9271
#define GL_COMPRESSED_RG11_EAC 0x9272
#define GL_COMPRESSED_SIGNED_RG11_EAC 0x9273
#define GL_PRIMITIVE_RESTART_FIXED_INDEX 0x8D69
#define GL_ANY_SAMPLES_PASSED_CONSERVATIVE 0x8D6A
#define GL_MAX_ELEMENT_INDEX 0x8D6B
#define GL_COMPUTE_SHADER 0x91B9
#define GL_MAX_COMPUTE_UNIFORM_BLOCKS 0x91BB
#define GL_MAX_COMPUTE_TEXTURE_IMAGE_UNITS 0x91BC
#define GL_MAX_COMPUTE_IMAGE_UNIFORMS 0x91BD
#define GL_MAX_COMPUTE_SHARED_MEMORY_SIZE 0x8262
#define GL_MAX_COMPUTE_UNIFORM_COMPONENTS 0x8263
#define GL_MAX_COMPUTE_ATOMIC_COUNTER_BUFFERS 0x8264
#define GL_MAX_COMPUTE_ATOMIC_COUNTERS 0x8265
#define GL_MAX_COMBINED_COMPUTE_UNIFORM_COMPONENTS 0x8266
#define GL_MAX_COMPUTE_WORK_GROUP_INVOCATIONS 0x90EB
#define GL_MAX_COMPUTE_WORK_GROUP_COUNT 0x91BE
#define GL_MAX_COMPUTE_WORK_GROUP_SIZE 0x91BF
#define GL_COMPUTE_WORK_GROUP_SIZE 0x8267
#define GL_UNIFORM_BLOCK_REFERENCED_BY_COMPUTE_SHADER 0x90EC
#define GL_ATOMIC_COUNTER_BUFFER_REFERENCED_BY_COMPUTE_SHADER 0x90ED
#define GL_DISPATCH_INDIRECT_BUFFER 0x90EE
#define GL_DISPATCH_INDIRECT_BUFFER_BINDING 0x90EF
#define GL_COMPUTE_SHADER_BIT 0x0020
#define GL_DEBUG_OUTPUT_SYNCHRONOUS 0x8242
#define GL_DEBUG_NEXT_LOGGED_MESSAGE_LENGTH 0x8243
#define GL_DEBUG_CALLBACK_FUNCTION 0x8244
#define GL_DEBUG_CALLBACK_USER_PARAM 0x8245
#define GL_DEBUG_SOURCE_API 0x8246
#define GL_DEBUG_SOURCE_WINDOW_SYSTEM 0x8247
#define GL_DEBUG_SOURCE_SHADER_COMPILER 0x8248
#define GL_DEBUG_SOURCE_THIRD_PARTY 0x8249
#define GL_DEBUG_SOURCE_APPLICATION 0x824A
#define GL_DEBUG_SOURCE_OTHER 0x824B
#define GL_DEBUG_TYPE_ERROR 0x824C
#define GL_DEBUG_TYPE_DEPRECATED_BEHAVIOR 0x824D
#define GL_DEBUG_TYPE_UNDEFINED_BEHAVIOR 0x824E
#define GL_DEBUG_TYPE_PORTABILITY 0x824F
#define GL_DEBUG_TYPE_PERFORMANCE 0x8250
#define GL_DEBUG_TYPE_OTHER 0x8251
#define GL_MAX_DEBUG_MESSAGE_LENGTH 0x9143
#define GL_MAX_DEBUG_LOGGED_MESSAGES 0x9144
#define GL_DEBUG_LOGGED_MESSAGES 0x9145
#define GL_DEBUG_SEVERITY_HIGH 0x9146
#define GL_DEBUG_SEVERITY_MEDIUM 0x9147
#define GL_DEBUG_SEVERITY_LOW 0x9148
#define GL_DEBUG_TYPE_MARKER 0x8268
#define GL_DEBUG_TYPE_PUSH_GROUP 0x8269
#define GL_DEBUG_TYPE_POP_GROUP 0x826A
#define GL_DEBUG_SEVERITY_NOTIFICATION 0x826B
#define GL_MAX_DEBUG_GROUP_STACK_DEPTH 0x826C
#define GL_DEBUG_GROUP_STACK_DEPTH 0x826D
#define GL_BUFFER 0x82E0
#define GL_SHADER 0x82E1
#define GL_PROGRAM 0x82E2
#define GL_QUERY 0x82E3
#define GL_PROGRAM_PIPELINE 0x82E4
#define GL_SAMPLER 0x82E6
#define GL_MAX_LABEL_LENGTH 0x82E8
#define GL_DEBUG_OUTPUT 0x92E0
#define GL_CONTEXT_FLAG_DEBUG_BIT 0x0002
#define GL_MAX_UNIFORM_LOCATIONS 0x826E
#define GL_FRAMEBUFFER_DEFAULT_WIDTH 0x9310
#define GL_FRAMEBUFFER_DEFAULT_HEIGHT 0x9311
#define GL_FRAMEBUFFER_DEFAULT_LAYERS 0x9312
#define GL_FRAMEBUFFER_DEFAULT_SAMPLES 0x9313
#define GL_FRAMEBUFFER_DEFAULT_FIXED_SAMPLE_LOCATIONS 0x9314
#define GL_MAX_FRAMEBUFFER_WIDTH 0x9315
#define GL_MAX_FRAMEBUFFER_HEIGHT 0x9316
#define GL_MAX_FRAMEBUFFER_LAYERS 0x9317
#define GL_MAX_FRAMEBUFFER_SAMPLES 0x9318
#define GL_INTERNALFORMAT_SUPPORTED 0x826F
#define GL_INTERNALFORMAT_PREFERRED 0x8270
#define GL_INTERNALFORMAT_RED_SIZE 0x8271
#define GL_INTERNALFORMAT_GREEN_SIZE 0x8272
#define GL_INTERNALFORMAT_BLUE_SIZE 0x8273
#define GL_INTERNALFORMAT_ALPHA_SIZE 0x8274
#define GL_INTERNALFORMAT_DEPTH_SIZE 0x8275
#define GL_INTERNALFORMAT_STENCIL_SIZE 0x8276
#define GL_INTERNALFORMAT_SHARED_SIZE 0x8277
#define GL_INTERNALFORMAT_RED_TYPE 0x8278
#define GL_INTERNALFORMAT_GREEN_TYPE 0x8279
#define GL_INTERNALFORMAT_BLUE_TYPE 0x827A
#define GL_INTERNALFORMAT_ALPHA_TYPE 0x827B
#define GL_INTERNALFORMAT_DEPTH_TYPE 0x827C
#define GL_INTERNALFORMAT_STENCIL_TYPE 0x827D
#define GL_MAX_WIDTH 0x827E
#define GL_MAX_HEIGHT 0x827F
#define GL_MAX_DEPTH 0x8280
#define GL_MAX_LAYERS 0x8281
#define GL_MAX_COMBINED_DIMENSIONS 0x8282
#define GL_COLOR_COMPONENTS 0x8283
#define GL_DEPTH_COMPONENTS 0x8284
#define GL_STENCIL_COMPONENTS 0x8285
#define GL_COLOR_RENDERABLE 0x8286
#define GL_DEPTH_RENDERABLE 0x8287
#define GL_STENCIL_RENDERABLE 0x8288
#define GL_FRAMEBUFFER_RENDERABLE 0x8289
#define GL_FRAMEBUFFER_RENDERABLE_LAYERED 0x828A
#define GL_FRAMEBUFFER_BLEND 0x828B
#define GL_READ_PIXELS 0x828C
#define GL_READ_PIXELS_FORMAT 0x828D
#define GL_READ_PIXELS_TYPE 0x828E
#define GL_TEXTURE_IMAGE_FORMAT 0x828F
#define GL_TEXTURE_IMAGE_TYPE 0x8290
#define GL_GET_TEXTURE_IMAGE_FORMAT 0x8291
#define GL_GET_TEXTURE_IMAGE_TYPE 0x8292
#define GL_MIPMAP 0x8293
#define GL_MANUAL_GENERATE_MIPMAP 0x8294
#define GL_AUTO_GENERATE_MIPMAP 0x8295
#define GL_COLOR_ENCODING 0x8296
#define GL_SRGB_READ 0x8297
#define GL_SRGB_WRITE 0x8298
#define GL_FILTER 0x829A
#define GL_VERTEX_TEXTURE 0x829B
#define GL_TESS_CONTROL_TEXTURE 0x829C
#define GL_TESS_EVALUATION_TEXTURE 0x829D
#define GL_GEOMETRY_TEXTURE 0x829E
#define GL_FRAGMENT_TEXTURE 0x829F
#define GL_COMPUTE_TEXTURE 0x82A0
#define GL_TEXTURE_SHADOW 0x82A1
#define GL_TEXTURE_GATHER 0x82A2
#define GL_TEXTURE_GATHER_SHADOW 0x82A3
#define GL_SHADER_IMAGE_LOAD 0x82A4
#define GL_SHADER_IMAGE_STORE 0x82A5
#define GL_SHADER_IMAGE_ATOMIC 0x82A6
#define GL_IMAGE_TEXEL_SIZE 0x82A7
#define GL_IMAGE_COMPATIBILITY_CLASS 0x82A8
#define GL_IMAGE_PIXEL_FORMAT 0x82A9
#define GL_IMAGE_PIXEL_TYPE 0x82AA
#define GL_SIMULTANEOUS_TEXTURE_AND_DEPTH_TEST 0x82AC
#define GL_SIMULTANEOUS_TEXTURE_AND_STENCIL_TEST 0x82AD
#define GL_SIMULTANEOUS_TEXTURE_AND_DEPTH_WRITE 0x82AE
#define GL_SIMULTANEOUS_TEXTURE_AND_STENCIL_WRITE 0x82AF
#define GL_TEXTURE_COMPRESSED_BLOCK_WIDTH 0x82B1
#define GL_TEXTURE_COMPRESSED_BLOCK_HEIGHT 0x82B2
#define GL_TEXTURE_COMPRESSED_BLOCK_SIZE 0x82B3
#define GL_CLEAR_BUFFER 0x82B4
#define GL_TEXTURE_VIEW 0x82B5
#define GL_VIEW_COMPATIBILITY_CLASS 0x82B6
#define GL_FULL_SUPPORT 0x82B7
#define GL_CAVEAT_SUPPORT 0x82B8
#define GL_IMAGE_CLASS_4_X_32 0x82B9
#define GL_IMAGE_CLASS_2_X_32 0x82BA
#define GL_IMAGE_CLASS_1_X_32 0x82BB
#define GL_IMAGE_CLASS_4_X_16 0x82BC
#define GL_IMAGE_CLASS_2_X_16 0x82BD
#define GL_IMAGE_CLASS_1_X_16 0x82BE
#define GL_IMAGE_CLASS_4_X_8 0x82BF
#define GL_IMAGE_CLASS_2_X_8 0x82C0
#define GL_IMAGE_CLASS_1_X_8 0x82C1
#define GL_IMAGE_CLASS_11_11_10 0x82C2
#define GL_IMAGE_CLASS_10_10_10_2 0x82C3
#define GL_VIEW_CLASS_128_BITS 0x82C4
#define GL_VIEW_CLASS_96_BITS 0x82C5
#define GL_VIEW_CLASS_64_BITS 0x82C6
#define GL_VIEW_CLASS_48_BITS 0x82C7
#define GL_VIEW_CLASS_32_BITS 0x82C8
#define GL_VIEW_CLASS_24_BITS 0x82C9
#define GL_VIEW_CLASS_16_BITS 0x82CA
#define GL_VIEW_CLASS_8_BITS 0x82CB
#define GL_VIEW_CLASS_S3TC_DXT1_RGB 0x82CC
#define GL_VIEW_CLASS_S3TC_DXT1_RGBA 0x82CD
#define GL_VIEW_CLASS_S3TC_DXT3_RGBA 0x82CE
#define GL_VIEW_CLASS_S3TC_DXT5_RGBA 0x82CF
#define GL_VIEW_CLASS_RGTC1_RED 0x82D0
#define GL_VIEW_CLASS_RGTC2_RG 0x82D1
#define GL_VIEW_CLASS_BPTC_UNORM 0x82D2
#define GL_VIEW_CLASS_BPTC_FLOAT 0x82D3
#define GL_UNIFORM 0x92E1
#define GL_UNIFORM_BLOCK 0x92E2
#define GL_PROGRAM_INPUT 0x92E3
#define GL_PROGRAM_OUTPUT 0x92E4
#define GL_BUFFER_VARIABLE 0x92E5
#define GL_SHADER_STORAGE_BLOCK 0x92E6
#define GL_VERTEX_SUBROUTINE 0x92E8
#define GL_TESS_CONTROL_SUBROUTINE 0x92E9
#define GL_TESS_EVALUATION_SUBROUTINE 0x92EA
#define GL_GEOMETRY_SUBROUTINE 0x92EB
#define GL_FRAGMENT_SUBROUTINE 0x92EC
#define GL_COMPUTE_SUBROUTINE 0x92ED
#define GL_VERTEX_SUBROUTINE_UNIFORM 0x92EE
#define GL_TESS_CONTROL_SUBROUTINE_UNIFORM 0x92EF
#define GL_TESS_EVALUATION_SUBROUTINE_UNIFORM 0x92F0
#define GL_GEOMETRY_SUBROUTINE_UNIFORM 0x92F1
#define GL_FRAGMENT_SUBROUTINE_UNIFORM 0x92F2
#define GL_COMPUTE_SUBROUTINE_UNIFORM 0x92F3
#define GL_TRANSFORM_FEEDBACK_VARYING 0x92F4
#define GL_ACTIVE_RESOURCES 0x92F5
#define GL_MAX_NAME_LENGTH 0x92F6
#define GL_MAX_NUM_ACTIVE_VARIABLES 0x92F7
#define GL_MAX_NUM_COMPATIBLE_SUBROUTINES 0x92F8
#define GL_NAME_LENGTH 0x92F9
#define GL_TYPE 0x92FA
#define GL_ARRAY_SIZE 0x92FB
#define GL_OFFSET 0x92FC
#define GL_BLOCK_INDEX 0x92FD
#define GL_ARRAY_STRIDE 0x92FE
#define GL_MATRIX_STRIDE 0x92FF
#define GL_IS_ROW_MAJOR 0x9300
#define GL_ATOMIC_COUNTER_BUFFER_INDEX 0x9301
#define GL_BUFFER_BINDING 0x9302
#define GL_BUFFER_DATA_SIZE 0x9303
#define GL_NUM_ACTIVE_VARIABLES 0x9304
#define GL_ACTIVE_VARIABLES 0x9305
#define GL_REFERENCED_BY_VERTEX_SHADER 0x9306
#define GL_REFERENCED_BY_TESS_CONTROL_SHADER 0x9307
#define GL_REFERENCED_BY_TESS_EVALUATION_SHADER 0x9308
#define GL_REFERENCED_BY_GEOMETRY_SHADER 0x9309
#define GL_REFERENCED_BY_FRAGMENT_SHADER 0x930A
#define GL_REFERENCED_BY_COMPUTE_SHADER 0x930B
#define GL_TOP_LEVEL_ARRAY_SIZE 0x930C
#define GL_TOP_LEVEL_ARRAY_STRIDE 0x930D
#define GL_LOCATION 0x930E
#define GL_LOCATION_INDEX 0x930F
#define GL_IS_PER_PATCH 0x92E7
#define GL_SHADER_STORAGE_BUFFER 0x90D2
#define GL_SHADER_STORAGE_BUFFER_BINDING 0x90D3
#define GL_SHADER_STORAGE_BUFFER_START 0x90D4
#define GL_SHADER_STORAGE_BUFFER_SIZE 0x90D5
#define GL_MAX_VERTEX_SHADER_STORAGE_BLOCKS 0x90D6
#define GL_MAX_GEOMETRY_SHADER_STORAGE_BLOCKS 0x90D7
#define GL_MAX_TESS_CONTROL_SHADER_STORAGE_BLOCKS 0x90D8
#define GL_MAX_TESS_EVALUATION_SHADER_STORAGE_BLOCKS 0x90D9
#define GL_MAX_FRAGMENT_SHADER_STORAGE_BLOCKS 0x90DA
#define GL_MAX_COMPUTE_SHADER_STORAGE_BLOCKS 0x90DB
#define GL_MAX_COMBINED_SHADER_STORAGE_BLOCKS 0x90DC
#define GL_MAX_SHADER_STORAGE_BUFFER_BINDINGS 0x90DD
#define GL_MAX_SHADER_STORAGE_BLOCK_SIZE 0x90DE
#define GL_SHADER_STORAGE_BUFFER_OFFSET_ALIGNMENT 0x90DF
#define GL_SHADER_STORAGE_BARRIER_BIT 0x2000
#define GL_MAX_COMBINED_SHADER_OUTPUT_RESOURCES 0x8F39
#define GL_DEPTH_STENCIL_TEXTURE_MODE 0x90EA
#define GL_TEXTURE_BUFFER_OFFSET 0x919D
#define GL_TEXTURE_BUFFER_SIZE 0x919E
#define GL_TEXTURE_BUFFER_OFFSET_ALIGNMENT 0x919F
#define GL_TEXTURE_VIEW_MIN_LEVEL 0x82DB
#define GL_TEXTURE_VIEW_NUM_LEVELS 0x82DC
#define GL_TEXTURE_VIEW_MIN_LAYER 0x82DD
#define GL_TEXTURE_VIEW_NUM_LAYERS 0x82DE
#define GL_TEXTURE_IMMUTABLE_LEVELS 0x82DF
#define GL_VERTEX_ATTRIB_BINDING 0x82D4
#define GL_VERTEX_ATTRIB_RELATIVE_OFFSET 0x82D5
#define GL_VERTEX_BINDING_DIVISOR 0x82D6
#define GL_VERTEX_BINDING_OFFSET 0x82D7
#define GL_VERTEX_BINDING_STRIDE 0x82D8
#define GL_MAX_VERTEX_ATTRIB_RELATIVE_OFFSET 0x82D9
#define GL_MAX_VERTEX_ATTRIB_BINDINGS 0x82DA
#define GL_VERTEX_BINDING_BUFFER 0x8F4F
#define GL_DISPLAY_LIST 0x82E7

WINGDIAPI GLint APIENTRY glGetProgramResourceLocation(GLuint program,GLenum programInterface,const GLchar *name);
WINGDIAPI GLint APIENTRY glGetProgramResourceLocationIndex(GLuint program,GLenum programInterface,const GLchar *name);
WINGDIAPI GLuint APIENTRY glGetDebugMessageLog(GLuint count,GLsizei bufSize,GLenum *sources,GLenum *types,GLuint *ids,GLenum *severities,GLsizei *lengths,GLchar *messageLog);
WINGDIAPI GLuint APIENTRY glGetProgramResourceIndex(GLuint program,GLenum programInterface,const GLchar *name);
WINGDIAPI void APIENTRY glBindVertexBuffer(GLuint bindingindex,GLuint buffer,GLintptr offset,GLsizei stride);
WINGDIAPI void APIENTRY glClearBufferData(GLenum target,GLenum internalformat,GLenum format,GLenum type,const GLvoid *data);
WINGDIAPI void APIENTRY glClearBufferSubData(GLenum target,GLenum internalformat,GLintptr offset,GLsizeiptr size,GLenum format,GLenum type,const GLvoid *data);
WINGDIAPI void APIENTRY glCopyImageSubData(GLuint srcName,GLenum srcTarget,GLint srcLevel,GLint srcX,GLint srcY,GLint srcZ,GLuint dstName,GLenum dstTarget,GLint dstLevel,GLint dstX,GLint dstY,GLint dstZ,GLsizei srcWidth,GLsizei srcHeight,GLsizei srcDepth);
WINGDIAPI void APIENTRY glDebugMessageCallback(GLDEBUGPROC callback,const GLvoid *userParam);
WINGDIAPI void APIENTRY glDebugMessageControl(GLenum source,GLenum type,GLenum severity,GLsizei count,const GLuint *ids,GLboolean enabled);
WINGDIAPI void APIENTRY glDebugMessageInsert(GLenum source,GLenum type,GLuint id,GLenum severity,GLsizei length,const GLchar *buf);
WINGDIAPI void APIENTRY glDispatchCompute(GLuint num_groups_x,GLuint num_groups_y,GLuint num_groups_z);
WINGDIAPI void APIENTRY glDispatchComputeIndirect(GLintptr indirect);
WINGDIAPI void APIENTRY glFramebufferParameteri(GLenum target,GLenum pname,GLint param);
WINGDIAPI void APIENTRY glGetFramebufferParameteriv(GLenum target,GLenum pname,GLint *params);
WINGDIAPI void APIENTRY glGetInternalformati64v(GLenum target,GLenum internalformat,GLenum pname,GLsizei count,GLint64 *params);
WINGDIAPI void APIENTRY glGetObjectLabel(GLenum identifier,GLuint name,GLsizei bufSize,GLsizei *length,GLchar *label);
WINGDIAPI void APIENTRY glGetObjectPtrLabel(const GLvoid *ptr,GLsizei bufSize,GLsizei *length,GLchar *label);
WINGDIAPI void APIENTRY glGetProgramInterfaceiv(GLuint program,GLenum programInterface,GLenum pname,GLint *params);
WINGDIAPI void APIENTRY glGetProgramResourceName(GLuint program,GLenum programInterface,GLuint index,GLsizei bufSize,GLsizei *length,GLchar *name);
WINGDIAPI void APIENTRY glGetProgramResourceiv(GLuint program,GLenum programInterface,GLuint index,GLsizei propCount,const GLenum *props,GLsizei count,GLsizei *length,GLint *params);
WINGDIAPI void APIENTRY glInvalidateBufferData(GLuint buffer);
WINGDIAPI void APIENTRY glInvalidateBufferSubData(GLuint buffer,GLintptr offset,GLsizeiptr length);
WINGDIAPI void APIENTRY glInvalidateFramebuffer(GLenum target,GLsizei numAttachments,const GLenum *attachments);
WINGDIAPI void APIENTRY glInvalidateSubFramebuffer(GLenum target,GLsizei numAttachments,const GLenum *attachments,GLint x,GLint y,GLsizei width,GLsizei height);
WINGDIAPI void APIENTRY glInvalidateTexImage(GLuint texture,GLint level);
WINGDIAPI void APIENTRY glInvalidateTexSubImage(GLuint texture,GLint level,GLint xoffset,GLint yoffset,GLint zoffset,GLsizei width,GLsizei height,GLsizei depth);
WINGDIAPI void APIENTRY glMultiDrawArraysIndirect(GLenum mode,const GLvoid *indirect,GLsizei drawcount,GLsizei stride);
WINGDIAPI void APIENTRY glMultiDrawElementsIndirect(GLenum mode,GLenum type,const GLvoid *indirect,GLsizei drawcount,GLsizei stride);
WINGDIAPI void APIENTRY glObjectLabel(GLenum identifier,GLuint name,GLsizei length,const GLchar *label);
WINGDIAPI void APIENTRY glObjectPtrLabel(const GLvoid *ptr,GLsizei length,const GLchar *label);
WINGDIAPI void APIENTRY glPopDebugGroup(void);
WINGDIAPI void APIENTRY glPushDebugGroup(GLenum source,GLuint id,GLsizei length,const GLchar *message);
WINGDIAPI void APIENTRY glShaderStorageBlockBinding(GLuint program,GLuint storageBlockIndex,GLuint storageBlockBinding);
WINGDIAPI void APIENTRY glTexBufferRange(GLenum target,GLenum internalformat,GLuint buffer,GLintptr offset,GLsizeiptr size);
WINGDIAPI void APIENTRY glTexStorage2DMultisample(GLenum target,GLsizei samples,GLenum internalformat,GLsizei width,GLsizei height,GLboolean fixedsamplelocations);
WINGDIAPI void APIENTRY glTexStorage3DMultisample(GLenum target,GLsizei samples,GLenum internalformat,GLsizei width,GLsizei height,GLsizei depth,GLboolean fixedsamplelocations);
WINGDIAPI void APIENTRY glTextureView(GLuint texture,GLenum target,GLuint origtexture,GLenum internalformat,GLuint minlevel,GLuint numlevels,GLuint minlayer,GLuint numlayers);
WINGDIAPI void APIENTRY glVertexAttribBinding(GLuint attribindex,GLuint bindingindex);
WINGDIAPI void APIENTRY glVertexAttribFormat(GLuint attribindex,GLint size,GLenum type,GLboolean normalized,GLuint relativeoffset);
WINGDIAPI void APIENTRY glVertexAttribIFormat(GLuint attribindex,GLint size,GLenum type,GLuint relativeoffset);
WINGDIAPI void APIENTRY glVertexAttribLFormat(GLuint attribindex,GLint size,GLenum type,GLuint relativeoffset);
WINGDIAPI void APIENTRY glVertexBindingDivisor(GLuint bindingindex,GLuint divisor);

// OpenGL 4.4
#define GL_VERSION_4_4 1
#define GL_MAX_VERTEX_ATTRIB_STRIDE 0x82E5
#define GL_PRIMITIVE_RESTART_FOR_PATCHES_SUPPORTED 0x8221
#define GL_TEXTURE_BUFFER_BINDING 0x8C2A
#define GL_MAP_PERSISTENT_BIT 0x0040
#define GL_MAP_COHERENT_BIT 0x0080
#define GL_DYNAMIC_STORAGE_BIT 0x0100
#define GL_CLIENT_STORAGE_BIT 0x0200
#define GL_CLIENT_MAPPED_BUFFER_BARRIER_BIT 0x4000
#define GL_BUFFER_IMMUTABLE_STORAGE 0x821F
#define GL_BUFFER_STORAGE_FLAGS 0x8220
#define GL_CLEAR_TEXTURE 0x9365
#define GL_LOCATION_COMPONENT 0x934A
#define GL_TRANSFORM_FEEDBACK_BUFFER_INDEX 0x934B
#define GL_TRANSFORM_FEEDBACK_BUFFER_STRIDE 0x934C
#define GL_QUERY_BUFFER 0x9192
#define GL_QUERY_BUFFER_BARRIER_BIT 0x8000
#define GL_QUERY_BUFFER_BINDING 0x9193
#define GL_QUERY_RESULT_NO_WAIT 0x9194
#define GL_MIRROR_CLAMP_TO_EDGE 0x8743

WINGDIAPI void APIENTRY glBindBuffersBase(GLenum target,GLuint first,GLsizei count,const GLuint *buffers);
WINGDIAPI void APIENTRY glBindBuffersRange(GLenum target,GLuint first,GLsizei count,const GLuint *buffers,const GLintptr *offsets,const GLsizeiptr *sizes);
WINGDIAPI void APIENTRY glBindImageTextures(GLuint first,GLsizei count,const GLuint *textures);
WINGDIAPI void APIENTRY glBindSamplers(GLuint first,GLsizei count,const GLuint *samplers);
WINGDIAPI void APIENTRY glBindTextures(GLuint first,GLsizei count,const GLuint *textures);
WINGDIAPI void APIENTRY glBindVertexBuffers(GLuint first,GLsizei count,const GLuint *buffers,const GLintptr *offsets,const GLsizei *strides);
WINGDIAPI void APIENTRY glBufferStorage(GLenum target,GLsizeiptr size,const GLvoid *data,GLbitfield flags);
WINGDIAPI void APIENTRY glClearTexImage(GLuint texture,GLint level,GLenum format,GLenum type,const GLvoid *data);
WINGDIAPI void APIENTRY glClearTexSubImage(GLuint texture,GLint level,GLint xoffset,GLint yoffset,GLint zoffset,GLsizei width,GLsizei height,GLsizei depth,GLenum format,GLenum type,const GLvoid *data);

// OpenGL 4.5
#define GL_VERSION_4_5 1
#define GL_CONTEXT_LOST 0x0507
#define GL_NEGATIVE_ONE_TO_ONE 0x935E
#define GL_ZERO_TO_ONE 0x935F
#define GL_CLIP_ORIGIN 0x935C
#define GL_CLIP_DEPTH_MODE 0x935D
#define GL_QUERY_WAIT_INVERTED 0x8E17
#define GL_QUERY_NO_WAIT_INVERTED 0x8E18
#define GL_QUERY_BY_REGION_WAIT_INVERTED 0x8E19
#define GL_QUERY_BY_REGION_NO_WAIT_INVERTED 0x8E1A
#define GL_MAX_CULL_DISTANCES 0x82F9
#define GL_MAX_COMBINED_CLIP_AND_CULL_DISTANCES 0x82FA
#define GL_TEXTURE_TARGET 0x1006
#define GL_QUERY_TARGET 0x82EA
#define GL_GUILTY_CONTEXT_RESET 0x8253
#define GL_INNOCENT_CONTEXT_RESET 0x8254
#define GL_UNKNOWN_CONTEXT_RESET 0x8255
#define GL_RESET_NOTIFICATION_STRATEGY 0x8256
#define GL_LOSE_CONTEXT_ON_RESET 0x8252
#define GL_NO_RESET_NOTIFICATION 0x8261
#define GL_CONTEXT_FLAG_ROBUST_ACCESS_BIT 0x0004
#define GL_CONTEXT_RELEASE_BEHAVIOR 0x82FB
#define GL_CONTEXT_RELEASE_BEHAVIOR_FLUSH 0x82FC

WINGDIAPI GLboolean APIENTRY glUnmapNamedBuffer(GLuint buffer);
WINGDIAPI GLenum APIENTRY glCheckNamedFramebufferStatus(GLuint framebuffer,GLenum target);
WINGDIAPI GLenum APIENTRY glGetGraphicsResetStatus(void);
WINGDIAPI GLvoid *APIENTRY glMapNamedBuffer(GLuint buffer,GLenum access);
WINGDIAPI GLvoid *APIENTRY glMapNamedBufferRange(GLuint buffer,GLintptr offset,GLsizeiptr length,GLbitfield access);
WINGDIAPI void APIENTRY glBindTextureUnit(GLuint unit,GLuint texture);
WINGDIAPI void APIENTRY glBlitNamedFramebuffer(GLuint readFramebuffer,GLuint drawFramebuffer,GLint srcX0,GLint srcY0,GLint srcX1,GLint srcY1,GLint dstX0,GLint dstY0,GLint dstX1,GLint dstY1,GLbitfield mask,GLenum filter);
WINGDIAPI void APIENTRY glClearNamedBufferData(GLuint buffer,GLenum internalformat,GLenum format,GLenum type,const GLvoid *data);
WINGDIAPI void APIENTRY glClearNamedBufferSubData(GLuint buffer,GLenum internalformat,GLintptr offset,GLsizeiptr size,GLenum format,GLenum type,const GLvoid *data);
WINGDIAPI void APIENTRY glClearNamedFramebufferfi(GLuint framebuffer,GLenum buffer,GLint drawbuffer,GLfloat depth,GLint stencil);
WINGDIAPI void APIENTRY glClearNamedFramebufferfv(GLuint framebuffer,GLenum buffer,GLint drawbuffer,const GLfloat *value);
WINGDIAPI void APIENTRY glClearNamedFramebufferiv(GLuint framebuffer,GLenum buffer,GLint drawbuffer,const GLint *value);
WINGDIAPI void APIENTRY glClearNamedFramebufferuiv(GLuint framebuffer,GLenum buffer,GLint drawbuffer,const GLuint *value);
WINGDIAPI void APIENTRY glClipControl(GLenum origin,GLenum depth);
WINGDIAPI void APIENTRY glCompressedTextureSubImage1D(GLuint texture,GLint level,GLint xoffset,GLsizei width,GLenum format,GLsizei imageSize,const GLvoid *data);
WINGDIAPI void APIENTRY glCompressedTextureSubImage2D(GLuint texture,GLint level,GLint xoffset,GLint yoffset,GLsizei width,GLsizei height,GLenum format,GLsizei imageSize,const GLvoid *data);
WINGDIAPI void APIENTRY glCompressedTextureSubImage3D(GLuint texture,GLint level,GLint xoffset,GLint yoffset,GLint zoffset,GLsizei width,GLsizei height,GLsizei depth,GLenum format,GLsizei imageSize,const GLvoid *data);
WINGDIAPI void APIENTRY glCopyNamedBufferSubData(GLuint readBuffer,GLuint writeBuffer,GLintptr readOffset,GLintptr writeOffset,GLsizeiptr size);
WINGDIAPI void APIENTRY glCopyTextureSubImage1D(GLuint texture,GLint level,GLint xoffset,GLint x,GLint y,GLsizei width);
WINGDIAPI void APIENTRY glCopyTextureSubImage2D(GLuint texture,GLint level,GLint xoffset,GLint yoffset,GLint x,GLint y,GLsizei width,GLsizei height);
WINGDIAPI void APIENTRY glCopyTextureSubImage3D(GLuint texture,GLint level,GLint xoffset,GLint yoffset,GLint zoffset,GLint x,GLint y,GLsizei width,GLsizei height);
WINGDIAPI void APIENTRY glCreateBuffers(GLsizei n,GLuint *buffers);
WINGDIAPI void APIENTRY glCreateFramebuffers(GLsizei n,GLuint *framebuffers);
WINGDIAPI void APIENTRY glCreateProgramPipelines(GLsizei n,GLuint *pipelines);
WINGDIAPI void APIENTRY glCreateQueries(GLenum target,GLsizei n,GLuint *ids);
WINGDIAPI void APIENTRY glCreateRenderbuffers(GLsizei n,GLuint *renderbuffers);
WINGDIAPI void APIENTRY glCreateSamplers(GLsizei n,GLuint *samplers);
WINGDIAPI void APIENTRY glCreateTextures(GLenum target,GLsizei n,GLuint *textures);
WINGDIAPI void APIENTRY glCreateTransformFeedbacks(GLsizei n,GLuint *ids);
WINGDIAPI void APIENTRY glCreateVertexArrays(GLsizei n,GLuint *arrays);
WINGDIAPI void APIENTRY glDisableVertexArrayAttrib(GLuint vaobj,GLuint index);
WINGDIAPI void APIENTRY glEnableVertexArrayAttrib(GLuint vaobj,GLuint index);
WINGDIAPI void APIENTRY glFlushMappedNamedBufferRange(GLuint buffer,GLintptr offset,GLsizeiptr length);
WINGDIAPI void APIENTRY glGenerateTextureMipmap(GLuint texture);
WINGDIAPI void APIENTRY glGetCompressedTextureImage(GLuint texture,GLint level,GLsizei bufSize,GLvoid *pixels);
WINGDIAPI void APIENTRY glGetCompressedTextureSubImage(GLuint texture,GLint level,GLint xoffset,GLint yoffset,GLint zoffset,GLsizei width,GLsizei height,GLsizei depth,GLsizei bufSize,GLvoid *pixels);
WINGDIAPI void APIENTRY glGetNamedBufferParameteri64v(GLuint buffer,GLenum pname,GLint64 *params);
WINGDIAPI void APIENTRY glGetNamedBufferParameteriv(GLuint buffer,GLenum pname,GLint *params);
WINGDIAPI void APIENTRY glGetNamedBufferPointerv(GLuint buffer,GLenum pname,GLvoid **params);
WINGDIAPI void APIENTRY glGetNamedBufferSubData(GLuint buffer,GLintptr offset,GLsizeiptr size,GLvoid *data);
WINGDIAPI void APIENTRY glGetNamedFramebufferAttachmentParameteriv(GLuint framebuffer,GLenum attachment,GLenum pname,GLint *params);
WINGDIAPI void APIENTRY glGetNamedFramebufferParameteriv(GLuint framebuffer,GLenum pname,GLint *param);
WINGDIAPI void APIENTRY glGetNamedRenderbufferParameteriv(GLuint renderbuffer,GLenum pname,GLint *params);
WINGDIAPI void APIENTRY glGetQueryBufferObjecti64v(GLuint id,GLuint buffer,GLenum pname,GLintptr offset);
WINGDIAPI void APIENTRY glGetQueryBufferObjectiv(GLuint id,GLuint buffer,GLenum pname,GLintptr offset);
WINGDIAPI void APIENTRY glGetQueryBufferObjectui64v(GLuint id,GLuint buffer,GLenum pname,GLintptr offset);
WINGDIAPI void APIENTRY glGetQueryBufferObjectuiv(GLuint id,GLuint buffer,GLenum pname,GLintptr offset);
WINGDIAPI void APIENTRY glGetTextureImage(GLuint texture,GLint level,GLenum format,GLenum type,GLsizei bufSize,GLvoid *pixels);
WINGDIAPI void APIENTRY glGetTextureLevelParameterfv(GLuint texture,GLint level,GLenum pname,GLfloat *params);
WINGDIAPI void APIENTRY glGetTextureLevelParameteriv(GLuint texture,GLint level,GLenum pname,GLint *params);
WINGDIAPI void APIENTRY glGetTextureParameterIiv(GLuint texture,GLenum pname,GLint *params);
WINGDIAPI void APIENTRY glGetTextureParameterIuiv(GLuint texture,GLenum pname,GLuint *params);
WINGDIAPI void APIENTRY glGetTextureParameterfv(GLuint texture,GLenum pname,GLfloat *params);
WINGDIAPI void APIENTRY glGetTextureParameteriv(GLuint texture,GLenum pname,GLint *params);
WINGDIAPI void APIENTRY glGetTextureSubImage(GLuint texture,GLint level,GLint xoffset,GLint yoffset,GLint zoffset,GLsizei width,GLsizei height,GLsizei depth,GLenum format,GLenum type,GLsizei bufSize,GLvoid *pixels);
WINGDIAPI void APIENTRY glGetTransformFeedbacki64_v(GLuint xfb,GLenum pname,GLuint index,GLint64 *param);
WINGDIAPI void APIENTRY glGetTransformFeedbacki_v(GLuint xfb,GLenum pname,GLuint index,GLint *param);
WINGDIAPI void APIENTRY glGetTransformFeedbackiv(GLuint xfb,GLenum pname,GLint *param);
WINGDIAPI void APIENTRY glGetVertexArrayIndexed64iv(GLuint vaobj,GLuint index,GLenum pname,GLint64 *param);
WINGDIAPI void APIENTRY glGetVertexArrayIndexediv(GLuint vaobj,GLuint index,GLenum pname,GLint *param);
WINGDIAPI void APIENTRY glGetVertexArrayiv(GLuint vaobj,GLenum pname,GLint *param);
WINGDIAPI void APIENTRY glGetnColorTable(GLenum target,GLenum format,GLenum type,GLsizei bufSize,GLvoid *table);
WINGDIAPI void APIENTRY glGetnCompressedTexImage(GLenum target,GLint lod,GLsizei bufSize,GLvoid *pixels);
WINGDIAPI void APIENTRY glGetnConvolutionFilter(GLenum target,GLenum format,GLenum type,GLsizei bufSize,GLvoid *image);
WINGDIAPI void APIENTRY glGetnHistogram(GLenum target,GLboolean reset,GLenum format,GLenum type,GLsizei bufSize,GLvoid *values);
WINGDIAPI void APIENTRY glGetnMapdv(GLenum target,GLenum query,GLsizei bufSize,GLdouble *v);
WINGDIAPI void APIENTRY glGetnMapfv(GLenum target,GLenum query,GLsizei bufSize,GLfloat *v);
WINGDIAPI void APIENTRY glGetnMapiv(GLenum target,GLenum query,GLsizei bufSize,GLint *v);
WINGDIAPI void APIENTRY glGetnMinmax(GLenum target,GLboolean reset,GLenum format,GLenum type,GLsizei bufSize,GLvoid *values);
WINGDIAPI void APIENTRY glGetnPixelMapfv(GLenum map,GLsizei bufSize,GLfloat *values);
WINGDIAPI void APIENTRY glGetnPixelMapuiv(GLenum map,GLsizei bufSize,GLuint *values);
WINGDIAPI void APIENTRY glGetnPixelMapusv(GLenum map,GLsizei bufSize,GLushort *values);
WINGDIAPI void APIENTRY glGetnPolygonStipple(GLsizei bufSize,GLubyte *pattern);
WINGDIAPI void APIENTRY glGetnSeparableFilter(GLenum target,GLenum format,GLenum type,GLsizei rowBufSize,GLvoid *row,GLsizei columnBufSize,GLvoid *column,GLvoid *span);
WINGDIAPI void APIENTRY glGetnTexImage(GLenum target,GLint level,GLenum format,GLenum type,GLsizei bufSize,GLvoid *pixels);
WINGDIAPI void APIENTRY glGetnUniformdv(GLuint program,GLint location,GLsizei bufSize,GLdouble *params);
WINGDIAPI void APIENTRY glGetnUniformfv(GLuint program,GLint location,GLsizei bufSize,GLfloat *params);
WINGDIAPI void APIENTRY glGetnUniformiv(GLuint program,GLint location,GLsizei bufSize,GLint *params);
WINGDIAPI void APIENTRY glGetnUniformuiv(GLuint program,GLint location,GLsizei bufSize,GLuint *params);
WINGDIAPI void APIENTRY glInvalidateNamedFramebufferData(GLuint framebuffer,GLsizei numAttachments,const GLenum *attachments);
WINGDIAPI void APIENTRY glInvalidateNamedFramebufferSubData(GLuint framebuffer,GLsizei numAttachments,const GLenum *attachments,GLint x,GLint y,GLsizei width,GLsizei height);
WINGDIAPI void APIENTRY glMemoryBarrierByRegion(GLbitfield barriers);
WINGDIAPI void APIENTRY glNamedBufferData(GLuint buffer,GLsizeiptr size,const GLvoid *data,GLenum usage);
WINGDIAPI void APIENTRY glNamedBufferStorage(GLuint buffer,GLsizeiptr size,const GLvoid *data,GLbitfield flags);
WINGDIAPI void APIENTRY glNamedBufferSubData(GLuint buffer,GLintptr offset,GLsizeiptr size,const GLvoid *data);
WINGDIAPI void APIENTRY glNamedFramebufferDrawBuffer(GLuint framebuffer,GLenum buf);
WINGDIAPI void APIENTRY glNamedFramebufferDrawBuffers(GLuint framebuffer,GLsizei n,const GLenum *bufs);
WINGDIAPI void APIENTRY glNamedFramebufferParameteri(GLuint framebuffer,GLenum pname,GLint param);
WINGDIAPI void APIENTRY glNamedFramebufferReadBuffer(GLuint framebuffer,GLenum src);
WINGDIAPI void APIENTRY glNamedFramebufferRenderbuffer(GLuint framebuffer,GLenum attachment,GLenum renderbuffertarget,GLuint renderbuffer);
WINGDIAPI void APIENTRY glNamedFramebufferTexture(GLuint framebuffer,GLenum attachment,GLuint texture,GLint level);
WINGDIAPI void APIENTRY glNamedFramebufferTextureLayer(GLuint framebuffer,GLenum attachment,GLuint texture,GLint level,GLint layer);
WINGDIAPI void APIENTRY glNamedRenderbufferStorage(GLuint renderbuffer,GLenum internalformat,GLsizei width,GLsizei height);
WINGDIAPI void APIENTRY glNamedRenderbufferStorageMultisample(GLuint renderbuffer,GLsizei samples,GLenum internalformat,GLsizei width,GLsizei height);
WINGDIAPI void APIENTRY glReadnPixels(GLint x,GLint y,GLsizei width,GLsizei height,GLenum format,GLenum type,GLsizei bufSize,GLvoid *data);
WINGDIAPI void APIENTRY glTextureBarrier(void);
WINGDIAPI void APIENTRY glTextureBuffer(GLuint texture,GLenum internalformat,GLuint buffer);
WINGDIAPI void APIENTRY glTextureBufferRange(GLuint texture,GLenum internalformat,GLuint buffer,GLintptr offset,GLsizeiptr size);
WINGDIAPI void APIENTRY glTextureParameterIiv(GLuint texture,GLenum pname,const GLint *params);
WINGDIAPI void APIENTRY glTextureParameterIuiv(GLuint texture,GLenum pname,const GLuint *params);
WINGDIAPI void APIENTRY glTextureParameterf(GLuint texture,GLenum pname,GLfloat param);
WINGDIAPI void APIENTRY glTextureParameterfv(GLuint texture,GLenum pname,const GLfloat *param);
WINGDIAPI void APIENTRY glTextureParameteri(GLuint texture,GLenum pname,GLint param);
WINGDIAPI void APIENTRY glTextureParameteriv(GLuint texture,GLenum pname,const GLint *param);
WINGDIAPI void APIENTRY glTextureStorage1D(GLuint texture,GLsizei levels,GLenum internalformat,GLsizei width);
WINGDIAPI void APIENTRY glTextureStorage2D(GLuint texture,GLsizei levels,GLenum internalformat,GLsizei width,GLsizei height);
WINGDIAPI void APIENTRY glTextureStorage2DMultisample(GLuint texture,GLsizei samples,GLenum internalformat,GLsizei width,GLsizei height,GLboolean fixedsamplelocations);
WINGDIAPI void APIENTRY glTextureStorage3D(GLuint texture,GLsizei levels,GLenum internalformat,GLsizei width,GLsizei height,GLsizei depth);
WINGDIAPI void APIENTRY glTextureStorage3DMultisample(GLuint texture,GLsizei samples,GLenum internalformat,GLsizei width,GLsizei height,GLsizei depth,GLboolean fixedsamplelocations);
WINGDIAPI void APIENTRY glTextureSubImage1D(GLuint texture,GLint level,GLint xoffset,GLsizei width,GLenum format,GLenum type,const GLvoid *pixels);
WINGDIAPI void APIENTRY glTextureSubImage2D(GLuint texture,GLint level,GLint xoffset,GLint yoffset,GLsizei width,GLsizei height,GLenum format,GLenum type,const GLvoid *pixels);
WINGDIAPI void APIENTRY glTextureSubImage3D(GLuint texture,GLint level,GLint xoffset,GLint yoffset,GLint zoffset,GLsizei width,GLsizei height,GLsizei depth,GLenum format,GLenum type,const GLvoid *pixels);
WINGDIAPI void APIENTRY glTransformFeedbackBufferBase(GLuint xfb,GLuint index,GLuint buffer);
WINGDIAPI void APIENTRY glTransformFeedbackBufferRange(GLuint xfb,GLuint index,GLuint buffer,GLintptr offset,GLsizeiptr size);
WINGDIAPI void APIENTRY glVertexArrayAttribBinding(GLuint vaobj,GLuint attribindex,GLuint bindingindex);
WINGDIAPI void APIENTRY glVertexArrayAttribFormat(GLuint vaobj,GLuint attribindex,GLint size,GLenum type,GLboolean normalized,GLuint relativeoffset);
WINGDIAPI void APIENTRY glVertexArrayAttribIFormat(GLuint vaobj,GLuint attribindex,GLint size,GLenum type,GLuint relativeoffset);
WINGDIAPI void APIENTRY glVertexArrayAttribLFormat(GLuint vaobj,GLuint attribindex,GLint size,GLenum type,GLuint relativeoffset);
WINGDIAPI void APIENTRY glVertexArrayBindingDivisor(GLuint vaobj,GLuint bindingindex,GLuint divisor);
WINGDIAPI void APIENTRY glVertexArrayElementBuffer(GLuint vaobj,GLuint buffer);
WINGDIAPI void APIENTRY glVertexArrayVertexBuffer(GLuint vaobj,GLuint bindingindex,GLuint buffer,GLintptr offset,GLsizei stride);
WINGDIAPI void APIENTRY glVertexArrayVertexBuffers(GLuint vaobj,GLuint first,GLsizei count,const GLuint *buffers,const GLintptr *offsets,const GLsizei *strides);

// OpenGL 4.6
#define GL_VERSION_4_6 1
#define GL_SHADER_BINARY_FORMAT_SPIR_V 0x9551
#define GL_SPIR_V_BINARY 0x9552
#define GL_PARAMETER_BUFFER 0x80EE
#define GL_PARAMETER_BUFFER_BINDING 0x80EF
#define GL_CONTEXT_FLAG_NO_ERROR_BIT 0x0008
#define GL_VERTICES_SUBMITTED 0x82EE
#define GL_PRIMITIVES_SUBMITTED 0x82EF
#define GL_VERTEX_SHADER_INVOCATIONS 0x82F0
#define GL_TESS_CONTROL_SHADER_PATCHES 0x82F1
#define GL_TESS_EVALUATION_SHADER_INVOCATIONS 0x82F2
#define GL_GEOMETRY_SHADER_PRIMITIVES_EMITTED 0x82F3
#define GL_FRAGMENT_SHADER_INVOCATIONS 0x82F4
#define GL_COMPUTE_SHADER_INVOCATIONS 0x82F5
#define GL_CLIPPING_INPUT_PRIMITIVES 0x82F6
#define GL_CLIPPING_OUTPUT_PRIMITIVES 0x82F7
#define GL_POLYGON_OFFSET_CLAMP 0x8E1B
#define GL_SPIR_V_EXTENSIONS 0x9553
#define GL_NUM_SPIR_V_EXTENSIONS 0x9554
#define GL_TEXTURE_MAX_ANISOTROPY 0x84FE
#define GL_MAX_TEXTURE_MAX_ANISOTROPY 0x84FF
#define GL_TRANSFORM_FEEDBACK_OVERFLOW 0x82EC
#define GL_TRANSFORM_FEEDBACK_STREAM_OVERFLOW 0x82ED

WINGDIAPI void APIENTRY glMultiDrawArraysIndirectCount(GLenum mode,const GLvoid *indirect,GLintptr drawcount,GLsizei maxdrawcount,GLsizei stride);
WINGDIAPI void APIENTRY glMultiDrawElementsIndirectCount(GLenum mode,GLenum type,const GLvoid *indirect,GLintptr drawcount,GLsizei maxdrawcount,GLsizei stride);
WINGDIAPI void APIENTRY glPolygonOffsetClamp(GLfloat factor,GLfloat units,GLfloat clamp);
WINGDIAPI void APIENTRY glSpecializeShader(GLuint shader,const GLchar *pEntryPoint,GLuint numSpecializationConstants,const GLuint *pConstantIndex,const GLuint *pConstantValue);

// Common extension constants (EXT_texture_compression_s3tc, EXT_texture_sRGB)
#define GL_COMPRESSED_RGBA_S3TC_DXT1_EXT 0x83F1
#define GL_COMPRESSED_RGBA_S3TC_DXT3_EXT 0x83F2
#define GL_COMPRESSED_RGBA_S3TC_DXT5_EXT 0x83F3
#define GL_COMPRESSED_RGB_S3TC_DXT1_EXT 0x83F0
#define GL_COMPRESSED_SRGB_ALPHA_S3TC_DXT1_EXT 0x8C4D
#define GL_COMPRESSED_SRGB_ALPHA_S3TC_DXT3_EXT 0x8C4E
#define GL_COMPRESSED_SRGB_ALPHA_S3TC_DXT5_EXT 0x8C4F
#define GL_COMPRESSED_SRGB_S3TC_DXT1_EXT 0x8C4C
