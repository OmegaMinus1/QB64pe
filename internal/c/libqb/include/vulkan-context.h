//----------------------------------------------------------------------------------------------------------------------
// Vulkan device, memory, frames and presentation
//
// Shared by window-surface-vk.cpp, which owns the window side of it, and renderer-vk.cpp, which records the drawing.
// This needs Vulkan 1.3. Set the environment variable QB64PE_VULKAN_DEBUG=1 to use the validation layer of the Vulkan
// SDK, its messages are written to the log.
//
// All functions must be called on the thread owning the window.
//----------------------------------------------------------------------------------------------------------------------

#pragma once

#include "libqb-common.h"

#define VK_NO_PROTOTYPES
#include <vulkan/vulkan_core.h>

#define GLFW_INCLUDE_NONE
#include <GLFW/glfw3.h>

#ifdef QB64_WINDOWS
#    include <windows.h>

#    include <vulkan/vulkan_win32.h>
#endif

// Vulkan structures are used with only the first field given, everything else is 0
#pragma GCC diagnostic ignored "-Wmissing-field-initializers"

#include <cstdint>
#include <functional>
#include <vector>

// Functions loaded with the instance or device
#define VULKAN_INSTANCE_FUNCTIONS(F)                                                                                                                           \
    F(vkDestroyInstance)                                                                                                                                       \
    F(vkEnumeratePhysicalDevices)                                                                                                                              \
    F(vkEnumerateDeviceExtensionProperties)                                                                                                                    \
    F(vkGetPhysicalDeviceProperties)                                                                                                                           \
    F(vkGetPhysicalDeviceFeatures2)                                                                                                                            \
    F(vkGetPhysicalDeviceQueueFamilyProperties)                                                                                                                \
    F(vkGetPhysicalDeviceMemoryProperties)                                                                                                                     \
    F(vkGetPhysicalDeviceFormatProperties)                                                                                                                     \
    F(vkGetPhysicalDeviceSurfaceSupportKHR)                                                                                                                    \
    F(vkGetPhysicalDeviceSurfaceCapabilitiesKHR)                                                                                                               \
    F(vkGetPhysicalDeviceSurfaceFormatsKHR)                                                                                                                    \
    F(vkDestroySurfaceKHR)                                                                                                                                     \
    F(vkCreateDevice)                                                                                                                                          \
    F(vkGetDeviceProcAddr)

#define VULKAN_DEVICE_FUNCTIONS(F)                                                                                                                             \
    F(vkDestroyDevice)                                                                                                                                         \
    F(vkGetDeviceQueue)                                                                                                                                        \
    F(vkDeviceWaitIdle)                                                                                                                                        \
    F(vkCreateSwapchainKHR)                                                                                                                                    \
    F(vkDestroySwapchainKHR)                                                                                                                                   \
    F(vkGetSwapchainImagesKHR)                                                                                                                                 \
    F(vkAcquireNextImageKHR)                                                                                                                                   \
    F(vkQueuePresentKHR)                                                                                                                                       \
    F(vkQueueSubmit2)                                                                                                                                          \
    F(vkCreateCommandPool)                                                                                                                                     \
    F(vkDestroyCommandPool)                                                                                                                                    \
    F(vkResetCommandPool)                                                                                                                                      \
    F(vkAllocateCommandBuffers)                                                                                                                                \
    F(vkBeginCommandBuffer)                                                                                                                                    \
    F(vkEndCommandBuffer)                                                                                                                                      \
    F(vkCreateFence)                                                                                                                                           \
    F(vkDestroyFence)                                                                                                                                          \
    F(vkWaitForFences)                                                                                                                                         \
    F(vkResetFences)                                                                                                                                           \
    F(vkCreateSemaphore)                                                                                                                                       \
    F(vkDestroySemaphore)                                                                                                                                      \
    F(vkAllocateMemory)                                                                                                                                        \
    F(vkFreeMemory)                                                                                                                                            \
    F(vkMapMemory)                                                                                                                                             \
    F(vkCreateBuffer)                                                                                                                                          \
    F(vkDestroyBuffer)                                                                                                                                         \
    F(vkGetBufferMemoryRequirements)                                                                                                                           \
    F(vkBindBufferMemory)                                                                                                                                      \
    F(vkCreateImage)                                                                                                                                           \
    F(vkDestroyImage)                                                                                                                                          \
    F(vkGetImageMemoryRequirements)                                                                                                                            \
    F(vkBindImageMemory)                                                                                                                                       \
    F(vkCreateImageView)                                                                                                                                       \
    F(vkDestroyImageView)                                                                                                                                      \
    F(vkCreateSampler)                                                                                                                                         \
    F(vkDestroySampler)                                                                                                                                        \
    F(vkCreateShaderModule)                                                                                                                                    \
    F(vkDestroyShaderModule)                                                                                                                                   \
    F(vkCreatePipelineLayout)                                                                                                                                  \
    F(vkDestroyPipelineLayout)                                                                                                                                 \
    F(vkCreateGraphicsPipelines)                                                                                                                               \
    F(vkDestroyPipeline)                                                                                                                                       \
    F(vkCreateDescriptorSetLayout)                                                                                                                             \
    F(vkDestroyDescriptorSetLayout)                                                                                                                            \
    F(vkCreateDescriptorPool)                                                                                                                                  \
    F(vkDestroyDescriptorPool)                                                                                                                                 \
    F(vkAllocateDescriptorSets)                                                                                                                                \
    F(vkFreeDescriptorSets)                                                                                                                                    \
    F(vkUpdateDescriptorSets)                                                                                                                                  \
    F(vkCmdPipelineBarrier2)                                                                                                                                   \
    F(vkCmdCopyBufferToImage)                                                                                                                                  \
    F(vkCmdCopyImage)                                                                                                                                          \
    F(vkCmdResolveImage)                                                                                                                                       \
    F(vkCmdClearColorImage)                                                                                                                                    \
    F(vkCmdClearAttachments)                                                                                                                                   \
    F(vkCmdBeginRendering)                                                                                                                                     \
    F(vkCmdEndRendering)                                                                                                                                       \
    F(vkCmdBindPipeline)                                                                                                                                       \
    F(vkCmdBindDescriptorSets)                                                                                                                                 \
    F(vkCmdBindVertexBuffers)                                                                                                                                  \
    F(vkCmdPushConstants)                                                                                                                                      \
    F(vkCmdSetViewport)                                                                                                                                        \
    F(vkCmdSetScissor)                                                                                                                                         \
    F(vkCmdSetCullMode)                                                                                                                                        \
    F(vkCmdSetFrontFace)                                                                                                                                       \
    F(vkCmdSetDepthTestEnable)                                                                                                                                 \
    F(vkCmdSetDepthWriteEnable)                                                                                                                                \
    F(vkCmdDraw)

