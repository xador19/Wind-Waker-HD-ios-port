# zstd is already pinned by Zstd.cmake. Raw liblz4 is also needed on Apple
# to read portable v2 full states; Apple Compression remains for legacy v1.
if(NOT TARGET lz4_static AND NOT WWHD_BUNDLED_DEPS)
  find_path(STATE_LZ4_INCLUDE_DIR lz4.h)
  find_library(STATE_LZ4_LIBRARY NAMES lz4)
endif()
if(NOT TARGET lz4_static AND (WWHD_BUNDLED_DEPS OR NOT STATE_LZ4_INCLUDE_DIR OR NOT STATE_LZ4_LIBRARY))
  include(FetchContent)
  set(LZ4_BUILD_CLI OFF CACHE BOOL "" FORCE)
  set(LZ4_BUILD_LEGACY_LZ4C OFF CACHE BOOL "" FORCE)
  set(LZ4_BUNDLED_MODE ON)
  wwhd_dep(lz4-1.10.0.tar.gz _wwhd_url_lz4_1_10_0_tar_gz _wwhd_hash_lz4_1_10_0_tar_gz)
  FetchContent_Declare(lz4
    URL ${_wwhd_url_lz4_1_10_0_tar_gz}
    URL_HASH ${_wwhd_hash_lz4_1_10_0_tar_gz}
    SOURCE_SUBDIR build/cmake)
  FetchContent_MakeAvailable(lz4)
endif()
add_library(wwhd_state_codecs INTERFACE)
target_link_libraries(wwhd_state_codecs INTERFACE wwhd_zstd)
if(TARGET lz4_static)
  target_link_libraries(wwhd_state_codecs INTERFACE lz4_static)
else()
  target_include_directories(wwhd_state_codecs INTERFACE ${STATE_LZ4_INCLUDE_DIR})
  target_link_libraries(wwhd_state_codecs INTERFACE ${STATE_LZ4_LIBRARY})
endif()
