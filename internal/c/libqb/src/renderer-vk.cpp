//----------------------------------------------------------------------------------------------------------------------
// Vulkan implementation of the drawing interface
//
// This gives the same results as the OpenGL implementation. Modes are only remembered when they are set, and applied by
// the next DrawTriangles().
//----------------------------------------------------------------------------------------------------------------------

#include "libqb-common.h"

#include "graphics.h"
#include "gui.h"
#include "logging.h"
#include "renderer.h"
#include "vulkan-context.h"
#include "vulkan-shaders.h"

#include <algorithm>
#include <cmath>
#include <cstring>
#include <unordered_map>
#include <vector>

class RendererVK final : public Renderer {
  public:
    void Initialize() override {
        auto context = Context();
        if (!context)
            return;
        context->before_destroy = [this] { Release(); };

        if (!CreateLayouts(*context) || !CreateSamplers(*context))
            libqb_log_error("Vulkan: cannot initialize the renderer");
    }

    bool SupportsRenderTargets() const override {
        return true;
    }

    /* Textures */

    Renderer_Texture CreateTexture(int32_t w, int32_t h, const uint32_t *pixels) override {
        const int32_t handle = next_handle++;
        auto &texture = textures[handle];
        Renderer_Texture result = {handle, PO2_FIX__OFF, w, h};
        texture.w = w;
        texture.h = h;
        bound_texture = handle;

        auto context = Context();
        if (!context)
            return result;

        // Reduce the size when it is not supported. The texture co-ordinates stay the same.
        const auto max_size =
            int32_t(std::min(context->Limits().maxImageDimension2D, std::min(context->Limits().maxFramebufferWidth, context->Limits().maxFramebufferHeight)));
        const int32_t image_w = std::min(w, max_size);
        const int32_t image_h = std::min(h, max_size);
        if (image_w != w || image_h != h)
            result.PO2_fix = PO2_FIX__MIPMAPPED;

        const VkImageUsageFlags usage =
            VK_IMAGE_USAGE_SAMPLED_BIT | VK_IMAGE_USAGE_COLOR_ATTACHMENT_BIT | VK_IMAGE_USAGE_TRANSFER_SRC_BIT | VK_IMAGE_USAGE_TRANSFER_DST_BIT;
        if (!context->CreateImage(texture.image, uint32_t(image_w), uint32_t(image_h), VulkanContext::texture_format, usage, VK_SAMPLE_COUNT_1_BIT,
                                  VK_IMAGE_ASPECT_COLOR_BIT)) {
            gui_alert("Failed to create a texture of %i x %i pixels", w, h);
            return result;
        }

        VulkanSlice staging = {};
        if (pixels)
            staging = context->Allocate(VkDeviceSize(image_w) * VkDeviceSize(image_h) * 4, 4);

        context->Transition(texture.image, VK_IMAGE_LAYOUT_TRANSFER_DST_OPTIMAL);
        if (staging.data) {
            if (result.PO2_fix == PO2_FIX__OFF) {
                memcpy(staging.data, pixels, size_t(w) * size_t(h) * 4);
            } else {
                auto out = (uint32_t *)staging.data;
                for (int32_t y = 0; y < image_h; y++) {
                    const uint32_t *row = pixels + size_t(int64_t(y) * h / image_h) * size_t(w);
                    for (int32_t x = 0; x < image_w; x++)
                        *out++ = row[int64_t(x) * w / image_w];
                }
            }

            VkBufferImageCopy region = {};
            region.bufferOffset = staging.offset;
            region.imageSubresource = {VK_IMAGE_ASPECT_COLOR_BIT, 0, 0, 1};
            region.imageExtent = {uint32_t(image_w), uint32_t(image_h), 1};
            vkCmdCopyBufferToImage(context->Commands(), staging.buffer, texture.image.image, texture.image.layout, 1, &region);
        } else {
            const VkClearColorValue color = {};
            const VkImageSubresourceRange range = {VK_IMAGE_ASPECT_COLOR_BIT, 0, 1, 0, 1};
            vkCmdClearColorImage(context->Commands(), texture.image.image, texture.image.layout, &color, 1, &range);
        }
        context->Transition(texture.image, VK_IMAGE_LAYOUT_SHADER_READ_ONLY_OPTIMAL);

        CreateTextureSet(*context, texture);
        return result;
    }

