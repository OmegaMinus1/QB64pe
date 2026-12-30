#include "vulkan-context.h"

#include "logging.h"

#include <algorithm>
#include <cstdlib>
#include <cstring>

namespace vulkan_functions {
#define VULKAN_DEFINE(name) PFN_##name name = nullptr;
    VULKAN_INSTANCE_FUNCTIONS(VULKAN_DEFINE)
    VULKAN_DEVICE_FUNCTIONS(VULKAN_DEFINE)
#undef VULKAN_DEFINE
} // namespace vulkan_functions

static VulkanContext *current_context = nullptr;

VulkanContext *VulkanContext_Get() {
    return current_context;
}

void VulkanContext_Set(VulkanContext *context) {
    current_context = context;
}

VulkanContext::~VulkanContext() {
    Destroy();
}

bool VulkanContext::Check(VkResult result, const char *what, bool required) {
    if (result >= 0)
        return true;

    libqb_log_error("Vulkan: %s failed (%d)", what, int(result));

    // There is no way to continue after losing the device, or without something needed for each frame
    if (required || result == VK_ERROR_DEVICE_LOST)
        failed = true;
    return false;
}

//----------------------------------------------------------------------------------------------------------------------
// Device
//----------------------------------------------------------------------------------------------------------------------

static VKAPI_ATTR VkBool32 VKAPI_CALL DebugMessage(VkDebugUtilsMessageSeverityFlagBitsEXT severity, VkDebugUtilsMessageTypeFlagsEXT,
                                                   const VkDebugUtilsMessengerCallbackDataEXT *data, void *) {
    if (severity >= VK_DEBUG_UTILS_MESSAGE_SEVERITY_ERROR_BIT_EXT)
        libqb_log_error("Vulkan validation: %s", data->pMessage);
    else
        libqb_log_warn("Vulkan validation: %s", data->pMessage);
    return VK_FALSE;
}

static bool HasExtension(const std::vector<VkExtensionProperties> &extensions, const char *name) {
    return std::any_of(extensions.begin(), extensions.end(),
                       [name](const VkExtensionProperties &extension) { return strcmp(extension.extensionName, name) == 0; });
}

