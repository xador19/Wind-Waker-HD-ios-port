// SPDX-License-Identifier: MPL-2.0
// The on-screen controls' virtual SDL gamepad (touch_pad.cpp): Android and iOS
#pragma once
#include <cstdint>

namespace touch_pad {
// buttons: bit n is SDL_GamepadButton n, except the face buttons; face: bit 0..3 = the drawn A, B,
// X, Y (touch_face.h presses the pad buttons the mapping binds to them); sticks -1..1 (y down),
// triggers 0..1. Attaches the gamepad on first use.
void set(uint32_t buttons, uint32_t face, float lx, float ly, float rx, float ry, float lt, float rt);
// the controls were hidden: the gamepad goes away (a physical controller is the only one again)
void detach();
}  // namespace touch_pad
