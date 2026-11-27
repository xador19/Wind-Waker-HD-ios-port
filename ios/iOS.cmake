# SPDX-License-Identifier: MPL-2.0
# iOS build (ios/README.md): Vulkan is MoltenVK, linked statically into the app. FindVulkan turns these
# into Vulkan::Vulkan; SDL finds vkGetInstanceProcAddr in the executable (statically linked MoltenVK).
set(WWHD_MOLTENVK_DIR "${CMAKE_SOURCE_DIR}/ios/deps/MoltenVK/MoltenVK" CACHE PATH "unpacked MoltenVK-ios.tar (MoltenVK/MoltenVK)")
if(NOT EXISTS "${WWHD_MOLTENVK_DIR}/static/MoltenVK.xcframework/ios-arm64/libMoltenVK.a")
  message(FATAL_ERROR "MoltenVK for iOS not found in ${WWHD_MOLTENVK_DIR}: run ios/fetch_deps.sh")
endif()
set(Vulkan_INCLUDE_DIR "${WWHD_MOLTENVK_DIR}/include" CACHE PATH "" FORCE)
set(Vulkan_LIBRARY "${WWHD_MOLTENVK_DIR}/static/MoltenVK.xcframework/ios-arm64/libMoltenVK.a" CACHE FILEPATH "" FORCE)
# what MoltenVK itself links against
set(WWHD_IOS_MOLTENVK_LIBS "-framework Metal" "-framework IOSurface" "-framework QuartzCore" "-framework UIKit"
    "-framework Foundation" "-framework CoreGraphics" c++)
