// SPDX-License-Identifier: MPL-2.0
#pragma once
// iOS: no GPU work while the app is in the background (Metal refuses it and MoltenVK then loses the
// device). The lifecycle watch (gfx/vulkan/backend.cpp) sets this; the game thread waits at its frame
// boundary (interp.cpp, before the save-state service) until the app is back in the foreground.
#include <condition_variable>
#include <mutex>
namespace app_background {
inline std::mutex mutex;
inline std::condition_variable changed;
inline bool in_background = false;
inline void set(bool background) {
    { std::lock_guard<std::mutex> lock(mutex); in_background = background; }
    changed.notify_all();
}
inline void wait_while_in_background() {
    std::unique_lock<std::mutex> lock(mutex);
    changed.wait(lock, [] { return !in_background; });
}
}
