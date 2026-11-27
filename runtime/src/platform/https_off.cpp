// SPDX-License-Identifier: MPL-2.0
// The iPhone app downloads nothing while it runs: no mod list, no mods, no updates. Every download
// fails with this message (the Mods menu hides its download parts on iOS: overlay/extensions.cpp).
#include "https.h"
#include <stdexcept>

namespace host {
void download_https(const std::string& url, const std::filesystem::path& destination, uint64_t limit) {
    (void)url, (void)destination, (void)limit;
    throw std::runtime_error("this build doesn't download anything");
}
}  // namespace host
