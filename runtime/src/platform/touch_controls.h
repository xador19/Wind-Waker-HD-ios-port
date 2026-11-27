// SPDX-License-Identifier: MPL-2.0
// iOS on-screen controls: Android's layout (android/.../TouchControls.java) drawn with Dear ImGui over
// the game, fed to the same virtual SDL gamepad (touch_pad.h). Two small corner buttons open Settings
// and show or hide the controls. While a game controller is connected everything is hidden; a touch
// brings the corner buttons back for a few seconds.
#pragma once
union SDL_Event;

namespace touch_controls {
// SDL main thread, before the game's input: true when the event was the controls' (a finger on a
// control or a corner button, or a mouse event SDL made from a finger while Settings is closed)
bool handle_event(const SDL_Event& event);
// any thread: something of the controls is on screen (the overlay draws a frame for it)
bool visible();
// inside the settings overlay's ImGui frame (overlay.cpp)
void draw();
// the part of the window the controls use, 0..1 from the top left (screen_layout_ios.mm): the whole
// window in landscape, the part below the game in portrait (with a layout of its own); aspect: the
// window's width / height
void set_area(float x, float y, float w, float h, bool portrait, float aspect);
}  // namespace touch_controls