    void DestroyTexture(int32_t handle) override {
        auto found = textures.find(handle);
        if (found == textures.end())
            return;
        if (auto context = Context()) {
            context->EndRendering(); // it may be the target
            ReleaseTexture(*context, found->second);
        }
        textures.erase(found);
    }

    void BindTexture(int32_t handle) override {
        bound_texture = handle;
    }

    void SetTextureFilter(int32_t shrunk, int32_t stretched, int32_t PO2_fix) override {
        if (auto texture = Find(textures, bound_texture)) {
            const bool always_linear = (PO2_fix == PO2_FIX__MIPMAPPED);
            texture->linear_shrunk = always_linear || shrunk == SMOOTH_MODE__SMOOTH;
            texture->linear_stretched = always_linear || stretched == SMOOTH_MODE__SMOOTH;
        }
    }

    void SetTextureWrap(int32_t mode) override {
        if (auto texture = Find(textures, bound_texture))
            texture->repeat = (mode == TEXTURE_WRAP_MODE__WRAP);
    }

    /* Render targets */

    int32_t CreateRenderTarget(int32_t texture) override {
        const int32_t handle = next_handle++;
        targets[handle].texture = texture;
        BindRenderTarget(handle);
        return handle;
    }

    void DestroyRenderTarget(int32_t handle) override {
        if (handle == bound_target)
            BindRenderTarget(0);
        targets.erase(handle);
    }

    void BindRenderTarget(int32_t handle) override {
        if (handle == bound_target)
            return;
        if (auto context = Context())
            context->EndRendering();
        bound_target = handle;
    }

    int32_t CreateDepthBuffer(int32_t w, int32_t h) override {
        const int32_t handle = next_handle++;
        auto &depth = depth_buffers[handle];

        auto context = Context();
        auto target = Find(targets, bound_target);
        if (!context || !target)
            return handle;

        // the texture may be smaller than requested
        if (auto texture = Find(textures, target->texture); texture && texture->image.image) {
            w = int32_t(texture->image.w);
            h = int32_t(texture->image.h);
        }
        context->EndRendering();
        if (context->CreateImage(depth, uint32_t(w), uint32_t(h), context->depth_format, VK_IMAGE_USAGE_DEPTH_STENCIL_ATTACHMENT_BIT, VK_SAMPLE_COUNT_1_BIT,
                                 VK_IMAGE_ASPECT_DEPTH_BIT)) {
            target->depth_buffer = handle;
            ClearDepth();
        }
        return handle;
    }

    void DestroyDepthBuffer(int32_t handle) override {
        auto found = depth_buffers.find(handle);
        if (found == depth_buffers.end())
            return;
        if (auto context = Context()) {
            context->EndRendering();
            context->DestroyImage(found->second);
        }
        for (auto &target : targets) {
            if (target.second.depth_buffer == handle)
                target.second.depth_buffer = 0;
        }
        depth_buffers.erase(found);
    }

    void ClearColorAndDepth() override {
        auto context = Context();
        if (!context)
            return;
        if (bound_target == 0)
            context->PrepareWindow(); // a new frame starts
        context->EndRendering();
        BeginRendering(*context, true);
    }

    void ClearDepth() override {
        auto context = Context();
        if (!context)
            return;
        const auto images = GetTarget(*context);
        if (!images.color || !images.depth || !BeginRendering(*context, false))
            return;

        VkClearAttachment clear = {};
        clear.aspectMask = VK_IMAGE_ASPECT_DEPTH_BIT;
        clear.clearValue.depthStencil = {1.0f, 0};
        const VkClearRect area = {{{0, 0}, {images.color->w, images.color->h}}, 0, 1};
        vkCmdClearAttachments(context->Commands(), 1, &clear, 1, &area);
    }

    /* Modes */

    void BeginTriangles() override {}

    void SetAlpha(int32_t mode) override {
        blend = (mode == ALPHA_MODE__BLEND);
    }

    void SetDepthBuffer(int32_t mode) override {
        depth_test = (mode != DEPTHBUFFER_MODE__OFF);
        depth_write = (mode == DEPTHBUFFER_MODE__ON);
        // Transparent pixels must not hide anything drawn later
        alpha_min = (mode == DEPTHBUFFER_MODE__ON) ? 0.001f : -1.0f;
    }

    void SetCull(int32_t mode, int32_t) override {
        cull_mode = mode;
    }

    /* Projections */

    // Clip space has x going right, y going down and z from 0 to 1. Matrices are stored by columns.
    // The first row in memory is at the top of all targets. So other than with OpenGL, the window is no special case.

