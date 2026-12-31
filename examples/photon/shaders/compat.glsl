// Lets shaders written for both HLSL and GLSL be read by GLSL.
#define float2 vec2
#define float3 vec3
#define float4 vec4
#define int2 ivec2
#define float4x4 mat4
#define lerp mix
#define frac fract
#define atan2 atan
#define saturate(x) clamp(x, 0.0, 1.0)
