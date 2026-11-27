// SPDX-License-Identifier: MPL-2.0
// iOS on-screen controls (touch_controls.h). Positions are fractions of the window (centre) and of its
// shorter side (radius), as on Android; fingers come from SDL in the same 0..1 window space.
#ifdef WWHD_IOS
#include "touch_controls.h"

#include <SDL3/SDL.h>
#include <imgui.h>

#include <algorithm>
#include <atomic>
#include <cmath>
#include <map>
#include <utility>
#include <mutex>
#include <vector>

#include "touch_pad.h"
#include "../gfx/display_modes.h"
#include "../overlay/hostui.h"
#include "../overlay/overlay.h"
#include "../runtime.h"

namespace touch_controls {
namespace {
enum Kind { kButton, kStick, kTrigger, kFace, kSettings, kToggle };
enum Arrow { kNone, kUp, kDown, kLeft, kRight };
struct Control {
    Kind kind;
    int code;  // SDL_GamepadButton (kButton), stick or trigger 0/1, face 0..3 = A B X Y
    const char* label;
    float fx, fy, fr;  // centre as a fraction of width / height, radius as a fraction of the short side
    Arrow arrow = kNone;
    bool pressed = false;
    float sx = 0, sy = 0;  // stick position -1..1
};

std::mutex g_mu;
std::vector<Control> g_controls;           // the game's controls
Control g_settings{kSettings, 0, "", 0.055f, 0.10f, 0.045f};
Control g_toggle{kToggle, 0, "", 0.055f, 0.25f, 0.045f};
std::map<SDL_FingerID, Control*> g_owner;  // finger -> control it pressed
float g_aspect = 16.0f / 9.0f;             // window width / height
bool g_forced = false;                     // shown with the toggle while a controller is connected
std::atomic<bool> g_controller{false};     // a physical controller is connected
bool g_attached = false;
float g_area[4] = {0, 0, 1, 1};            // set_area
bool g_portrait = false;

// portrait: positions as fractions of the controls area (u across, v down), offsets in short sides
void build_portrait() {
    const float ax = g_area[0], ay = g_area[1], aw = g_area[2], ah = g_area[3];
    const float shortV = g_aspect < 1 ? g_aspect : 1;  // the short side in units of the window height
    auto at = [&](float u, float v) { return std::make_pair(ax + u * aw, ay + v * ah); };
    auto add = [&](Kind kind, int code, const char* label, float u, float v, float r, Arrow arrow = kNone,
                   float du = 0, float dv = 0) {
        auto [x, y] = at(u, v);
        x += du * (g_aspect < 1 ? 1 : 1 / g_aspect);  // short sides across: the window width in portrait
        y += dv * shortV;
        g_controls.push_back({kind, code, label, x, y, r, arrow});
    };
    g_controls.clear();
    add(kTrigger, 0, "ZL", 0.10f, 0.08f, 0.055f);
    add(kButton, SDL_GAMEPAD_BUTTON_LEFT_SHOULDER, "L", 0.25f, 0.08f, 0.055f);
    add(kButton, SDL_GAMEPAD_BUTTON_RIGHT_SHOULDER, "R", 0.75f, 0.08f, 0.055f);
    add(kTrigger, 1, "ZR", 0.90f, 0.08f, 0.055f);
    const float e = 0.10f;  // D-pad and A B X Y arms
    add(kButton, SDL_GAMEPAD_BUTTON_DPAD_UP, "", 0.22f, 0.38f, 0.045f, kUp, 0, -e);
    add(kButton, SDL_GAMEPAD_BUTTON_DPAD_DOWN, "", 0.22f, 0.38f, 0.045f, kDown, 0, e);
    add(kButton, SDL_GAMEPAD_BUTTON_DPAD_LEFT, "", 0.22f, 0.38f, 0.045f, kLeft, -e, 0);
    add(kButton, SDL_GAMEPAD_BUTTON_DPAD_RIGHT, "", 0.22f, 0.38f, 0.045f, kRight, e, 0);
    add(kFace, 0, "A", 0.78f, 0.38f, 0.06f, kNone, e, 0);
    add(kFace, 1, "B", 0.78f, 0.38f, 0.06f, kNone, 0, e);
    add(kFace, 2, "X", 0.78f, 0.38f, 0.06f, kNone, 0, -e);
    add(kFace, 3, "Y", 0.78f, 0.38f, 0.06f, kNone, -e, 0);
    add(kStick, 0, "", 0.27f, 0.75f, 0.14f);
    add(kStick, 1, "", 0.73f, 0.75f, 0.12f);
    add(kButton, SDL_GAMEPAD_BUTTON_BACK, "-", 0.40f, 0.95f, 0.045f);
    add(kButton, SDL_GAMEPAD_BUTTON_START, "+", 0.60f, 0.95f, 0.045f);
    // Settings and show/hide between the shoulder buttons
    auto [sx, sy] = at(0.43f, 0.08f);
    auto [tx, ty] = at(0.57f, 0.08f);
    g_settings.fx = sx; g_settings.fy = sy;
    g_toggle.fx = tx; g_toggle.fy = ty;
}

void build_layout() {
    if (g_portrait) { build_portrait(); return; }
    g_settings.fx = 0.055f; g_settings.fy = 0.10f;
    g_toggle.fx = 0.055f; g_toggle.fy = 0.25f;
    // Android's layout (TouchControls.java); the top left corner has the Settings and show/hide buttons
    g_controls = {
        {kStick, 0, "", 0.14f, 0.70f, 0.13f},
        {kStick, 1, "", 0.68f, 0.80f, 0.11f},
    };
    const float ax = 0.86f, ay = 0.60f, d = 0.10f;  // A B X Y where a Wii U GamePad has them
    g_controls.push_back({kFace, 0, "A", ax + d * 0.75f, ay, 0.055f});
    g_controls.push_back({kFace, 1, "B", ax, ay + d, 0.055f});
    g_controls.push_back({kFace, 2, "X", ax, ay - d, 0.055f});
    g_controls.push_back({kFace, 3, "Y", ax - d * 0.75f, ay, 0.055f});
    const float px = 0.14f, py = 0.36f, e = 0.075f;
    g_controls.push_back({kButton, SDL_GAMEPAD_BUTTON_DPAD_UP, "", px, py - e, 0.04f, kUp});
    g_controls.push_back({kButton, SDL_GAMEPAD_BUTTON_DPAD_DOWN, "", px, py + e, 0.04f, kDown});
    g_controls.push_back({kButton, SDL_GAMEPAD_BUTTON_DPAD_LEFT, "", px - e * 0.75f, py, 0.04f, kLeft});
    g_controls.push_back({kButton, SDL_GAMEPAD_BUTTON_DPAD_RIGHT, "", px + e * 0.75f, py, 0.04f, kRight});
    g_controls.push_back({kTrigger, 0, "ZL", 0.19f, 0.15f, 0.05f});
    g_controls.push_back({kButton, SDL_GAMEPAD_BUTTON_LEFT_SHOULDER, "L", 0.30f, 0.15f, 0.05f});
    g_controls.push_back({kButton, SDL_GAMEPAD_BUTTON_RIGHT_SHOULDER, "R", 0.70f, 0.15f, 0.05f});
    g_controls.push_back({kTrigger, 1, "ZR", 0.81f, 0.15f, 0.05f});
    g_controls.push_back({kButton, SDL_GAMEPAD_BUTTON_BACK, "-", 0.42f, 0.92f, 0.04f});
    g_controls.push_back({kButton, SDL_GAMEPAD_BUTTON_START, "+", 0.58f, 0.92f, 0.04f});
}

void count_controllers() {
    int n = 0;
    bool physical = false;
    if (SDL_JoystickID* ids = SDL_GetGamepads(&n)) {
        for (int i = 0; i < n; i++) physical |= !SDL_IsJoystickVirtual(ids[i]);
        SDL_free(ids);
    }
    if (physical && !g_controller) g_forced = false;  // a controller arrived: it takes over again
    g_controller = physical;
    gfx::g_touch_controller = physical;  // the corner buttons' visibility (display_modes.h)
}

bool overlay_open() { return overlay::is_open(); }
bool controls_shown() { return !overlay_open() && gfx::g_touch_controls && (!g_controller || g_forced); }
bool corner_shown() { return !overlay_open() && (gfx::touch_buttons_visible() || controls_shown()); }

// distance from the control's centre in radii (the window's aspect applied)
float reach(const Control& c, float x, float y, float& dx, float& dy) {
    // fr is a fraction of the short side: in height units that is fr (landscape) or fr * aspect (portrait)
    const float r = c.fr * (g_aspect >= 1 ? 1.0f : g_aspect);
    dx = (x - c.fx) * g_aspect / r;
    dy = (y - c.fy) / r;
    return std::sqrt(dx * dx + dy * dy);
}

Control* hit(float x, float y) {
    float dx, dy;
    if (corner_shown()) {
        if (reach(g_settings, x, y, dx, dy) <= 1.4f) return &g_settings;
        if (reach(g_toggle, x, y, dx, dy) <= 1.4f) return &g_toggle;
    }
    if (!controls_shown()) return nullptr;
    Control* best = nullptr;
    float bestD = 1e9f;
    for (Control& c : g_controls) {
        const float d = reach(c, x, y, dx, dy), limit = c.kind == kStick ? 1.5f : 1.3f;
        if (d <= limit && d < bestD) { best = &c; bestD = d; }
    }
    return best;
}

void move_stick(Control& c, float x, float y) {
    float dx, dy;
    const float len = reach(c, x, y, dx, dy);
    if (len > 1) { dx /= len; dy /= len; }
    c.sx = dx;
    c.sy = dy;
}

void release_all() {
    for (Control& c : g_controls) { c.pressed = false; c.sx = c.sy = 0; }
    g_settings.pressed = g_toggle.pressed = false;
    g_owner.clear();
}

// the virtual gamepad follows the controls (attached while they are shown)
void update_pad() {
    if (!controls_shown()) {
        if (g_attached) { touch_pad::detach(); g_attached = false; }
        return;
    }
    uint32_t buttons = 0, face = 0;
    float axes[4] = {}, triggers[2] = {};
    for (const Control& c : g_controls) {
        if (c.kind == kStick) { axes[c.code * 2] = c.sx; axes[c.code * 2 + 1] = c.sy; }
        if (!c.pressed) continue;
        if (c.kind == kButton) buttons |= 1u << c.code;
        if (c.kind == kFace) face |= 1u << c.code;
        if (c.kind == kTrigger) triggers[c.code] = 1;
    }
    touch_pad::set(buttons, face, axes[0], axes[1], axes[2], axes[3], triggers[0], triggers[1]);
    g_attached = true;
}

void corner_released(Control& c) {
    if (c.kind == kSettings) {
        release_all();
        update_pad();
        overlay::set_open(true);
        return;
    }
    // show or hide the controls (remembered); while a controller is connected the toggle shows them
    if (controls_shown()) {
        gfx::g_touch_controls = false;
        g_forced = false;
    } else {
        gfx::g_touch_controls = true;
        g_forced = g_controller.load();
    }
    const bool shown = gfx::g_touch_controls;
    hostui::post([shown] { hostui::set("touchControls", shown ? "1" : "0"); });
}
}  // namespace

bool handle_event(const SDL_Event& event) {
    std::lock_guard<std::mutex> lk(g_mu);
    static bool initialized = false;
    if (!initialized) {
        initialized = true;
        build_layout();
        count_controllers();
    }
    if (event.type == SDL_EVENT_GAMEPAD_ADDED || event.type == SDL_EVENT_GAMEPAD_REMOVED) {
        count_controllers();
        update_pad();
        return false;  // input_sdl.cpp opens and closes it
    }
    if (overlay_open()) {
        if (!g_owner.empty()) { release_all(); update_pad(); }
        return false;  // Settings takes the touches (as the mouse events SDL makes from them)
    }
    // the mouse events SDL makes from fingers: kept from the game (its mouse camera) while Settings is closed
    if ((event.type == SDL_EVENT_MOUSE_MOTION && event.motion.which == SDL_TOUCH_MOUSEID) ||
        ((event.type == SDL_EVENT_MOUSE_BUTTON_DOWN || event.type == SDL_EVENT_MOUSE_BUTTON_UP) &&
         event.button.which == SDL_TOUCH_MOUSEID))
        return true;
    if (event.type != SDL_EVENT_FINGER_DOWN && event.type != SDL_EVENT_FINGER_MOTION &&
        event.type != SDL_EVENT_FINGER_UP && event.type != SDL_EVENT_FINGER_CANCELED)
        return false;
    const SDL_TouchFingerEvent& f = event.tfinger;
    if (SDL_Window* w = SDL_GetWindowFromID(f.windowID)) {
        int ww = 0, wh = 0;
        SDL_GetWindowSize(w, &ww, &wh);
        if (ww > 0 && wh > 0) g_aspect = float(ww) / float(wh);
    }
    switch (event.type) {
    case SDL_EVENT_FINGER_DOWN: {
        Control* c = hit(f.x, f.y);
        if (!c) {
            if (g_controller) gfx::reveal_touch_buttons();  // the corner buttons, for a few seconds
            return false;
        }
        g_owner[f.fingerID] = c;
        c->pressed = true;
        if (c->kind == kStick) move_stick(*c, f.x, f.y);
        update_pad();
        return true;
    }
    case SDL_EVENT_FINGER_MOTION: {
        auto it = g_owner.find(f.fingerID);
        if (it == g_owner.end()) return false;
        Control* c = it->second;
        if (c->kind == kStick) {
            move_stick(*c, f.x, f.y);
        } else if (c->arrow != kNone) {
            // sliding across the D-pad changes direction
            Control* now = hit(f.x, f.y);
            if (now && now != c && now->arrow != kNone) {
                c->pressed = false;
                now->pressed = true;
                it->second = now;
            }
        }
        update_pad();
        return true;
    }
    default: {  // up or canceled
        auto it = g_owner.find(f.fingerID);
        if (it == g_owner.end()) return false;
        Control* c = it->second;
        g_owner.erase(it);
        c->pressed = false;
        if (c->kind == kStick) c->sx = c->sy = 0;
        if (event.type == SDL_EVENT_FINGER_UP && (c->kind == kSettings || c->kind == kToggle)) corner_released(*c);
        update_pad();
        return true;
    }
    }
}

bool visible() { return corner_shown(); }

void set_area(float x, float y, float w, float h, bool portrait, float aspect) {
    std::lock_guard<std::mutex> lk(g_mu);
    g_area[0] = x; g_area[1] = y; g_area[2] = w; g_area[3] = h;
    g_portrait = portrait;
    if (aspect > 0) g_aspect = aspect;
    release_all();
    build_layout();
    update_pad();
}

void draw() {
    std::lock_guard<std::mutex> lk(g_mu);
    if (g_controls.empty()) build_layout();
    if (!corner_shown()) return;
    const ImVec2 size = ImGui::GetIO().DisplaySize;
    const float shortSide = std::min(size.x, size.y);
    ImDrawList* dl = ImGui::GetForegroundDrawList();
    ImFont* font = ImGui::GetFont();
    const ImU32 edge = IM_COL32(255, 255, 255, 128), text = IM_COL32(255, 255, 255, 224);
    auto fill = [](bool on) { return on ? IM_COL32(255, 255, 255, 144) : IM_COL32(255, 255, 255, 56); };
    auto centre = [&](const Control& c) { return ImVec2(c.fx * size.x, c.fy * size.y); };
    auto circle = [&](const Control& c, bool on) {
        const ImVec2 p = centre(c);
        const float r = c.fr * shortSide;
        dl->AddCircleFilled(p, r, fill(on), 48);
        dl->AddCircle(p, r, edge, 48, std::max(1.0f, r * 0.04f));
        return r;
    };
    auto label = [&](const ImVec2& p, float r, const char* s) {
        const float px = r * 0.9f;
        const ImVec2 t = font->CalcTextSizeA(px, FLT_MAX, 0, s);
        dl->AddText(font, px, ImVec2(p.x - t.x / 2, p.y - t.y / 2), text, s);
    };
    if (controls_shown()) {
        for (const Control& c : g_controls) {
            const float r = circle(c, c.pressed);
            const ImVec2 p = centre(c);
            if (c.kind == kStick) {
                dl->AddCircleFilled(ImVec2(p.x + c.sx * r * 0.6f, p.y + c.sy * r * 0.6f), r * 0.42f,
                                    c.pressed ? IM_COL32(255, 255, 255, 176) : IM_COL32(255, 255, 255, 112), 32);
            } else if (c.arrow != kNone) {
                const float a = r * 0.45f;
                ImVec2 t[3];
                switch (c.arrow) {
                case kUp: t[0] = {p.x, p.y - a}; t[1] = {p.x - a, p.y + a * 0.6f}; t[2] = {p.x + a, p.y + a * 0.6f}; break;
                case kDown: t[0] = {p.x, p.y + a}; t[1] = {p.x + a, p.y - a * 0.6f}; t[2] = {p.x - a, p.y - a * 0.6f}; break;
                case kLeft: t[0] = {p.x - a, p.y}; t[1] = {p.x + a * 0.6f, p.y + a}; t[2] = {p.x + a * 0.6f, p.y - a}; break;
                default: t[0] = {p.x + a, p.y}; t[1] = {p.x - a * 0.6f, p.y - a}; t[2] = {p.x - a * 0.6f, p.y + a}; break;
                }
                dl->AddTriangleFilled(t[0], t[1], t[2], text);
            } else {
                label(p, r, c.label);
            }
        }
    }
    // Settings: three lines; show/hide: a small controller (filled while the controls are shown)
    {
        const float r = circle(g_settings, g_settings.pressed);
        const ImVec2 p = centre(g_settings);
        for (int i = -1; i <= 1; i++)
            dl->AddLine(ImVec2(p.x - r * 0.45f, p.y + i * r * 0.3f), ImVec2(p.x + r * 0.45f, p.y + i * r * 0.3f), text,
                        std::max(1.5f, r * 0.12f));
    }
    {
        const float r = circle(g_toggle, g_toggle.pressed || controls_shown());
        const ImVec2 p = centre(g_toggle);
        dl->AddRect(ImVec2(p.x - r * 0.55f, p.y - r * 0.3f), ImVec2(p.x + r * 0.55f, p.y + r * 0.3f), text, r * 0.25f,
                    std::max(1.5f, r * 0.1f));
        dl->AddCircleFilled(ImVec2(p.x - r * 0.25f, p.y), r * 0.09f, text);
        dl->AddCircleFilled(ImVec2(p.x + r * 0.25f, p.y), r * 0.09f, text);
    }
}
}  // namespace touch_controls
#endif