    void SetView2D(int32_t w, int32_t h, int32_t viewport_w, int32_t viewport_h, bool) override {
        memset(constants.matrix, 0, sizeof(constants.matrix));
        constants.matrix[0] = 2.0f / float(w);
        constants.matrix[5] = 2.0f / float(h);
        constants.matrix[12] = -1.0f;
        constants.matrix[13] = -1.0f;
        constants.matrix[14] = 0.5f;
        constants.matrix[15] = 1.0f;
        view_w = viewport_w;
        view_h = viewport_h;
    }

    void SetView3D(int32_t w, int32_t h, int32_t viewport_w, int32_t viewport_h, float fov, bool) override {
        const double near_plane = 0.1;
        const double far_plane = 10000.0;
        const double scale = 1.0 / std::tan(double(fov) * 3.14159265358979323846 / 360.0);

        memset(constants.matrix, 0, sizeof(constants.matrix));
        constants.matrix[0] = float(scale * double(h) / double(w));
        constants.matrix[5] = float(-scale);
        constants.matrix[10] = float(far_plane / (near_plane - far_plane));
        constants.matrix[11] = -1.0f;
        constants.matrix[14] = float(near_plane * far_plane / (near_plane - far_plane));
        view_w = viewport_w;
        view_h = viewport_h;
    }

    /* Drawing */

    void DrawTriangles(const float *vertices, int32_t components, const float *texcoords, int32_t vertex_count) override {
        auto context = Context();
        auto texture = Find(textures, bound_texture);
        if (!context || !texture || !texture->image.image || !texture->set || vertex_count <= 0 || view_w <= 0 || view_h <= 0)
            return;
        const auto target = GetTarget(*context);
        if (!target.color)
            return;

        const auto vertex_data = context->Allocate(VkDeviceSize(vertex_count) * sizeof(Vertex), sizeof(float));
        if (!vertex_data.data)
            return;
        auto vertex = (Vertex *)vertex_data.data;
        for (int32_t i = 0; i < vertex_count; i++) {
            *vertex++ = {vertices[0], vertices[1], components == 3 ? vertices[2] : 0.0f, texcoords[0], texcoords[1]};
            vertices += components;
            texcoords += 2;
        }

        // An image cannot be read while drawing to it, so use a copy of its present content
        Texture copy;
        const bool uses_itself = (&texture->image == target.color);
        if (uses_itself) {
            if (!CopyTexture(*context, *texture, copy))
                return;
        } else if (texture->image.layout != VK_IMAGE_LAYOUT_SHADER_READ_ONLY_OPTIMAL) {
            context->Transition(texture->image, VK_IMAGE_LAYOUT_SHADER_READ_ONLY_OPTIMAL);
        }

        const auto pipeline = GetPipeline(*context, bound_target == 0, target.depth != nullptr);
        if (pipeline && BeginRendering(*context, false)) {
            auto commands = context->Commands();
            vkCmdBindPipeline(commands, VK_PIPELINE_BIND_POINT_GRAPHICS, pipeline);

            VkViewport viewport = {0.0f, 0.0f, float(view_w), float(view_h), 0.0f, 1.0f};
            if (auto bound = Find(targets, bound_target)) {
                const auto drawn = Find(textures, bound->texture); // exists, as the target does
                viewport.width *= float(drawn->image.w) / float(drawn->w);
                viewport.height *= float(drawn->image.h) / float(drawn->h);
            } else {
                // Views are aligned with the bottom of the window. This matters while its size is changing.
                viewport.y = float(target.color->h) - float(view_h);
            }
            const VkRect2D scissor = {{0, 0}, {target.color->w, target.color->h}};
            vkCmdSetViewport(commands, 0, 1, &viewport);
            vkCmdSetScissor(commands, 0, 1, &scissor);

            // The caller swaps the directions for textures, because OpenGL has these upside down
            const bool is_clockwise = (cull_mode == CULL_MODE__CLOCKWISE_ONLY) != (bound_target != 0);
            vkCmdSetCullMode(commands, cull_mode == CULL_MODE__NONE ? VK_CULL_MODE_NONE : VK_CULL_MODE_BACK_BIT);
            vkCmdSetFrontFace(commands, is_clockwise ? VK_FRONT_FACE_CLOCKWISE : VK_FRONT_FACE_COUNTER_CLOCKWISE);
            vkCmdSetDepthTestEnable(commands, depth_test && target.depth);
            vkCmdSetDepthWriteEnable(commands, depth_write && target.depth);

            const int sampler = (texture->linear_shrunk ? 1 : 0) | (texture->linear_stretched ? 2 : 0) | (texture->repeat ? 4 : 0);
            const VkDescriptorSet sets[] = {uses_itself ? copy.set : texture->set, sampler_sets[sampler]};
            vkCmdBindDescriptorSets(commands, VK_PIPELINE_BIND_POINT_GRAPHICS, pipeline_layout, 0, 2, sets, 0, nullptr);

            constants.alpha_min = alpha_min;
            vkCmdPushConstants(commands, pipeline_layout, VK_SHADER_STAGE_VERTEX_BIT | VK_SHADER_STAGE_FRAGMENT_BIT, 0, sizeof(constants), &constants);
            vkCmdBindVertexBuffers(commands, 0, 1, &vertex_data.buffer, &vertex_data.offset);
            vkCmdDraw(commands, uint32_t(vertex_count), 1, 0, 0);
        }

        if (uses_itself)
            ReleaseTexture(*context, copy);
    }

