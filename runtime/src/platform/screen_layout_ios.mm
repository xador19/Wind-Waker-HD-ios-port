// SPDX-License-Identifier: MPL-2.0
// iOS: landscape or portrait, and where the game picture and the on-screen controls go.
// The iPhone Duo's inner display doesn't turn an app that allows both orientations with the device (it
// resizes it instead), so the app asks for the orientation it wants: landscape, portrait, or (Automatic)
// portrait while the Duo is partly folded (UIHingeInteraction) and landscape otherwise.
// Landscape: the whole screen for both.
// Portrait: the game across the top (16:9 at full width, below the Dynamic Island) and the controls
// below it; on iPhone Duo, while the fold divides the screen (UIViewReservedRegion of the division
// kind, iOS 27.1), the game above the fold and the controls below it, as Duo apps split their content.
// Polled with the display rate (display_rate.cpp, main thread, about twice a second).
#import <UIKit/UIKit.h>
#include <SDL3/SDL.h>
#include <algorithm>
#include <atomic>
#include <cmath>
#include <string>
#include "screen_layout_ios.h"
#include "touch_controls.h"
#include "../overlay/hostui.h"
#include "../gfx/display_modes.h"
#include "../runtime.h"

namespace screen_layout_ios {
namespace {
std::atomic<int> g_choice{kAutomatic};
std::atomic<bool> g_partly_folded{false};  // the hinge is partly open (the Duo stands like a laptop)
int g_applied = -1;                        // the orientation last requested: 0 landscape, 1 portrait
UIHingeInteraction* g_hinge API_AVAILABLE(ios(27.1)) = nil;

// ask for landscape or portrait (SDL's supported orientations follow the hint; UIKit re-reads them)
void request(UIWindow* window, bool portrait) {
    if (g_applied == int(portrait)) return;
    g_applied = int(portrait);
    SDL_SetHint(SDL_HINT_ORIENTATIONS, portrait ? "Portrait" : "LandscapeLeft LandscapeRight");
    const UIInterfaceOrientationMask mask = portrait ? UIInterfaceOrientationMaskPortrait : UIInterfaceOrientationMaskLandscape;
    [window.rootViewController setNeedsUpdateOfSupportedInterfaceOrientations];
    UIWindowSceneGeometryPreferencesIOS* prefs = [[UIWindowSceneGeometryPreferencesIOS alloc] initWithInterfaceOrientations:mask];
    [window.windowScene requestGeometryUpdateWithPreferences:prefs errorHandler:^(NSError* error) {
        LOG("[display] orientation request refused: %s", error.localizedDescription.UTF8String);
    }];
    LOG("[display] requested %s", portrait ? "portrait" : "landscape");
}
bool wanted_portrait() {
    const int c = g_choice;
    return c == kPortrait || (c == kAutomatic && g_partly_folded);
}
}  // namespace

int choice() { return g_choice; }
void set_choice(int c) {
    g_choice = c < kAutomatic || c > kPortrait ? kAutomatic : c;
    hostui::set("screenOrientation", std::to_string(int(g_choice)));
}

void poll(SDL_Window* tv) {
    if (!tv) return;
    UIWindow* window = (__bridge UIWindow*)SDL_GetPointerProperty(SDL_GetWindowProperties(tv),
                                                                 SDL_PROP_WINDOW_UIKIT_WINDOW_POINTER, nullptr);
    UIView* view = window.rootViewController.view ?: window;
    static bool started = false;
    if (!started && view) {
        started = true;
        std::string saved;
        if (hostui::get("screenOrientation", saved)) g_choice = std::clamp(atoi(saved.c_str()), 0, 2);
        if (@available(iOS 27.1, *)) {
            g_hinge = [[UIHingeInteraction alloc] initWithUpdateHandler:^(UIHingeInteraction*, UIHingeInteractionUpdate* update) {
                const bool partly = update.hinge && update.hinge.status == UIHingeStatusPartiallyOpen;
                if (g_partly_folded.exchange(partly) != partly)
                    LOG("[display] iPhone Duo %s", partly ? "partly folded" : update.hinge ? "open or closed" : "hinge unavailable");
            }];
            [view addInteraction:g_hinge];
        }
    }
    request(window, wanted_portrait());
    const CGSize size = view.bounds.size;
    if (!view || size.width < 1 || size.height < 1) return;
    const bool portrait = size.height > size.width;
    float game[4] = {0, 0, 1, 1}, controls[4] = {0, 0, 1, 1};
    bool fold = false;
    if (portrait) {
        const UIEdgeInsets safe = view.safeAreaInsets;
        CGFloat gameTop = safe.top, gameBottom = safe.top + size.width * 9 / 16, controlsTop = gameBottom;
        if (@available(iOS 27.1, *)) {
            // the fold: a band across the screen where content should divide in two
            for (UIViewReservedRegion* region in [view reservedRegionsOfKind:[UIViewReservedRegionKind divisionRegionKind]]) {
                const CGRect r = region.frame;
                if (!region.active || r.size.width < size.width / 2 || CGRectGetMidY(r) < size.height / 4 ||
                    CGRectGetMidY(r) > size.height * 3 / 4)
                    continue;
                gameBottom = r.origin.y;
                controlsTop = CGRectGetMaxY(r);
                fold = true;
                break;
            }
        }
        const CGFloat controlsBottom = size.height - safe.bottom;
        game[0] = 0;
        game[1] = gameTop / size.height;
        game[2] = 1;
        game[3] = std::max<CGFloat>(gameBottom - gameTop, 1) / size.height;
        controls[0] = 0;
        controls[1] = controlsTop / size.height;
        controls[2] = 1;
        controls[3] = std::max<CGFloat>(controlsBottom - controlsTop, 1) / size.height;
    }
    static float last[9] = {-1};
    const float now[9] = {game[0], game[1], game[2], game[3], controls[0], controls[1], controls[2], controls[3],
                          float(portrait) + 2 * float(fold)};
    bool changed = false;
    for (int i = 0; i < 9; i++) changed |= std::fabs(now[i] - last[i]) > 1e-4f;
    if (!changed) return;
    for (int i = 0; i < 9; i++) last[i] = now[i];
    // in portrait "Match window" renders at least 16:9 (a taller area letterboxes the picture)
    gfx::set_picture_area(game[0], game[1], game[2], game[3], portrait ? 16.0f / 9.0f : 0.0f);
    touch_controls::set_area(controls[0], controls[1], controls[2], controls[3], portrait,
                             float(size.width / size.height));
    int sw = 0, sh = 0;
    SDL_GetWindowSize(tv, &sw, &sh);
    const UIEdgeInsets safe = view.safeAreaInsets;
    LOG("[display] %s layout: game %.2f..%.2f, controls %.2f..%.2f of the height%s (view %.0fx%.0f, SDL window %dx%d, "
        "interface orientation %ld, safe area t%.0f b%.0f l%.0f r%.0f)", portrait ? "portrait" : "landscape",
        game[1], game[1] + game[3], controls[1], controls[1] + controls[3], fold ? " (split at the fold)" : "",
        size.width, size.height, sw, sh, (long)window.windowScene.interfaceOrientation, safe.top, safe.bottom, safe.left,
        safe.right);
}
}  // namespace screen_layout_ios