// The namespace avoids collisions with the real functions, if the program is linked with the Vulkan loader
namespace vulkan_functions {
#define VULKAN_DECLARE(name) extern PFN_##name name;
    VULKAN_INSTANCE_FUNCTIONS(VULKAN_DECLARE)
    VULKAN_DEVICE_FUNCTIONS(VULKAN_DECLARE)
#undef VULKAN_DECLARE
} // namespace vulkan_functions

using namespace vulkan_functions;

struct VulkanMemory {
    VkDeviceMemory memory = VK_NULL_HANDLE;
    VkDeviceSize offset = 0;
    VkDeviceSize size = 0;
    bool dedicated = false;
};

struct VulkanImage {
    VkImage image = VK_NULL_HANDLE;
    VkImageView view = VK_NULL_HANDLE;
    VulkanMemory memory;
    VkImageAspectFlags aspect = 0;
    VkImageLayout layout = VK_IMAGE_LAYOUT_UNDEFINED;
    uint32_t w = 0;
    uint32_t h = 0;
};

// Memory for data which is only used by the current frame
struct VulkanSlice {
    VkBuffer buffer;
    VkDeviceSize offset;
    void *data; // NULL if out of memory
};

class VulkanContext {
  public:
    static constexpr VkFormat texture_format = VK_FORMAT_B8G8R8A8_UNORM;

    ~VulkanContext();

    // Creates the device. Returns false if there is no suitable one.
    bool CreateDevice();

#ifdef QB64_WINDOWS
    bool CreateSurface(HWND window);
#else
    bool CreateSurface(GLFWwindow *window);
#endif

    // Destroys everything, after calling 'before_destroy'
    void Destroy();
    std::function<void()> before_destroy;

    VkDevice Device() const {
        return device;
    }

    // Has something failed which cannot be recovered? Nothing is drawn anymore in this case.
    bool Failed() const {
        return failed;
    }

    const VkPhysicalDeviceLimits &Limits() const {
        return properties.limits;
    }

    // Returns false and logs it, if 'result' is an error. Drawing stops for good if it was 'required'.
    bool Check(VkResult result, const char *what, bool required = true);

    /* Frames */

    // The command buffer of the current frame, which is started when necessary
    VkCommandBuffer Commands();

    // Calls 'function' as soon as the graphics card has finished the current frame
    void Defer(std::function<void()> function);

    // Shows the content of the window images, and ends the current frame. Returns false if it could not be shown, but
    // trying it again makes sense.
    bool Present();