    /* SUB _GL: programs with it do not use Vulkan */

    void ResetState() override {}

    void EndUserCode() override {}

  private:
    struct Vertex {
        float x, y, z, u, v;
    };

    struct Constants { // same as in the shaders
        float matrix[16];
        float alpha_min;
    };

    struct Texture {
        VulkanImage image;
        VkDescriptorSet set = VK_NULL_HANDLE;
        VkDescriptorPool pool = VK_NULL_HANDLE;
        int32_t w = 0; // as requested, the image may be smaller
        int32_t h = 0;
        bool linear_shrunk = false;
        bool linear_stretched = true;
        bool repeat = true;
    };

    struct Target {
        int32_t texture = 0;
        int32_t depth_buffer = 0;
    };

    struct TargetImages {
        VulkanImage *color;
        VulkanImage *depth;
    };

    template <typename T> static T *Find(std::unordered_map<int32_t, T> &items, int32_t handle) {
        auto found = items.find(handle);
        return found == items.end() ? nullptr : &found->second;
    }

    // Returns NULL if nothing can be drawn
    VulkanContext *Context() {
        auto context = VulkanContext_Get();
        if (!context)
            return nullptr;
        if (context->Failed()) {
            if (!failure_reported) {
                failure_reported = true;
                gui_alert("Vulkan has stopped working, nothing can be drawn anymore.");
            }
            return nullptr;
        }
        return context;
    }

    TargetImages GetTarget(VulkanContext &context) {
        if (bound_target == 0)
            return {context.window_color.image ? &context.window_color : nullptr, &context.window_depth};

        auto target = Find(targets, bound_target);
        auto texture = target ? Find(textures, target->texture) : nullptr;
        if (!texture || !texture->image.image)
            return {nullptr, nullptr};
        return {&texture->image, Find(depth_buffers, target->depth_buffer)};
    }

    // Continues drawing to the current target
    bool BeginRendering(VulkanContext &context, bool clear) {
        const auto target = GetTarget(context);
        if (target.color && !context.IsRendering())
            context.BeginRendering(*target.color, target.depth, clear);
        return context.IsRendering();
    }

    bool CreateLayouts(VulkanContext &context) {
        VkDescriptorSetLayout *layouts[] = {&image_layout, &sampler_layout};
        const VkDescriptorType types[] = {VK_DESCRIPTOR_TYPE_SAMPLED_IMAGE, VK_DESCRIPTOR_TYPE_SAMPLER};
        for (int i = 0; i < 2; i++) {
            VkDescriptorSetLayoutBinding binding = {};
            binding.descriptorType = types[i];
            binding.descriptorCount = 1;
            binding.stageFlags = VK_SHADER_STAGE_FRAGMENT_BIT;
            VkDescriptorSetLayoutCreateInfo info = {VK_STRUCTURE_TYPE_DESCRIPTOR_SET_LAYOUT_CREATE_INFO};
            info.bindingCount = 1;
            info.pBindings = &binding;
            if (!context.Check(vkCreateDescriptorSetLayout(context.Device(), &info, nullptr, layouts[i]), "creating a descriptor set layout"))
                return false;
        }

        const VkDescriptorSetLayout set_layouts[] = {image_layout, sampler_layout};
        const VkPushConstantRange range = {VK_SHADER_STAGE_VERTEX_BIT | VK_SHADER_STAGE_FRAGMENT_BIT, 0, sizeof(Constants)};
        VkPipelineLayoutCreateInfo info = {VK_STRUCTURE_TYPE_PIPELINE_LAYOUT_CREATE_INFO};
        info.setLayoutCount = 2;
        info.pSetLayouts = set_layouts;
        info.pushConstantRangeCount = 1;
        info.pPushConstantRanges = &range;
        return context.Check(vkCreatePipelineLayout(context.Device(), &info, nullptr, &pipeline_layout), "creating the pipeline layout");
    }