bool VulkanContext::CreateInstance() {
    if (!glfwVulkanSupported()) {
        libqb_log_info("Vulkan: no driver installed");
        return false;
    }

    auto get_instance_function = [this](const char *name) { return glfwGetInstanceProcAddress(instance, name); };

    uint32_t extension_count = 0;
    const char **required = glfwGetRequiredInstanceExtensions(&extension_count);
    if (!required) {
        libqb_log_info("Vulkan: cannot show anything in a window");
        return false;
    }
    std::vector<const char *> extensions(required, required + extension_count);
    std::vector<const char *> layers;

    // Both are needed by VK_EXT_swapchain_maintenance1
    const char *present_extensions[] = {VK_KHR_GET_SURFACE_CAPABILITIES_2_EXTENSION_NAME, VK_EXT_SURFACE_MAINTENANCE_1_EXTENSION_NAME};
    uint32_t available_count = 0;
    std::vector<VkExtensionProperties> available;
    if (auto enumerate = (PFN_vkEnumerateInstanceExtensionProperties)get_instance_function("vkEnumerateInstanceExtensionProperties")) {
        enumerate(nullptr, &available_count, nullptr);
        available.resize(available_count);
        enumerate(nullptr, &available_count, available.data());
    }
    present_fences_supported = HasExtension(available, present_extensions[0]) && HasExtension(available, present_extensions[1]);
    if (present_fences_supported)
        extensions.insert(extensions.end(), std::begin(present_extensions), std::end(present_extensions));

    const char *debug_value = getenv("QB64PE_VULKAN_DEBUG");
    const bool debug = debug_value && strcmp(debug_value, "1") == 0;
    if (debug) {
        extensions.push_back(VK_EXT_DEBUG_UTILS_EXTENSION_NAME);
        layers.push_back("VK_LAYER_KHRONOS_validation");
    }

    VkApplicationInfo application = {VK_STRUCTURE_TYPE_APPLICATION_INFO};
    application.pEngineName = "QB64-PE";
    application.apiVersion = VK_API_VERSION_1_3;

    VkInstanceCreateInfo info = {VK_STRUCTURE_TYPE_INSTANCE_CREATE_INFO};
    info.pApplicationInfo = &application;
    info.enabledExtensionCount = uint32_t(extensions.size());
    info.ppEnabledExtensionNames = extensions.data();
    info.enabledLayerCount = uint32_t(layers.size());
    info.ppEnabledLayerNames = layers.data();

    auto create_instance = (PFN_vkCreateInstance)get_instance_function("vkCreateInstance");
    if (!create_instance)
        return false;
    const VkResult result = create_instance(&info, nullptr, &instance);
    if (result != VK_SUCCESS) {
        libqb_log_info("Vulkan: cannot create the instance (%d)", int(result));
        instance = VK_NULL_HANDLE;
        return false;
    }

#define VULKAN_LOAD(name)                                                                                                                                      \
    name = (PFN_##name)get_instance_function(#name);                                                                                                           \
    if (!name) {                                                                                                                                               \
        libqb_log_info("Vulkan: missing function %s", #name);                                                                                                  \
        return false;                                                                                                                                          \
    }
    VULKAN_INSTANCE_FUNCTIONS(VULKAN_LOAD)
#undef VULKAN_LOAD

    if (debug) {
        VkDebugUtilsMessengerCreateInfoEXT messenger_info = {VK_STRUCTURE_TYPE_DEBUG_UTILS_MESSENGER_CREATE_INFO_EXT};
        messenger_info.messageSeverity = VK_DEBUG_UTILS_MESSAGE_SEVERITY_WARNING_BIT_EXT | VK_DEBUG_UTILS_MESSAGE_SEVERITY_ERROR_BIT_EXT;
        messenger_info.messageType = VK_DEBUG_UTILS_MESSAGE_TYPE_GENERAL_BIT_EXT | VK_DEBUG_UTILS_MESSAGE_TYPE_VALIDATION_BIT_EXT;
        messenger_info.pfnUserCallback = DebugMessage;
        auto create_messenger = (PFN_vkCreateDebugUtilsMessengerEXT)get_instance_function("vkCreateDebugUtilsMessengerEXT");
        if (create_messenger && create_messenger(instance, &messenger_info, nullptr, &messenger) == VK_SUCCESS)
            libqb_log_info("Vulkan: validation is active");
    }

    return true;
}

// Checks if everything needed is available, and remembers what to use
bool VulkanContext::SelectDevice(VkPhysicalDevice candidate) {
    vkGetPhysicalDeviceProperties(candidate, &properties);

    auto unsuitable = [this](const char *reason) {
        libqb_log_info("Vulkan: not using %s, %s", properties.deviceName, reason);
        return false;
    };

    if (properties.deviceType == VK_PHYSICAL_DEVICE_TYPE_CPU)
        return unsuitable("it is emulated by software");
    if (properties.apiVersion < VK_API_VERSION_1_3)
        return unsuitable("it does not support Vulkan 1.3");

    VkPhysicalDeviceVulkan13Features features13 = {VK_STRUCTURE_TYPE_PHYSICAL_DEVICE_VULKAN_1_3_FEATURES};
    VkPhysicalDeviceFeatures2 features = {VK_STRUCTURE_TYPE_PHYSICAL_DEVICE_FEATURES_2, &features13};
    vkGetPhysicalDeviceFeatures2(candidate, &features);
    if (!features13.dynamicRendering || !features13.synchronization2)
        return unsuitable("it lacks required features");

    uint32_t count = 0;
    vkEnumerateDeviceExtensionProperties(candidate, nullptr, &count, nullptr);
    std::vector<VkExtensionProperties> extensions(count);
    vkEnumerateDeviceExtensionProperties(candidate, nullptr, &count, extensions.data());
    if (!HasExtension(extensions, VK_KHR_SWAPCHAIN_EXTENSION_NAME))
        return unsuitable("it has no display output");

    vkGetPhysicalDeviceQueueFamilyProperties(candidate, &count, nullptr);
    std::vector<VkQueueFamilyProperties> families(count);
    vkGetPhysicalDeviceQueueFamilyProperties(candidate, &count, families.data());
    uint32_t family = 0;
    while (family < count && !((families[family].queueFlags & VK_QUEUE_GRAPHICS_BIT) && glfwGetPhysicalDevicePresentationSupport(instance, candidate, family)))
        family++;
    if (family == count)
        return unsuitable("it cannot draw to a window");

    VkFormatProperties format;
    vkGetPhysicalDeviceFormatProperties(candidate, texture_format, &format);
    const VkFormatFeatureFlags needed = VK_FORMAT_FEATURE_SAMPLED_IMAGE_BIT | VK_FORMAT_FEATURE_SAMPLED_IMAGE_FILTER_LINEAR_BIT |
                                        VK_FORMAT_FEATURE_COLOR_ATTACHMENT_BLEND_BIT | VK_FORMAT_FEATURE_TRANSFER_SRC_BIT | VK_FORMAT_FEATURE_TRANSFER_DST_BIT;
    if ((format.optimalTilingFeatures & needed) != needed)
        return unsuitable("it does not support the pixel format");

    // Vulkan guarantees one of these. 24 bits is what OpenGL uses.
    depth_format = VK_FORMAT_D32_SFLOAT;
    vkGetPhysicalDeviceFormatProperties(candidate, VK_FORMAT_X8_D24_UNORM_PACK32, &format);
    if (format.optimalTilingFeatures & VK_FORMAT_FEATURE_DEPTH_STENCIL_ATTACHMENT_BIT)
        depth_format = VK_FORMAT_X8_D24_UNORM_PACK32;

    const VkSampleCountFlags samples = properties.limits.framebufferColorSampleCounts & properties.limits.framebufferDepthSampleCounts;
    window_samples = (samples & VK_SAMPLE_COUNT_4_BIT) ? VK_SAMPLE_COUNT_4_BIT : VK_SAMPLE_COUNT_1_BIT;

    if (HasExtension(extensions, VK_EXT_SWAPCHAIN_MAINTENANCE_1_EXTENSION_NAME)) {
        VkPhysicalDeviceSwapchainMaintenance1FeaturesEXT maintenance = {VK_STRUCTURE_TYPE_PHYSICAL_DEVICE_SWAPCHAIN_MAINTENANCE_1_FEATURES_EXT};
        features = {VK_STRUCTURE_TYPE_PHYSICAL_DEVICE_FEATURES_2, &maintenance};
        vkGetPhysicalDeviceFeatures2(candidate, &features);
        present_fences_supported = present_fences_supported && maintenance.swapchainMaintenance1;
    } else {
        present_fences_supported = false;
    }

    physical_device = candidate;
    queue_family = family;
    vkGetPhysicalDeviceMemoryProperties(physical_device, &memory_properties);
    return true;
}

bool VulkanContext::CreateDevice() {
    if (!CreateInstance())
        return false;

    // The first one is preferred by the system
    uint32_t count = 0;
    vkEnumeratePhysicalDevices(instance, &count, nullptr);
    std::vector<VkPhysicalDevice> candidates(count);
    vkEnumeratePhysicalDevices(instance, &count, candidates.data());
    const bool instance_supports_present_fences = present_fences_supported;
    if (std::none_of(candidates.begin(), candidates.end(), [&](VkPhysicalDevice candidate) {
            present_fences_supported = instance_supports_present_fences;
            return SelectDevice(candidate);
        })) {
        libqb_log_info("Vulkan: no suitable graphics card");
        return false;
    }

    const float priority = 1.0f;
    VkDeviceQueueCreateInfo queue_info = {VK_STRUCTURE_TYPE_DEVICE_QUEUE_CREATE_INFO};
    queue_info.queueFamilyIndex = queue_family;
    queue_info.queueCount = 1;
    queue_info.pQueuePriorities = &priority;

    VkPhysicalDeviceVulkan13Features features = {VK_STRUCTURE_TYPE_PHYSICAL_DEVICE_VULKAN_1_3_FEATURES};
    features.dynamicRendering = VK_TRUE;
    features.synchronization2 = VK_TRUE;

    VkPhysicalDeviceSwapchainMaintenance1FeaturesEXT maintenance = {VK_STRUCTURE_TYPE_PHYSICAL_DEVICE_SWAPCHAIN_MAINTENANCE_1_FEATURES_EXT};
    maintenance.swapchainMaintenance1 = VK_TRUE;
    if (present_fences_supported)
        features.pNext = &maintenance;

    const char *extensions[] = {VK_KHR_SWAPCHAIN_EXTENSION_NAME, VK_EXT_SWAPCHAIN_MAINTENANCE_1_EXTENSION_NAME};
    VkDeviceCreateInfo info = {VK_STRUCTURE_TYPE_DEVICE_CREATE_INFO, &features};
    info.queueCreateInfoCount = 1;
    info.pQueueCreateInfos = &queue_info;
    info.enabledExtensionCount = present_fences_supported ? 2 : 1;
    info.ppEnabledExtensionNames = extensions;
    if (!Check(vkCreateDevice(physical_device, &info, nullptr, &device), "creating the device"))
        return false;

#define VULKAN_LOAD(name)                                                                                                                                      \
    name = (PFN_##name)vkGetDeviceProcAddr(device, #name);                                                                                                     \
    if (!name) {                                                                                                                                               \
        libqb_log_info("Vulkan: missing function %s", #name);                                                                                                  \
        return false;                                                                                                                                          \
    }
    VULKAN_DEVICE_FUNCTIONS(VULKAN_LOAD)
#undef VULKAN_LOAD

    vkGetDeviceQueue(device, queue_family, 0, &queue);

    libqb_log_trace("Vulkan renderer: %s", properties.deviceName);
    libqb_log_trace("Vulkan version: %u.%u.%u", VK_API_VERSION_MAJOR(properties.apiVersion), VK_API_VERSION_MINOR(properties.apiVersion),
                    VK_API_VERSION_PATCH(properties.apiVersion));

    return CreateFrames();
}

void VulkanContext::Destroy() {
    if (device && vkDeviceWaitIdle && vkDestroyDevice) {
        WaitForPresents(1000 * 1000 * 1000);
        vkDeviceWaitIdle(device);

        if (before_destroy)
            before_destroy();
        before_destroy = nullptr;

        // These can defer something again
        while (std::any_of(std::begin(frames), std::end(frames), [](const Frame &frame) { return !frame.deferred.empty(); })) {
            for (auto &frame : frames)
                RunDeferred(frame);
        }
        DestroySwapchain();
        present_fences.insert(present_fences.end(), free_present_fences.begin(), free_present_fences.end());
        for (auto fence : present_fences)
            vkDestroyFence(device, fence, nullptr);
        present_fences.clear();
        free_present_fences.clear();
        DestroyImageNow(window_color);
        DestroyImageNow(window_depth);

        for (auto &frame : frames) {
            for (auto &buffer : frame.buffers)
                DestroyBuffer(buffer);
            vkDestroyCommandPool(device, frame.pool, nullptr);
            vkDestroyFence(device, frame.fence, nullptr);
            vkDestroySemaphore(device, frame.acquired, nullptr);
            frame = Frame();
        }
        for (auto &buffer : free_buffers)
            DestroyBuffer(buffer);
        free_buffers.clear();
        for (auto &block : memory_blocks)
            vkFreeMemory(device, block.memory, nullptr);
        memory_blocks.clear();

        vkDestroyDevice(device, nullptr);
    }
    device = VK_NULL_HANDLE;

    if (instance && vkDestroyInstance) {
        if (surface)
            vkDestroySurfaceKHR(instance, surface, nullptr);
        if (messenger) {
            auto destroy_messenger = (PFN_vkDestroyDebugUtilsMessengerEXT)glfwGetInstanceProcAddress(instance, "vkDestroyDebugUtilsMessengerEXT");
            if (destroy_messenger)
                destroy_messenger(instance, messenger, nullptr);
        }
        vkDestroyInstance(instance, nullptr);
    }
    surface = VK_NULL_HANDLE;
    messenger = VK_NULL_HANDLE;
    instance = VK_NULL_HANDLE;
}

//----------------------------------------------------------------------------------------------------------------------
// Memory
//----------------------------------------------------------------------------------------------------------------------

int32_t VulkanContext::FindMemoryType(uint32_t types, VkMemoryPropertyFlags flags) const {
    for (uint32_t i = 0; i < memory_properties.memoryTypeCount; i++) {
        if ((types & (1u << i)) && (memory_properties.memoryTypes[i].propertyFlags & flags) == flags)
            return int32_t(i);
    }
    return -1;
}

static constexpr VkDeviceSize memory_block_size = 64 * 1024 * 1024;

// The number of allocations is limited, so images share larger blocks. Programs may use thousands of small images.
bool VulkanContext::AllocateMemory(VulkanMemory &memory, const VkMemoryRequirements &requirements) {
    int32_t type = FindMemoryType(requirements.memoryTypeBits, VK_MEMORY_PROPERTY_DEVICE_LOCAL_BIT);
    if (type < 0)
        type = FindMemoryType(requirements.memoryTypeBits, 0);
    if (type < 0)
        return false;

    VkMemoryAllocateInfo info = {VK_STRUCTURE_TYPE_MEMORY_ALLOCATE_INFO};
    info.memoryTypeIndex = uint32_t(type);

    memory.size = requirements.size;
    memory.offset = 0;
    memory.dedicated = requirements.size > memory_block_size / 4;

    if (memory.dedicated) {
        info.allocationSize = requirements.size;
        return vkAllocateMemory(device, &info, nullptr, &memory.memory) == VK_SUCCESS;
    }

    for (int attempt = 0; attempt < 2; attempt++) {
        for (auto &block : memory_blocks) {
            if (block.type != uint32_t(type))
                continue;
            for (auto range = block.free.begin(); range != block.free.end(); ++range) {
                const VkDeviceSize offset = (range->offset + requirements.alignment - 1) / requirements.alignment * requirements.alignment;
                const VkDeviceSize end = range->offset + range->size;
                if (offset + requirements.size > end)
                    continue;

                const MemoryBlock::Range before = {range->offset, offset - range->offset};
                const MemoryBlock::Range after = {offset + requirements.size, end - offset - requirements.size};
                range = block.free.erase(range);
                if (after.size)
                    range = block.free.insert(range, after);
                if (before.size)
                    block.free.insert(range, before);

                memory.memory = block.memory;
                memory.offset = offset;
                return true;
            }
        }

        if (attempt == 0) {
            MemoryBlock block;
            info.allocationSize = memory_block_size;
            if (vkAllocateMemory(device, &info, nullptr, &block.memory) != VK_SUCCESS)
                return false;
            block.type = uint32_t(type);
            block.free.push_back({0, memory_block_size});
            memory_blocks.push_back(std::move(block));
        }
    }
    return false;
}

void VulkanContext::FreeMemory(VulkanMemory &memory) {
    if (!memory.memory)
        return;

    if (memory.dedicated) {
        vkFreeMemory(device, memory.memory, nullptr);
    } else {
        auto block = std::find_if(memory_blocks.begin(), memory_blocks.end(), [&](const MemoryBlock &b) { return b.memory == memory.memory; });
        auto &ranges = block->free;
        auto next = std::find_if(ranges.begin(), ranges.end(), [&](const MemoryBlock::Range &range) { return range.offset > memory.offset; });
        auto range = ranges.insert(next, {memory.offset, memory.size});

        // join with the neighbors
        if (range + 1 != ranges.end() && range->offset + range->size == (range + 1)->offset) {
            range->size += (range + 1)->size;
            range = ranges.erase(range + 1) - 1;
        }
        if (range != ranges.begin() && (range - 1)->offset + (range - 1)->size == range->offset) {
            (range - 1)->size += range->size;
            range = ranges.erase(range) - 1;
        }

        // Return unused blocks to the system, but keep one to avoid doing this constantly
        auto is_unused = [&](const MemoryBlock &b) {
            return b.type == block->type && b.free.size() == 1 && b.free[0].offset == 0 && b.free[0].size == memory_block_size;
        };
        if (is_unused(*block) && std::count_if(memory_blocks.begin(), memory_blocks.end(), is_unused) > 1) {
            vkFreeMemory(device, block->memory, nullptr);
            memory_blocks.erase(block);
        }
    }
    memory = VulkanMemory();
}

void VulkanContext::DestroyBuffer(Buffer &buffer) {
    vkDestroyBuffer(device, buffer.buffer, nullptr);
    vkFreeMemory(device, buffer.memory, nullptr);
    buffer = Buffer();
}

VulkanSlice VulkanContext::Allocate(VkDeviceSize size, VkDeviceSize alignment) {
    static constexpr VkDeviceSize minimum_size = 4 * 1024 * 1024;

    Commands(); // the memory belongs to the current frame
    if (failed)
        return {};
    auto &buffers = frames[frame_number % frame_count].buffers;

    if (!buffers.empty()) {
        auto &buffer = buffers.back();
        const VkDeviceSize offset = (buffer.used + alignment - 1) / alignment * alignment;
        if (offset + size <= buffer.size) {
            buffer.used = offset + size;
            return {buffer.buffer, offset, buffer.data + offset};
        }
    }

    // use the smallest free buffer which is large enough
    auto best = free_buffers.end();
    for (auto buffer = free_buffers.begin(); buffer != free_buffers.end(); ++buffer) {
        if (buffer->size >= size && (best == free_buffers.end() || buffer->size < best->size))
            best = buffer;
    }

    Buffer buffer;
    if (best != free_buffers.end()) {
        buffer = *best;
        free_buffers.erase(best);
    } else {
        buffer.size = std::max(size, minimum_size);

        VkBufferCreateInfo info = {VK_STRUCTURE_TYPE_BUFFER_CREATE_INFO};
        info.size = buffer.size;
        info.usage = VK_BUFFER_USAGE_VERTEX_BUFFER_BIT | VK_BUFFER_USAGE_TRANSFER_SRC_BIT;
        if (!Check(vkCreateBuffer(device, &info, nullptr, &buffer.buffer), "creating a buffer", false))
            return {};

        VkMemoryRequirements requirements;
        vkGetBufferMemoryRequirements(device, buffer.buffer, &requirements);
        // Vulkan guarantees such a memory type
        VkMemoryAllocateInfo memory_info = {VK_STRUCTURE_TYPE_MEMORY_ALLOCATE_INFO};
        memory_info.allocationSize = requirements.size;
        memory_info.memoryTypeIndex =
            uint32_t(FindMemoryType(requirements.memoryTypeBits, VK_MEMORY_PROPERTY_HOST_VISIBLE_BIT | VK_MEMORY_PROPERTY_HOST_COHERENT_BIT));
        if (!Check(vkAllocateMemory(device, &memory_info, nullptr, &buffer.memory), "allocating memory for a buffer", false) ||
            !Check(vkBindBufferMemory(device, buffer.buffer, buffer.memory, 0), "binding a buffer", false) ||
            !Check(vkMapMemory(device, buffer.memory, 0, VK_WHOLE_SIZE, 0, (void **)&buffer.data), "mapping a buffer", false)) {
            DestroyBuffer(buffer);
            return {};
        }
    }

    buffer.used = size;
    buffer.last_frame = frame_number;
    buffers.push_back(buffer);
    return {buffer.buffer, 0, buffer.data};
}

//----------------------------------------------------------------------------------------------------------------------
// Images
//----------------------------------------------------------------------------------------------------------------------

bool VulkanContext::CreateImage(VulkanImage &image, uint32_t w, uint32_t h, VkFormat format, VkImageUsageFlags usage, VkSampleCountFlagBits samples,
                                VkImageAspectFlags aspect) {
    image = VulkanImage();
    image.aspect = aspect;
    image.w = w;
    image.h = h;

    VkImageCreateInfo info = {VK_STRUCTURE_TYPE_IMAGE_CREATE_INFO};
    info.imageType = VK_IMAGE_TYPE_2D;
    info.format = format;
    info.extent = {w, h, 1};
    info.mipLevels = 1;
    info.arrayLayers = 1;
    info.samples = samples;
    info.tiling = VK_IMAGE_TILING_OPTIMAL;
    info.usage = usage;
    if (!Check(vkCreateImage(device, &info, nullptr, &image.image), "creating an image", false))
        return false;

    VkMemoryRequirements requirements;
    vkGetImageMemoryRequirements(device, image.image, &requirements);
    if (!AllocateMemory(image.memory, requirements)) {
        Check(VK_ERROR_OUT_OF_DEVICE_MEMORY, "allocating memory for an image", false);
        DestroyImageNow(image);
        return false;
    }

    VkImageViewCreateInfo view_info = {VK_STRUCTURE_TYPE_IMAGE_VIEW_CREATE_INFO};
    view_info.image = image.image;
    view_info.viewType = VK_IMAGE_VIEW_TYPE_2D;
    view_info.format = format;
    view_info.subresourceRange = {aspect, 0, 1, 0, 1};
    if (!Check(vkBindImageMemory(device, image.image, image.memory.memory, image.memory.offset), "binding an image", false) ||
        !Check(vkCreateImageView(device, &view_info, nullptr, &image.view), "creating an image view", false)) {
        DestroyImageNow(image);
        return false;
    }
    return true;
}

void VulkanContext::DestroyImageNow(VulkanImage &image) {
    vkDestroyImageView(device, image.view, nullptr);
    vkDestroyImage(device, image.image, nullptr);
    FreeMemory(image.memory);
    image = VulkanImage();
}

void VulkanContext::DestroyImage(VulkanImage &image) {
    if (image.image)
        Defer([this, old = image]() mutable { DestroyImageNow(old); });
    image = VulkanImage();
}

void VulkanContext::ImageBarrier(VkImage image, VkImageAspectFlags aspect, VkImageLayout from, VkImageLayout to) {
    EndRendering();

    VkImageMemoryBarrier2 barrier = {VK_STRUCTURE_TYPE_IMAGE_MEMORY_BARRIER_2};
    barrier.srcStageMask = barrier.dstStageMask = VK_PIPELINE_STAGE_2_ALL_COMMANDS_BIT;
    barrier.srcAccessMask = VK_ACCESS_2_MEMORY_WRITE_BIT;
    barrier.dstAccessMask = VK_ACCESS_2_MEMORY_READ_BIT | VK_ACCESS_2_MEMORY_WRITE_BIT;
    barrier.oldLayout = from;
    barrier.newLayout = to;
    barrier.srcQueueFamilyIndex = barrier.dstQueueFamilyIndex = VK_QUEUE_FAMILY_IGNORED;
    barrier.image = image;
    barrier.subresourceRange = {aspect, 0, 1, 0, 1};

    VkDependencyInfo info = {VK_STRUCTURE_TYPE_DEPENDENCY_INFO};
    info.imageMemoryBarrierCount = 1;
    info.pImageMemoryBarriers = &barrier;
    vkCmdPipelineBarrier2(Commands(), &info);
}

void VulkanContext::Transition(VulkanImage &image, VkImageLayout layout) {
    if (failed || !image.image)
        return;
    ImageBarrier(image.image, image.aspect, image.layout, layout);
    image.layout = layout;
}

//----------------------------------------------------------------------------------------------------------------------
// Drawing
//----------------------------------------------------------------------------------------------------------------------

void VulkanContext::BeginRendering(VulkanImage &color, VulkanImage *depth, bool clear) {
    if (failed || !color.image)
        return;

    Transition(color, VK_IMAGE_LAYOUT_COLOR_ATTACHMENT_OPTIMAL);
    if (depth)
        Transition(*depth, VK_IMAGE_LAYOUT_DEPTH_ATTACHMENT_OPTIMAL);

    VkRenderingAttachmentInfo color_info = {VK_STRUCTURE_TYPE_RENDERING_ATTACHMENT_INFO};
    color_info.imageView = color.view;
    color_info.imageLayout = color.layout;
    color_info.loadOp = clear ? VK_ATTACHMENT_LOAD_OP_CLEAR : VK_ATTACHMENT_LOAD_OP_LOAD;
    color_info.storeOp = VK_ATTACHMENT_STORE_OP_STORE;
    color_info.clearValue.color = {{0.0f, 0.0f, 0.0f, 1.0f}};

    VkRenderingAttachmentInfo depth_info = {VK_STRUCTURE_TYPE_RENDERING_ATTACHMENT_INFO};
    if (depth) {
        depth_info.imageView = depth->view;
        depth_info.imageLayout = depth->layout;
        depth_info.loadOp = color_info.loadOp;
        depth_info.storeOp = VK_ATTACHMENT_STORE_OP_STORE;
        depth_info.clearValue.depthStencil = {1.0f, 0};
    }

    VkRenderingInfo info = {VK_STRUCTURE_TYPE_RENDERING_INFO};
    info.renderArea.extent = {color.w, color.h};
    info.layerCount = 1;
    info.colorAttachmentCount = 1;
    info.pColorAttachments = &color_info;
    info.pDepthAttachment = depth ? &depth_info : nullptr;
    vkCmdBeginRendering(Commands(), &info);
    rendering = true;
}

void VulkanContext::EndRendering() {
    if (rendering)
        vkCmdEndRendering(Commands());
    rendering = false;
}

//----------------------------------------------------------------------------------------------------------------------
// Frames
//----------------------------------------------------------------------------------------------------------------------

bool VulkanContext::CreateFrames() {
    for (auto &frame : frames) {
        VkCommandPoolCreateInfo pool_info = {VK_STRUCTURE_TYPE_COMMAND_POOL_CREATE_INFO};
        pool_info.flags = VK_COMMAND_POOL_CREATE_TRANSIENT_BIT;
        pool_info.queueFamilyIndex = queue_family;
        if (!Check(vkCreateCommandPool(device, &pool_info, nullptr, &frame.pool), "creating a command pool"))
            return false;

        VkCommandBufferAllocateInfo commands_info = {VK_STRUCTURE_TYPE_COMMAND_BUFFER_ALLOCATE_INFO};
        commands_info.commandPool = frame.pool;
        commands_info.level = VK_COMMAND_BUFFER_LEVEL_PRIMARY;
        commands_info.commandBufferCount = 1;
        VkFenceCreateInfo fence_info = {VK_STRUCTURE_TYPE_FENCE_CREATE_INFO};
        fence_info.flags = VK_FENCE_CREATE_SIGNALED_BIT;
        VkSemaphoreCreateInfo semaphore_info = {VK_STRUCTURE_TYPE_SEMAPHORE_CREATE_INFO};
        if (!Check(vkAllocateCommandBuffers(device, &commands_info, &frame.commands), "allocating a command buffer") ||
            !Check(vkCreateFence(device, &fence_info, nullptr, &frame.fence), "creating a fence") ||
            !Check(vkCreateSemaphore(device, &semaphore_info, nullptr, &frame.acquired), "creating a semaphore"))
            return false;
    }
    return true;
}

void VulkanContext::RunDeferred(Frame &frame) {
    auto functions = std::move(frame.deferred);
    frame.deferred.clear();
    for (auto &function : functions)
        function();
}

VkCommandBuffer VulkanContext::Commands() {
    auto &frame = frames[frame_number % frame_count];
    if (frame_started)
        return frame.commands;
    frame_started = true;

    // Everything used by the previous frame in this slot can be reused or destroyed now
    Check(vkWaitForFences(device, 1, &frame.fence, VK_TRUE, UINT64_MAX), "waiting for a frame");
    RunDeferred(frame);

    for (auto &buffer : frame.buffers)
        free_buffers.push_back(buffer);
    frame.buffers.clear();
    static constexpr uint64_t keep_frames = 120;
    for (auto buffer = free_buffers.begin(); buffer != free_buffers.end();) {
        if (buffer->last_frame + keep_frames < frame_number) {
            DestroyBuffer(*buffer);
            buffer = free_buffers.erase(buffer);
        } else {
            ++buffer;
        }
    }

    VkCommandBufferBeginInfo info = {VK_STRUCTURE_TYPE_COMMAND_BUFFER_BEGIN_INFO};
    info.flags = VK_COMMAND_BUFFER_USAGE_ONE_TIME_SUBMIT_BIT;
    Check(vkResetCommandPool(device, frame.pool, 0), "resetting a command pool");
    Check(vkBeginCommandBuffer(frame.commands, &info), "starting a command buffer");
    return frame.commands;
}

void VulkanContext::Defer(std::function<void()> function) {
    Commands();
    frames[frame_number % frame_count].deferred.push_back(std::move(function));
}

bool VulkanContext::Present() {
    if (failed)
        return true;

    auto commands = Commands();
    auto &frame = frames[frame_number % frame_count];
    EndRendering();

    static constexpr uint64_t acquire_timeout = 500 * 1000 * 1000; // nanoseconds

    // The frame must be submitted in any case, as it may also contain changes of images
    uint32_t index = 0;
    bool show = swapchain && !swapchain_outdated && window_color.image;
    if (show) {
        const VkResult result = vkAcquireNextImageKHR(device, swapchain, acquire_timeout, frame.acquired, VK_NULL_HANDLE, &index);
        if (result == VK_TIMEOUT || result == VK_NOT_READY) {
            show = false; // skip this one instead of blocking the program
        } else if (result == VK_ERROR_OUT_OF_DATE_KHR) {
            swapchain_outdated = true;
            show = false;
        } else if (!Check(result, "acquiring an image of the window")) {
            return true;
        } else if (result == VK_SUBOPTIMAL_KHR) {
            swapchain_outdated = true; // this image is still usable
        }
    }

    if (show) {
        Transition(window_color, VK_IMAGE_LAYOUT_TRANSFER_SRC_OPTIMAL);
        ImageBarrier(swapchain_images[index], VK_IMAGE_ASPECT_COLOR_BIT, VK_IMAGE_LAYOUT_UNDEFINED, VK_IMAGE_LAYOUT_TRANSFER_DST_OPTIMAL);
        if (window_samples != VK_SAMPLE_COUNT_1_BIT) {
            VkImageResolve region = {};
            region.srcSubresource = region.dstSubresource = {VK_IMAGE_ASPECT_COLOR_BIT, 0, 0, 1};
            region.extent = {swapchain_size.width, swapchain_size.height, 1};
            vkCmdResolveImage(commands, window_color.image, window_color.layout, swapchain_images[index], VK_IMAGE_LAYOUT_TRANSFER_DST_OPTIMAL, 1, &region);
        } else {
            VkImageCopy region = {};
            region.srcSubresource = region.dstSubresource = {VK_IMAGE_ASPECT_COLOR_BIT, 0, 0, 1};
            region.extent = {swapchain_size.width, swapchain_size.height, 1};
            vkCmdCopyImage(commands, window_color.image, window_color.layout, swapchain_images[index], VK_IMAGE_LAYOUT_TRANSFER_DST_OPTIMAL, 1, &region);
        }
        ImageBarrier(swapchain_images[index], VK_IMAGE_ASPECT_COLOR_BIT, VK_IMAGE_LAYOUT_TRANSFER_DST_OPTIMAL, VK_IMAGE_LAYOUT_PRESENT_SRC_KHR);
    }

    if (!Check(vkEndCommandBuffer(commands), "finishing a command buffer") || !Check(vkResetFences(device, 1, &frame.fence), "resetting a fence"))
        return true;

    VkCommandBufferSubmitInfo commands_info = {VK_STRUCTURE_TYPE_COMMAND_BUFFER_SUBMIT_INFO};
    commands_info.commandBuffer = commands;
    VkSemaphoreSubmitInfo wait_info = {VK_STRUCTURE_TYPE_SEMAPHORE_SUBMIT_INFO};
    wait_info.semaphore = frame.acquired;
    wait_info.stageMask = VK_PIPELINE_STAGE_2_ALL_COMMANDS_BIT;
    VkSemaphoreSubmitInfo signal_info = {VK_STRUCTURE_TYPE_SEMAPHORE_SUBMIT_INFO};
    signal_info.semaphore = show ? swapchain_rendered[index] : VK_NULL_HANDLE;
    signal_info.stageMask = VK_PIPELINE_STAGE_2_ALL_COMMANDS_BIT;

    VkSubmitInfo2 submit_info = {VK_STRUCTURE_TYPE_SUBMIT_INFO_2};
    submit_info.commandBufferInfoCount = 1;
    submit_info.pCommandBufferInfos = &commands_info;
    submit_info.waitSemaphoreInfoCount = submit_info.signalSemaphoreInfoCount = show ? 1 : 0;
    submit_info.pWaitSemaphoreInfos = &wait_info;
    submit_info.pSignalSemaphoreInfos = &signal_info;
    if (!Check(vkQueueSubmit2(queue, 1, &submit_info, frame.fence), "submitting a frame"))
        return true;

    if (show) {
        VkPresentInfoKHR present_info = {VK_STRUCTURE_TYPE_PRESENT_INFO_KHR};
        present_info.waitSemaphoreCount = 1;
        present_info.pWaitSemaphores = &swapchain_rendered[index];
        present_info.swapchainCount = 1;
        present_info.pSwapchains = &swapchain;
        present_info.pImageIndices = &index;

        VkFence fence = VK_NULL_HANDLE;
        VkSwapchainPresentFenceInfoEXT fence_info = {VK_STRUCTURE_TYPE_SWAPCHAIN_PRESENT_FENCE_INFO_EXT};
        fence_info.swapchainCount = 1;
        fence_info.pFences = &fence;
        if (present_fences_supported) {
            WaitForPresents(0); // makes finished ones available again
            if (free_present_fences.empty()) {
                VkFenceCreateInfo create_info = {VK_STRUCTURE_TYPE_FENCE_CREATE_INFO};
                if (!Check(vkCreateFence(device, &create_info, nullptr, &fence), "creating a present fence"))
                    return true;
            } else {
                fence = free_present_fences.back();
                free_present_fences.pop_back();
            }
            present_fences.push_back(fence);
            present_info.pNext = &fence_info;
        }

        const VkResult result = vkQueuePresentKHR(queue, &present_info);
        if (result == VK_ERROR_OUT_OF_DATE_KHR || result == VK_SUBOPTIMAL_KHR)
            swapchain_outdated = true;
        else
            Check(result, "showing a frame");
        show = (result != VK_ERROR_OUT_OF_DATE_KHR);
    }

    frame_number++;
    frame_started = false;
    return show || !window_visible || failed;
}

//----------------------------------------------------------------------------------------------------------------------
// The window
//----------------------------------------------------------------------------------------------------------------------

#ifdef QB64_WINDOWS
bool VulkanContext::CreateSurface(HWND window) {
    VkWin32SurfaceCreateInfoKHR info = {VK_STRUCTURE_TYPE_WIN32_SURFACE_CREATE_INFO_KHR};
    info.hinstance = GetModuleHandleW(nullptr);
    info.hwnd = window;
    auto create_surface = (PFN_vkCreateWin32SurfaceKHR)glfwGetInstanceProcAddress(instance, "vkCreateWin32SurfaceKHR");
    return create_surface && Check(create_surface(instance, &info, nullptr, &surface), "creating the surface") && InitializeSurface();
}
#else
bool VulkanContext::CreateSurface(GLFWwindow *window) {
    return Check(glfwCreateWindowSurface(instance, window, nullptr, &surface), "creating the surface") && InitializeSurface();
}
#endif

bool VulkanContext::InitializeSurface() {
    VkBool32 supported = VK_FALSE;
    vkGetPhysicalDeviceSurfaceSupportKHR(physical_device, queue_family, surface, &supported);
    VkSurfaceCapabilitiesKHR capabilities;
    if (!supported || !Check(vkGetPhysicalDeviceSurfaceCapabilitiesKHR(physical_device, surface, &capabilities), "querying the surface"))
        return false;
    if (!(capabilities.supportedUsageFlags & VK_IMAGE_USAGE_TRANSFER_DST_BIT)) {
        libqb_log_info("Vulkan: images cannot be copied to the window");
        return false;
    }

    uint32_t count = 0;
    vkGetPhysicalDeviceSurfaceFormatsKHR(physical_device, surface, &count, nullptr);
    std::vector<VkSurfaceFormatKHR> formats(count);
    vkGetPhysicalDeviceSurfaceFormatsKHR(physical_device, surface, &count, formats.data());
    for (const auto &format : formats) {
        // Colors are used as they are, so this must not be one of the sRGB formats
        if (format.colorSpace == VK_COLOR_SPACE_SRGB_NONLINEAR_KHR &&
            (format.format == VK_FORMAT_B8G8R8A8_UNORM || (format.format == VK_FORMAT_R8G8B8A8_UNORM && window_format == VK_FORMAT_UNDEFINED)))
            window_format = format.format;
    }
    if (window_format == VK_FORMAT_UNDEFINED) {
        libqb_log_info("Vulkan: the window has no suitable pixel format");
        return false;
    }

    PrepareWindow();
    return !failed;
}

void VulkanContext::DestroySwapchain() {
    for (auto semaphore : swapchain_rendered)
        vkDestroySemaphore(device, semaphore, nullptr);
    swapchain_rendered.clear();
    swapchain_images.clear();
    vkDestroySwapchainKHR(device, swapchain, nullptr);
    swapchain = VK_NULL_HANDLE;
}

// Waiting until the swapchain is unused can take up to a second while resizing, so destroy it later
void VulkanContext::RetireSwapchain() {
    if (!swapchain)
        return;

    Defer([this, old = swapchain, semaphores = std::move(swapchain_rendered)] {
        // The frames using it are finished, but showing the last one may still wait for its semaphore. So wait once more.
        Defer([this, old, semaphores] {
            for (auto semaphore : semaphores)
                vkDestroySemaphore(device, semaphore, nullptr);
            vkDestroySwapchainKHR(device, old, nullptr);
        });
    });
    swapchain_rendered.clear();
    swapchain_images.clear();
    swapchain = VK_NULL_HANDLE;
}

// Returns false if there are still frames which were not shown after 'timeout' nanoseconds
bool VulkanContext::WaitForPresents(uint64_t timeout) {
    if (!present_fences.empty() && timeout)
        vkWaitForFences(device, uint32_t(present_fences.size()), present_fences.data(), VK_TRUE, timeout);

    for (auto fence = present_fences.begin(); fence != present_fences.end();) {
        if (vkWaitForFences(device, 1, &*fence, VK_TRUE, 0) == VK_SUCCESS) {
            vkResetFences(device, 1, &*fence);
            free_present_fences.push_back(*fence);
            fence = present_fences.erase(fence);
        } else {
            ++fence;
        }
    }
    return present_fences.empty();
}

bool VulkanContext::CreateSwapchain(const VkSurfaceCapabilitiesKHR &capabilities) {
    // Drivers wait here until all frames were shown. This may never happen, as this in turn can require that the window
    // handles its messages, which it does not while we are waiting. So try it again with the next frame instead.
    static constexpr uint64_t present_timeout = 50 * 1000 * 1000; // nanoseconds
    if (!WaitForPresents(present_timeout)) {
        swapchain_outdated = true;
        return true;
    }

    VkSwapchainCreateInfoKHR info = {VK_STRUCTURE_TYPE_SWAPCHAIN_CREATE_INFO_KHR};
    info.surface = surface;
    info.minImageCount = capabilities.minImageCount + 1;
    if (capabilities.maxImageCount)
        info.minImageCount = std::min(info.minImageCount, capabilities.maxImageCount);
    info.imageFormat = window_format;
    info.imageColorSpace = VK_COLOR_SPACE_SRGB_NONLINEAR_KHR;
    info.imageExtent = swapchain_size;
    info.imageArrayLayers = 1;
    info.imageUsage = VK_IMAGE_USAGE_TRANSFER_DST_BIT;
    info.preTransform = capabilities.currentTransform;
    info.compositeAlpha =
        (capabilities.supportedCompositeAlpha & VK_COMPOSITE_ALPHA_OPAQUE_BIT_KHR) ? VK_COMPOSITE_ALPHA_OPAQUE_BIT_KHR : VK_COMPOSITE_ALPHA_INHERIT_BIT_KHR;
    info.presentMode = VK_PRESENT_MODE_FIFO_KHR; // same as a swap interval of 1
    info.clipped = VK_TRUE;
    info.oldSwapchain = swapchain;

    VkSwapchainKHR created = VK_NULL_HANDLE;
    const VkResult result = vkCreateSwapchainKHR(device, &info, nullptr, &created);
    RetireSwapchain();
    if (result == VK_ERROR_OUT_OF_DATE_KHR || result == VK_ERROR_INITIALIZATION_FAILED) {
        // The size has changed meanwhile, so try it again with the next frame
        swapchain_outdated = true;
        return true;
    }
    if (!Check(result, "creating the swapchain"))
        return false;
    swapchain = created;

    uint32_t count = 0;
    vkGetSwapchainImagesKHR(device, swapchain, &count, nullptr);
    swapchain_images.resize(count);
    if (!Check(vkGetSwapchainImagesKHR(device, swapchain, &count, swapchain_images.data()), "getting the images of the window"))
        return false;

    for (uint32_t i = 0; i < count; i++) {
        VkSemaphoreCreateInfo semaphore_info = {VK_STRUCTURE_TYPE_SEMAPHORE_CREATE_INFO};
        VkSemaphore semaphore = VK_NULL_HANDLE;
        if (!Check(vkCreateSemaphore(device, &semaphore_info, nullptr, &semaphore), "creating a semaphore"))
            return false;
        swapchain_rendered.push_back(semaphore);
    }

    swapchain_outdated = false;
    return true;
}

void VulkanContext::PrepareWindow() {
    if (failed)
        return;

    VkSurfaceCapabilitiesKHR capabilities;
    if (!Check(vkGetPhysicalDeviceSurfaceCapabilitiesKHR(physical_device, surface, &capabilities), "querying the surface"))
        return;

    VkExtent2D size = capabilities.currentExtent;
    window_visible = (size.width != 0 && size.height != 0 && size.width != UINT32_MAX);
    if (!window_visible) {
        // Nothing can be shown while minimized, but drawing needs some image
        swapchain_outdated = true;
        if (window_color.image)
            return;
        size = {1, 1};
    } else if (!swapchain || swapchain_outdated || size.width != swapchain_size.width || size.height != swapchain_size.height) {
        swapchain_size = size;
        if (!CreateSwapchain(capabilities))
            return;
    }

    if (!window_color.image || window_color.w != size.width || window_color.h != size.height) {
        EndRendering();
        DestroyImage(window_color);
        DestroyImage(window_depth);
        if (CreateImage(window_color, size.width, size.height, window_format, VK_IMAGE_USAGE_COLOR_ATTACHMENT_BIT | VK_IMAGE_USAGE_TRANSFER_SRC_BIT,
                        window_samples, VK_IMAGE_ASPECT_COLOR_BIT) &&
            CreateImage(window_depth, size.width, size.height, depth_format, VK_IMAGE_USAGE_DEPTH_STENCIL_ATTACHMENT_BIT, window_samples,
                        VK_IMAGE_ASPECT_DEPTH_BIT)) {
            // the content is undefined otherwise
            BeginRendering(window_color, &window_depth, true);
            EndRendering();
        } else {
            failed = true;
        }
    }
}
