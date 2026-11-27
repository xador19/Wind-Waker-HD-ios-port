# Android only. The runtime is loaded on demand; ordinary phones never open it.
include(FetchContent)
wwhd_dep(openxr-sdk-1.1.63.tar.gz _wwhd_url_openxr_sdk_1_1_63_tar_gz _wwhd_hash_openxr_sdk_1_1_63_tar_gz)
FetchContent_Declare(wwhd_openxr_headers
  URL ${_wwhd_url_openxr_sdk_1_1_63_tar_gz}
  URL_HASH ${_wwhd_hash_openxr_sdk_1_1_63_tar_gz}
  SOURCE_SUBDIR headers-only)
FetchContent_MakeAvailable(wwhd_openxr_headers)
wwhd_dep(cgltf-1.15.tar.gz _wwhd_url_cgltf_1_15_tar_gz _wwhd_hash_cgltf_1_15_tar_gz)
FetchContent_Declare(wwhd_cgltf
  URL ${_wwhd_url_cgltf_1_15_tar_gz}
  URL_HASH ${_wwhd_hash_cgltf_1_15_tar_gz}
  SOURCE_SUBDIR headers-only)
FetchContent_MakeAvailable(wwhd_cgltf)
target_sources(wwhd PRIVATE runtime/src/platform/quest_theater.cpp)
set_property(SOURCE runtime/src/platform/quest_theater.cpp runtime/src/gfx/vulkan/backend.cpp
  runtime/src/gfx/vulkan/android_driver.cpp runtime/src/platform/input_sdl.cpp
  APPEND PROPERTY COMPILE_DEFINITIONS WWHD_QUEST_THEATER=1)
set_property(SOURCE runtime/src/platform/quest_theater.cpp APPEND PROPERTY
  INCLUDE_DIRECTORIES ${wwhd_openxr_headers_SOURCE_DIR}/include ${wwhd_cgltf_SOURCE_DIR})
target_link_libraries(wwhd PRIVATE EGL GLESv3)