    bool CreateSamplers(VulkanContext &context) {
        const VkDescriptorPoolSize size = {VK_DESCRIPTOR_TYPE_SAMPLER, sampler_count};
        VkDescriptorPoolCreateInfo pool_info = {VK_STRUCTURE_TYPE_DESCRIPTOR_POOL_CREATE_INFO};
        pool_info.maxSets = sampler_count;
        pool_info.poolSizeCount = 1;
        pool_info.pPoolSizes = &size;
        if (!context.Check(vkCreateDescriptorPool(context.Device(), &pool_info, nullptr, &sampler_pool), "creating the sampler pool"))
            return false;

        for (int i = 0; i < sampler_count; i++) {
            VkSamplerCreateInfo info = {VK_STRUCTURE_TYPE_SAMPLER_CREATE_INFO};
            info.minFilter = (i & 1) ? VK_FILTER_LINEAR : VK_FILTER_NEAREST;
            info.magFilter = (i & 2) ? VK_FILTER_LINEAR : VK_FILTER_NEAREST;
            info.addressModeU = info.addressModeV = info.addressModeW = (i & 4) ? VK_SAMPLER_ADDRESS_MODE_REPEAT : VK_SAMPLER_ADDRESS_MODE_CLAMP_TO_EDGE;
            info.mipmapMode = VK_SAMPLER_MIPMAP_MODE_NEAREST;
            info.maxLod = 0.25f; // no mipmaps, but the filter for shrunk images would not be used with 0
            if (!context.Check(vkCreateSampler(context.Device(), &info, nullptr, &samplers[i]), "creating a sampler"))
                return false;

            VkDescriptorSetAllocateInfo set_info = {VK_STRUCTURE_TYPE_DESCRIPTOR_SET_ALLOCATE_INFO};
            set_info.descriptorPool = sampler_pool;
            set_info.descriptorSetCount = 1;
            set_info.pSetLayouts = &sampler_layout;
            if (!context.Check(vkAllocateDescriptorSets(context.Device(), &set_info, &sampler_sets[i]), "allocating a sampler set"))
                return false;

            VkDescriptorImageInfo image_info = {samplers[i], VK_NULL_HANDLE, VK_IMAGE_LAYOUT_UNDEFINED};
            WriteSet(context, sampler_sets[i], VK_DESCRIPTOR_TYPE_SAMPLER, image_info);
        }
        return true;
    }

    static void WriteSet(VulkanContext &context, VkDescriptorSet set, VkDescriptorType type, const VkDescriptorImageInfo &info) {
        VkWriteDescriptorSet write = {VK_STRUCTURE_TYPE_WRITE_DESCRIPTOR_SET};
        write.dstSet = set;
        write.descriptorCount = 1;
        write.descriptorType = type;
        write.pImageInfo = &info;
        vkUpdateDescriptorSets(context.Device(), 1, &write, 0, nullptr);
    }

