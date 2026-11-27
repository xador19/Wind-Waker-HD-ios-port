// SPDX-License-Identifier: MPL-2.0
// iOS: ProMotion keeps an app's layer at 60 Hz unless the app asks for more; Info.plist's
// CADisableMinimumFrameDurationOnPhone only allows it. An idle display link carries the request
// (preferredFrameRateRange), following the chosen frame rate (display_rate.cpp, main thread).
#import <QuartzCore/QuartzCore.h>
#import <Foundation/Foundation.h>
#include "../runtime.h"

@interface WWHDFrameRateRequest : NSObject
- (void)tick:(CADisplayLink*)link;
@end
@implementation WWHDFrameRateRequest
- (void)tick:(CADisplayLink*)link {}
@end

namespace display_rate {
void ios_request_rate(int fps) {
    static CADisplayLink* link = nil;
    static WWHDFrameRateRequest* target = nil;
    static int requested = -1;
    const int hz = fps > 60 ? 120 : 60;
    if (hz == requested) return;
    requested = hz;
    if (!link) {
        target = [WWHDFrameRateRequest new];
        link = [CADisplayLink displayLinkWithTarget:target selector:@selector(tick:)];
        [link addToRunLoop:[NSRunLoop mainRunLoop] forMode:NSRunLoopCommonModes];
    }
    link.preferredFrameRateRange = CAFrameRateRangeMake(hz > 60 ? 80 : 30, hz, hz);
    LOG("[display] requested %d Hz (ProMotion)", hz);
}
}  // namespace display_rate