    /* Images */

    bool CreateImage(VulkanImage &image, uint32_t w, uint32_t h, VkFormat format, VkImageUsageFlags usage, VkSampleCountFlagBits samples,
                     VkImageAspectFlags aspect);

    // The image is destroyed after the current frame
    void DestroyImage(VulkanImage &image);

    // Changes the layout, and waits for everything done with the image before
    void Transition(VulkanImage &image, VkImageLayout layout);

    /* Buffers */

    VulkanSlice Allocate(VkDeviceSize size, VkDeviceSize alignment);

    /* Drawing */

    // Everything else changing images ends the rendering. It can be started again without clearing to continue.
    void BeginRendering(VulkanImage &color, VulkanImage *depth, bool clear);
    void EndRendering();

    bool IsRendering() const {
        return rendering;
    }

    /* The window */

    // Adjusts the images to the size of the window. To be called when starting to draw it.
    void PrepareWindow();
    bool window_visible = false;

    VulkanImage window_color;
    VulkanImage window_depth;
    VkFormat window_format = VK_FORMAT_UNDEFINED;
    VkFormat depth_format = VK_FORMAT_UNDEFINED;
    VkSampleCountFlagBits window_samples = VK_SAMPLE_COUNT_1_BIT;

  private:
    struct Buffer {
        VkBuffer buffer = VK_NULL_HANDLE;
        VkDeviceMemory memory = VK_NULL_HANDLE;
        uint8_t *data = nullptr;
        VkDeviceSize size = 0;
        VkDeviceSize used = 0;
        uint64_t last_frame = 0;
    };

    struct Frame {
        VkCommandPool pool = VK_NULL_HANDLE;
        VkCommandBuffer commands = VK_NULL_HANDLE;
        VkFence fence = VK_NULL_HANDLE;
        VkSemaphore acquired = VK_NULL_HANDLE;
        std::vector<Buffer> buffers;
        std::vector<std::function<void()>> deferred;
    };

    struct MemoryBlock {
        struct Range {
            VkDeviceSize offset;
            VkDeviceSize size;
        };

        VkDeviceMemory memory = VK_NULL_HANDLE;
        uint32_t type = 0;
        std::vector<Range> free; // sorted by offset
    };

    bool CreateInstance();
    bool SelectDevice(VkPhysicalDevice candidate);
    bool CreateFrames();
    bool InitializeSurface();
    bool CreateSwapchain(const VkSurfaceCapabilitiesKHR &capabilities);
    void DestroySwapchain();
    void RetireSwapchain();
    bool WaitForPresents(uint64_t timeout);
    bool AllocateMemory(VulkanMemory &memory, const VkMemoryRequirements &requirements);
    void FreeMemory(VulkanMemory &memory);
    int32_t FindMemoryType(uint32_t types, VkMemoryPropertyFlags flags) const;
    void DestroyBuffer(Buffer &buffer);
    void DestroyImageNow(VulkanImage &image);
    void RunDeferred(Frame &frame);
    void ImageBarrier(VkImage image, VkImageAspectFlags aspect, VkImageLayout from, VkImageLayout to);

    VkInstance instance = VK_NULL_HANDLE;
    VkDebugUtilsMessengerEXT messenger = VK_NULL_HANDLE;
    VkPhysicalDevice physical_device = VK_NULL_HANDLE;
    VkPhysicalDeviceProperties properties = {};
    VkPhysicalDeviceMemoryProperties memory_properties = {};
    VkDevice device = VK_NULL_HANDLE;
    uint32_t queue_family = 0;
    VkQueue queue = VK_NULL_HANDLE;
    bool failed = false;

    VkSurfaceKHR surface = VK_NULL_HANDLE;
    VkSwapchainKHR swapchain = VK_NULL_HANDLE;
    VkExtent2D swapchain_size = {};
    bool swapchain_outdated = false;
    std::vector<VkImage> swapchain_images;
    // Optional, needs VK_EXT_swapchain_maintenance1: tells when frames were really shown
    bool present_fences_supported = false;
    std::vector<VkFence> present_fences; // not finished yet
    std::vector<VkFence> free_present_fences;
    std::vector<VkSemaphore> swapchain_rendered; // one per image, as it is unknown when a presentation has finished

    static constexpr int frame_count = 2;
    Frame frames[frame_count];
    uint64_t frame_number = 0;
    bool frame_started = false;
    bool rendering = false;
    std::vector<Buffer> free_buffers;
    std::vector<MemoryBlock> memory_blocks;
};

// The context of the current window, NULL if it does not use Vulkan
VulkanContext *VulkanContext_Get();
void VulkanContext_Set(VulkanContext *context);