    // Allows using the texture as a source
    bool CreateTextureSet(VulkanContext &context, Texture &texture) {
        VkDescriptorSetAllocateInfo info = {VK_STRUCTURE_TYPE_DESCRIPTOR_SET_ALLOCATE_INFO};
        info.descriptorSetCount = 1;
        info.pSetLayouts = &image_layout;

        // Most likely there is space in the newest pool
        for (auto pool = image_pools.rbegin(); pool != image_pools.rend() && !texture.set; ++pool) {
            if (pool->free == 0)
                continue;
            info.descriptorPool = pool->pool;
            if (vkAllocateDescriptorSets(context.Device(), &info, &texture.set) == VK_SUCCESS) {
                pool->free--;
                texture.pool = pool->pool;
            } else {
                texture.set = VK_NULL_HANDLE;
            }
        }

        if (!texture.set) {
            const VkDescriptorPoolSize size = {VK_DESCRIPTOR_TYPE_SAMPLED_IMAGE, image_pool_size};
            VkDescriptorPoolCreateInfo pool_info = {VK_STRUCTURE_TYPE_DESCRIPTOR_POOL_CREATE_INFO};
            pool_info.flags = VK_DESCRIPTOR_POOL_CREATE_FREE_DESCRIPTOR_SET_BIT;
            pool_info.maxSets = image_pool_size;
            pool_info.poolSizeCount = 1;
            pool_info.pPoolSizes = &size;
            ImagePool pool = {VK_NULL_HANDLE, image_pool_size};
            if (!context.Check(vkCreateDescriptorPool(context.Device(), &pool_info, nullptr, &pool.pool), "creating a descriptor pool", false))
                return false;
            info.descriptorPool = pool.pool;
            if (context.Check(vkAllocateDescriptorSets(context.Device(), &info, &texture.set), "allocating a descriptor set", false)) {
                pool.free--;
                texture.pool = pool.pool;
            } else {
                texture.set = VK_NULL_HANDLE;
            }
            image_pools.push_back(pool);
            if (!texture.set)
                return false;
        }

        WriteSet(context, texture.set, VK_DESCRIPTOR_TYPE_SAMPLED_IMAGE, {VK_NULL_HANDLE, texture.image.view, VK_IMAGE_LAYOUT_SHADER_READ_ONLY_OPTIMAL});
        return true;
    }

    // Destroys it after the current frame
    void ReleaseTexture(VulkanContext &context, Texture &texture) {
        if (texture.set) {
            context.Defer([this, set = texture.set, pool = texture.pool] {
                auto owner = std::find_if(image_pools.begin(), image_pools.end(), [&](const ImagePool &p) { return p.pool == pool; });
                if (owner == image_pools.end())
                    return; // already released
                vkFreeDescriptorSets(VulkanContext_Get()->Device(), pool, 1, &set);
                owner->free++;
            });
        }
        context.DestroyImage(texture.image);
        texture.set = VK_NULL_HANDLE;
    }

    bool CopyTexture(VulkanContext &context, Texture &source, Texture &copy) {
        if (!context.CreateImage(copy.image, source.image.w, source.image.h, VulkanContext::texture_format,
                                 VK_IMAGE_USAGE_SAMPLED_BIT | VK_IMAGE_USAGE_TRANSFER_DST_BIT, VK_SAMPLE_COUNT_1_BIT, VK_IMAGE_ASPECT_COLOR_BIT))
            return false;
        if (!CreateTextureSet(context, copy)) {
            context.DestroyImage(copy.image);
            return false;
        }

        context.Transition(source.image, VK_IMAGE_LAYOUT_TRANSFER_SRC_OPTIMAL);
        context.Transition(copy.image, VK_IMAGE_LAYOUT_TRANSFER_DST_OPTIMAL);
        VkImageCopy region = {};
        region.srcSubresource = region.dstSubresource = {VK_IMAGE_ASPECT_COLOR_BIT, 0, 0, 1};
        region.extent = {source.image.w, source.image.h, 1};
        vkCmdCopyImage(context.Commands(), source.image.image, source.image.layout, copy.image.image, copy.image.layout, 1, &region);
        context.Transition(copy.image, VK_IMAGE_LAYOUT_SHADER_READ_ONLY_OPTIMAL);
        return true;
    }

