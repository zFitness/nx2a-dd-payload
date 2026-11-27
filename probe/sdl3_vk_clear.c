// sdl3_vk_clear.c — SDL3 wayland window + Vulkan swapchain clear (minimal, correct).
#include <vulkan/vulkan.h>
#include <SDL3/SDL.h>
#include <SDL3/SDL_vulkan.h>
// nixport 裁剪版头缺这个公开枚举值（struct 在，枚举项被裁）——公开稳定值补齐
#ifndef VK_STRUCTURE_TYPE_SURFACE_CAPABILITIES_KHR
#define VK_STRUCTURE_TYPE_SURFACE_CAPABILITIES_KHR ((VkStructureType)1000000000)
#endif
#include <stdio.h>
#include <stdlib.h>

int main(int argc, char** argv) {
    int frames = argc > 1 ? atoi(argv[1]) : 180;
    if (!SDL_Init(SDL_INIT_VIDEO)) { fprintf(stderr, "SDL_Init: %s\n", SDL_GetError()); return 1; }
    SDL_Window* w = SDL_CreateWindow("nx2a-dd-clear", 800, 600, SDL_WINDOW_VULKAN | SDL_WINDOW_RESIZABLE);
    if (!w) { fprintf(stderr, "CreateWindow: %s\n", SDL_GetError()); return 1; }
    fprintf(stderr, "window ok\n");

    unsigned n_ext = 0;
    const char* const* exts = SDL_Vulkan_GetInstanceExtensions(&n_ext);
    VkApplicationInfo ai = { VK_STRUCTURE_TYPE_APPLICATION_INFO, .pApplicationName = "nx2a-dd-clear", .apiVersion = VK_API_VERSION_1_1 };
    VkInstanceCreateInfo ici = { VK_STRUCTURE_TYPE_INSTANCE_CREATE_INFO, .pApplicationInfo = &ai,
        .enabledExtensionCount = n_ext, .ppEnabledExtensionNames = exts };
    VkInstance inst;
    if (vkCreateInstance(&ici, NULL, &inst) != VK_SUCCESS) { fprintf(stderr, "vkCreateInstance failed\n"); return 1; }
    fprintf(stderr, "instance ok\n");

    VkSurfaceKHR surf;
    if (!SDL_Vulkan_CreateSurface(w, inst, NULL, &surf)) { fprintf(stderr, "SDL_Vulkan_CreateSurface: %s\n", SDL_GetError()); return 1; }
    fprintf(stderr, "surface ok\n");

    VkPhysicalDevice phys[8]; unsigned nphys = 8;
    vkEnumeratePhysicalDevices(inst, &nphys, phys);
    VkPhysicalDeviceProperties pp; vkGetPhysicalDeviceProperties(phys[0], &pp);
    fprintf(stderr, "gpu: %s\n", pp.deviceName);

    float prio = 1.0f;
    VkDeviceQueueCreateInfo qi = { VK_STRUCTURE_TYPE_DEVICE_QUEUE_CREATE_INFO, .queueFamilyIndex = 0, .queueCount = 1, .pQueuePriorities = &prio };
    const char* dev_exts[] = { "VK_KHR_swapchain" };
    VkDeviceCreateInfo dci = { VK_STRUCTURE_TYPE_DEVICE_CREATE_INFO, .queueCreateInfoCount = 1, .pQueueCreateInfos = &qi,
        .enabledExtensionCount = 1, .ppEnabledExtensionNames = dev_exts };
    VkDevice dev;
    if (vkCreateDevice(phys[0], &dci, NULL, &dev) != VK_SUCCESS) { fprintf(stderr, "vkCreateDevice failed\n"); return 1; }
    VkQueue q; vkGetDeviceQueue(dev, 0, 0, &q);

    VkSurfaceCapabilitiesKHR caps = { VK_STRUCTURE_TYPE_SURFACE_CAPABILITIES_KHR };
    vkGetPhysicalDeviceSurfaceCapabilitiesKHR(phys[0], surf, &caps);
    unsigned vw = caps.currentExtent.width, vh = caps.currentExtent.height;
    if (vw == 0xFFFFFFFFu || vw == 0 || vh == 0xFFFFFFFFu || vh == 0) {
        int bw = 800, bh = 600; SDL_GetWindowSize(w, &bw, &bh); vw = bw; vh = bh;
        fprintf(stderr, "extent from window %ux%u\n", vw, vh);
    }
    unsigned nimg = caps.minImageCount + 1;
    if (caps.maxImageCount && nimg > caps.maxImageCount) nimg = caps.maxImageCount;
    VkSwapchainCreateInfoKHR sci = { VK_STRUCTURE_TYPE_SWAPCHAIN_CREATE_INFO_KHR, .surface = surf,
        .minImageCount = nimg, .imageFormat = VK_FORMAT_B8G8R8A8_UNORM, .imageColorSpace = VK_COLOR_SPACE_SRGB_NONLINEAR_KHR,
        .imageExtent = { .width = vw, .height = vh }, .imageArrayLayers = 1, .imageUsage = VK_IMAGE_USAGE_COLOR_ATTACHMENT_BIT,
        .imageSharingMode = VK_SHARING_MODE_EXCLUSIVE, .preTransform = caps.currentTransform,
        .compositeAlpha = VK_COMPOSITE_ALPHA_OPAQUE_BIT_KHR, .presentMode = VK_PRESENT_MODE_FIFO_KHR, .clipped = VK_TRUE };
    VkSwapchainKHR sc;
    if (vkCreateSwapchainKHR(dev, &sci, NULL, &sc) != VK_SUCCESS) { fprintf(stderr, "swapchain failed\n"); return 1; }
    VkImage imgs[8]; unsigned ngot = 8;
    vkGetSwapchainImagesKHR(dev, sc, &ngot, imgs);
    VkImageView views[8];
    for (unsigned i = 0; i < ngot; i++) {
        VkImageViewCreateInfo vi = { VK_STRUCTURE_TYPE_IMAGE_VIEW_CREATE_INFO, .image = imgs[i],
            .viewType = VK_IMAGE_VIEW_TYPE_2D, .format = VK_FORMAT_B8G8R8A8_UNORM,
            .subresourceRange = { VK_IMAGE_ASPECT_COLOR_BIT, 0, 1, 0, 1 } };
        vkCreateImageView(dev, &vi, NULL, &views[i]);
    }
    fprintf(stderr, "swapchain %u images\n", ngot);

    VkSemaphore sems[8];
    for (unsigned i = 0; i < ngot; i++) { VkSemaphoreCreateInfo si = { VK_STRUCTURE_TYPE_SEMAPHORE_CREATE_INFO }; vkCreateSemaphore(dev, &si, NULL, &sems[i]); }

    for (int f = 0; f < frames; f++) {
        unsigned idx = f % ngot;
        VkAcquireNextImageInfoKHR a = { VK_STRUCTURE_TYPE_ACQUIRE_NEXT_IMAGE_INFO_KHR, .swapchain = sc, .timeout = UINT64_MAX, .semaphore = sems[idx], .deviceMask = 1 };
        if (vkAcquireNextImage2KHR(dev, &a, &idx) < 0) continue;
        vkDeviceWaitIdle(dev);
        VkCommandPoolCreateInfo poolinfo = { VK_STRUCTURE_TYPE_COMMAND_POOL_CREATE_INFO, .queueFamilyIndex = 0 };
        VkCommandPool pool; vkCreateCommandPool(dev, &poolinfo, NULL, &pool);
        VkCommandBufferAllocateInfo bi = { VK_STRUCTURE_TYPE_COMMAND_BUFFER_ALLOCATE_INFO, .commandPool = pool, .level = VK_COMMAND_BUFFER_LEVEL_PRIMARY, .commandBufferCount = 1 };
        VkCommandBuffer cb; vkAllocateCommandBuffers(dev, &bi, &cb);
        VkCommandBufferBeginInfo b2 = { VK_STRUCTURE_TYPE_COMMAND_BUFFER_BEGIN_INFO, .flags = VK_COMMAND_BUFFER_USAGE_ONE_TIME_SUBMIT_BIT };
        vkBeginCommandBuffer(cb, &b2);
        float t = f / (float)frames;
        VkImageMemoryBarrier w = { VK_STRUCTURE_TYPE_IMAGE_MEMORY_BARRIER,
            .dstAccessMask = VK_ACCESS_TRANSFER_WRITE_BIT,
            .oldLayout = VK_IMAGE_LAYOUT_UNDEFINED, .newLayout = VK_IMAGE_LAYOUT_TRANSFER_DST_OPTIMAL,
            .srcQueueFamilyIndex = VK_QUEUE_FAMILY_IGNORED, .dstQueueFamilyIndex = VK_QUEUE_FAMILY_IGNORED,
            .image = imgs[idx], .subresourceRange = { VK_IMAGE_ASPECT_COLOR_BIT, 0, 1, 0, 1 } };
        VkImageMemoryBarrier p = { VK_STRUCTURE_TYPE_IMAGE_MEMORY_BARRIER,
            .srcAccessMask = VK_ACCESS_TRANSFER_WRITE_BIT,
            .oldLayout = VK_IMAGE_LAYOUT_TRANSFER_DST_OPTIMAL, .newLayout = VK_IMAGE_LAYOUT_PRESENT_SRC_KHR,
            .srcQueueFamilyIndex = VK_QUEUE_FAMILY_IGNORED, .dstQueueFamilyIndex = VK_QUEUE_FAMILY_IGNORED,
            .image = imgs[idx], .subresourceRange = { VK_IMAGE_ASPECT_COLOR_BIT, 0, 1, 0, 1 } };
        vkCmdPipelineBarrier(cb, VK_PIPELINE_STAGE_TOP_OF_PIPE_BIT, VK_PIPELINE_STAGE_TRANSFER_BIT, 0, 0, NULL, 0, NULL, 1, &w);
        VkClearColorValue cv = { .float32 = { 1.0f - t, 0.2f + 0.6f * t, 0.3f, 1.0f } };
        VkImageSubresourceRange sr = { VK_IMAGE_ASPECT_COLOR_BIT, 0, 1, 0, 1 };
        vkCmdClearColorImage(cb, imgs[idx], VK_IMAGE_LAYOUT_TRANSFER_DST_OPTIMAL, &cv, 1, &sr);
        vkCmdPipelineBarrier(cb, VK_PIPELINE_STAGE_TRANSFER_BIT, VK_PIPELINE_STAGE_BOTTOM_OF_PIPE_BIT, 0, 0, NULL, 0, NULL, 1, &p);
        vkEndCommandBuffer(cb);
        VkSubmitInfo si = { VK_STRUCTURE_TYPE_SUBMIT_INFO, .commandBufferCount = 1, .pCommandBuffers = &cb };
        vkQueueSubmit(q, 1, &si, NULL);
        vkQueueWaitIdle(q);
        VkPresentInfoKHR pres = { VK_STRUCTURE_TYPE_PRESENT_INFO_KHR, .waitSemaphoreCount = 1, .pWaitSemaphores = &sems[idx],
            .swapchainCount = 1, .pSwapchains = &sc, .pImageIndices = &idx };
        vkQueuePresentKHR(q, &pres);
        vkDestroyCommandPool(dev, pool, NULL);
        SDL_Event ev;
        while (SDL_PollEvent(&ev)) { if (ev.type == SDL_EVENT_QUIT) { f = frames; } }
    }
    fprintf(stderr, "present loop done\n");
    vkDeviceWaitIdle(dev);
    return 0;
}
