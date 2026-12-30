#version 450

// Used by renderer-vk.cpp. After changes run compile.sh in this folder.

layout(push_constant) uniform Constants {
    mat4 matrix;
    float alpha_min;
};

layout(set = 0, binding = 0) uniform texture2D image;
layout(set = 1, binding = 0) uniform sampler image_sampler;

layout(location = 0) in vec2 pixel_texcoord;

layout(location = 0) out vec4 color;

void main() {
    color = texture(sampler2D(image, image_sampler), pixel_texcoord);
    if (color.a <= alpha_min)
        discard;
}
