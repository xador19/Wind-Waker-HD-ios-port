# SPDX-License-Identifier: MPL-2.0
# Build dependencies (tools/deps/deps.tsv): wwhd_dep(NAME URL_VAR HASH_VAR) gives FetchContent the copy in
# the deps archive's folder when it is there (WWHD_DEPS_DIR, default deps/ in the source tree: no network),
# the official URL otherwise, and the same SHA-256 either way.
set(WWHD_DEPS_DIR "${CMAKE_SOURCE_DIR}/deps" CACHE PATH "unpacked deps archive (tools/deps/make_deps_archive.sh)")
file(STRINGS "${CMAKE_SOURCE_DIR}/tools/deps/deps.tsv" _wwhd_deps_lines REGEX "^[^#]")
function(wwhd_dep name url_var hash_var)
  foreach(line IN LISTS _wwhd_deps_lines)
    string(REPLACE "\t" ";" fields "${line}")
    list(GET fields 0 file)
    if(file STREQUAL name)
      list(GET fields 1 sha)
      list(GET fields 2 url)
      if(EXISTS "${WWHD_DEPS_DIR}/${name}")
        set(url "${WWHD_DEPS_DIR}/${name}")
      endif()
      set(${url_var} "${url}" PARENT_SCOPE)
      set(${hash_var} "SHA256=${sha}" PARENT_SCOPE)
      return()
    endif()
  endforeach()
  message(FATAL_ERROR "${name} is not in tools/deps/deps.tsv")
endfunction()