    // Pipelines are created when they are needed first
    VkPipeline GetPipeline(VulkanContext &context, bool is_window, bool has_depth) {
        auto &pipeline = pipelines[(blend ? 1 : 0) | (is_window ? 2 : 0) | (has_depth ? 4 : 0)];
        if (pipeline)
            return pipeline;

        VkPipelineShaderStageCreateInfo stages[2] = {{VK_STRUCTURE_TYPE_PIPELINE_SHADER_STAGE_CREATE_INFO},
                                                     {VK_STRUCTURE_TYPE_PIPELINE_SHADER_STAGE_CREATE_INFO}};
        stages[0].stage = VK_SHADER_STAGE_VERTEX_BIT;
        stages[1].stage = VK_SHADER_STAGE_FRAGMENT_BIT;
        stages[0].pName = stages[1].pName = "main";
        VkShaderModuleCreateInfo module_info = {VK_STRUCTURE_TYPE_SHADER_MODULE_CREATE_INFO};
        module_info.codeSize = sizeof(triangles_vert_spv);
        module_info.pCode = triangles_vert_spv;
        bool ok = context.Check(vkCreateShaderModule(context.Device(), &module_info, nullptr, &stages[0].module), "creating the vertex shader");
        module_info.codeSize = sizeof(triangles_frag_spv);
        module_info.pCode = triangles_frag_spv;
        ok = context.Check(vkCreateShaderModule(context.Device(), &module_info, nullptr, &stages[1].module), "creating the fragment shader") && ok;

        const VkVertexInputBindingDescription binding = {0, sizeof(Vertex), VK_VERTEX_INPUT_RATE_VERTEX};
        const VkVertexInputAttributeDescription attributes[] = {{0, 0, VK_FORMAT_R32G32B32_SFLOAT, offsetof(Vertex, x)},
                                                                {1, 0, VK_FORMAT_R32G32_SFLOAT, offsetof(Vertex, u)}};
        VkPipelineVertexInputStateCreateInfo input = {VK_STRUCTURE_TYPE_PIPELINE_VERTEX_INPUT_STATE_CREATE_INFO};
        input.vertexBindingDescriptionCount = 1;
        input.pVertexBindingDescriptions = &binding;
        input.vertexAttributeDescriptionCount = 2;
        input.pVertexAttributeDescriptions = attributes;

        VkPipelineInputAssemblyStateCreateInfo assembly = {VK_STRUCTURE_TYPE_PIPELINE_INPUT_ASSEMBLY_STATE_CREATE_INFO};
        assembly.topology = VK_PRIMITIVE_TOPOLOGY_TRIANGLE_LIST;

        VkPipelineViewportStateCreateInfo viewport = {VK_STRUCTURE_TYPE_PIPELINE_VIEWPORT_STATE_CREATE_INFO};
        viewport.viewportCount = 1;
        viewport.scissorCount = 1;

        VkPipelineRasterizationStateCreateInfo rasterization = {VK_STRUCTURE_TYPE_PIPELINE_RASTERIZATION_STATE_CREATE_INFO};
        rasterization.polygonMode = VK_POLYGON_MODE_FILL;
        rasterization.lineWidth = 1.0f;

        VkPipelineMultisampleStateCreateInfo multisample = {VK_STRUCTURE_TYPE_PIPELINE_MULTISAMPLE_STATE_CREATE_INFO};
        multisample.rasterizationSamples = is_window ? context.window_samples : VK_SAMPLE_COUNT_1_BIT;

        VkPipelineDepthStencilStateCreateInfo depth = {VK_STRUCTURE_TYPE_PIPELINE_DEPTH_STENCIL_STATE_CREATE_INFO};
        depth.depthCompareOp = VK_COMPARE_OP_LESS;

        VkPipelineColorBlendAttachmentState blending = {};
        blending.blendEnable = blend;
        blending.srcColorBlendFactor = VK_BLEND_FACTOR_SRC_ALPHA;
        blending.dstColorBlendFactor = VK_BLEND_FACTOR_ONE_MINUS_SRC_ALPHA;
        blending.colorBlendOp = VK_BLEND_OP_ADD;
        blending.srcAlphaBlendFactor = VK_BLEND_FACTOR_ONE;
        blending.dstAlphaBlendFactor = VK_BLEND_FACTOR_ONE;
        blending.alphaBlendOp = VK_BLEND_OP_ADD;
        blending.colorWriteMask = VK_COLOR_COMPONENT_R_BIT | VK_COLOR_COMPONENT_G_BIT | VK_COLOR_COMPONENT_B_BIT | VK_COLOR_COMPONENT_A_BIT;
        VkPipelineColorBlendStateCreateInfo color = {VK_STRUCTURE_TYPE_PIPELINE_COLOR_BLEND_STATE_CREATE_INFO};
        color.attachmentCount = 1;
        color.pAttachments = &blending;

        const VkDynamicState states[] = {VK_DYNAMIC_STATE_VIEWPORT,   VK_DYNAMIC_STATE_SCISSOR,           VK_DYNAMIC_STATE_CULL_MODE,
                                         VK_DYNAMIC_STATE_FRONT_FACE, VK_DYNAMIC_STATE_DEPTH_TEST_ENABLE, VK_DYNAMIC_STATE_DEPTH_WRITE_ENABLE};
        VkPipelineDynamicStateCreateInfo dynamic = {VK_STRUCTURE_TYPE_PIPELINE_DYNAMIC_STATE_CREATE_INFO};
        dynamic.dynamicStateCount = uint32_t(std::size(states));
        dynamic.pDynamicStates = states;

        const VkFormat format = is_window ? context.window_format : VulkanContext::texture_format;
        VkPipelineRenderingCreateInfo rendering = {VK_STRUCTURE_TYPE_PIPELINE_RENDERING_CREATE_INFO};
        rendering.colorAttachmentCount = 1;
        rendering.pColorAttachmentFormats = &format;
        rendering.depthAttachmentFormat = has_depth ? context.depth_format : VK_FORMAT_UNDEFINED;

        VkGraphicsPipelineCreateInfo info = {VK_STRUCTURE_TYPE_GRAPHICS_PIPELINE_CREATE_INFO, &rendering};
        info.stageCount = 2;
        info.pStages = stages;
        info.pVertexInputState = &input;
        info.pInputAssemblyState = &assembly;
        info.pViewportState = &viewport;
        info.pRasterizationState = &rasterization;
        info.pMultisampleState = &multisample;
        info.pDepthStencilState = &depth;
        info.pColorBlendState = &color;
        info.pDynamicState = &dynamic;
        info.layout = pipeline_layout;
        if (ok && !context.Check(vkCreateGraphicsPipelines(context.Device(), VK_NULL_HANDLE, 1, &info, nullptr, &pipeline), "creating a pipeline"))
            pipeline = VK_NULL_HANDLE;

        for (auto &stage : stages)
            vkDestroyShaderModule(context.Device(), stage.module, nullptr);
        return pipeline;
    }

