#version 450

// Used by renderer-vk.cpp. After changes run compile.sh in this folder.

layout(push_constant) uniform Constants {
    mat4 matrix;
    float alpha_min;
};

layout(location = 0) in vec3 position;
layout(location = 1) in vec2 texcoord;

layout(location = 0) out vec2 pixel_texcoord;

void main() {
    gl_Position = matrix * vec4(position, 1.0);
    pixel_texcoord = texcoord;
}
