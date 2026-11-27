// SPDX-License-Identifier: MPL-2.0
// iOS: landscape or portrait, and where the game and the on-screen controls go (screen_layout_ios.mm)
#pragma once
struct SDL_Window;

namespace screen_layout_ios {
enum Choice { kAutomatic, kLandscape, kPortrait };  // Settings > Screen ("screenOrientation")
// main thread, about twice a second (display_rate.cpp): the orientation to request, the layout
void poll(SDL_Window* tv);
// main thread: the player's choice (saved). Automatic: portrait while the iPhone Duo is partly
// folded (the game above the fold, the controls below it), landscape otherwise
void set_choice(int choice);
int choice();  // any thread
}  // namespace screen_layout_ios