    // The device is about to be destroyed
    void Release() {
        auto context = VulkanContext_Get();
        if (!context)
            return;
        for (auto &texture : textures)
            context->DestroyImage(texture.second.image);
        for (auto &depth : depth_buffers)
            context->DestroyImage(depth.second);
        textures.clear();
        depth_buffers.clear();
        targets.clear();
        bound_texture = bound_target = 0;

        const VkDevice device = context->Device();
        for (auto &pipeline : pipelines) {
            vkDestroyPipeline(device, pipeline, nullptr);
            pipeline = VK_NULL_HANDLE;
        }
        for (auto &sampler : samplers) {
            vkDestroySampler(device, sampler, nullptr);
            sampler = VK_NULL_HANDLE;
        }
        for (auto &pool : image_pools)
            vkDestroyDescriptorPool(device, pool.pool, nullptr);
        image_pools.clear();
        vkDestroyDescriptorPool(device, sampler_pool, nullptr);
        vkDestroyPipelineLayout(device, pipeline_layout, nullptr);
        vkDestroyDescriptorSetLayout(device, image_layout, nullptr);
        vkDestroyDescriptorSetLayout(device, sampler_layout, nullptr);
        sampler_pool = VK_NULL_HANDLE;
        pipeline_layout = VK_NULL_HANDLE;
        image_layout = sampler_layout = VK_NULL_HANDLE;
    }

    static constexpr int sampler_count = 8;
    static constexpr uint32_t image_pool_size = 256;

    struct ImagePool {
        VkDescriptorPool pool;
        uint32_t free;
    };

    VkDescriptorSetLayout image_layout = VK_NULL_HANDLE;
    VkDescriptorSetLayout sampler_layout = VK_NULL_HANDLE;
    VkPipelineLayout pipeline_layout = VK_NULL_HANDLE;
    VkPipeline pipelines[8] = {};
    std::vector<ImagePool> image_pools;
    VkDescriptorPool sampler_pool = VK_NULL_HANDLE;
    VkSampler samplers[sampler_count] = {};
    VkDescriptorSet sampler_sets[sampler_count] = {};
    bool failure_reported = false;

    int32_t next_handle = 1;
    std::unordered_map<int32_t, Texture> textures;
    std::unordered_map<int32_t, Target> targets;
    std::unordered_map<int32_t, VulkanImage> depth_buffers;
    int32_t bound_texture = 0;
    int32_t bound_target = 0;

    bool blend = false;
    bool depth_test = true;
    bool depth_write = true;
    float alpha_min = -1.0f;
    int32_t cull_mode = CULL_MODE__NONE;
    int32_t view_w = 0;
    int32_t view_h = 0;
    Constants constants = {};
};

Renderer &Renderer_GetVulkan() {
    // Never destroyed, as the window may still be in use while the program exits
    static auto renderer = new RendererVK;
    return *renderer;
}
