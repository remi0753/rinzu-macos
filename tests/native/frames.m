#include "../../native/src/macos.m"
#include <assert.h>
#include <stdio.h>
#include <objc/runtime.h>
static BOOL fixture_visible;
@interface RZFrameFixtureWindow : RZMacNativeWindow
@end
@implementation RZFrameFixtureWindow
- (NSWindowOcclusionState)occlusionState {
  return NSWindowOcclusionStateVisible;
}
@end

static void *session, *device, *surface, *root, *frame_clock;
static int64_t token;
static int phase;
static double entered;
static int64_t idleTicks;
static BOOL skipped_visible;
static void begin(void) {
  token = rinzu_macos_wait_token();
  assert(rinzu_macos_frame_wait_begin(frame_clock, token) == 0);
  assert(rinzu_macos_frame_wait_begin(frame_clock, rinzu_macos_wait_token()) == RZ_BUSY);
}
static BOOL ready(void) {
  return rinzu_native_completion_is_done(rinzu_macos_frame_completion(frame_clock, token));
}
static void finish(int expected) {
  struct MacFrameInfo info;
  assert(rinzu_macos_frame_take(frame_clock, token, &info) == expected);
  if (expected)
    assert(info.width > 0 && info.height > 0 && info.sequence > 0 && info.scale >= 1);
  if (expected && phase == 1 && !fixture_visible) {
    void *command = rinzu_macos_command(rinzu_macos_command_create(device));
    struct MacColor clear = {0, 0, 0, 1};
    assert(rinzu_macos_command_render_matching(command, surface, &clear, 0, info.height) ==
           RZ_ARGUMENT);
    assert(rinzu_macos_command_render_matching(command, surface, &clear, info.width + 1,
                                               info.height) == RZ_NO_DRAWABLE);
    RZMacCommand *state = (RZMacCommand *)lookup(command, RZ_COMMAND);
    RZMacView *view = (RZMacView *)lookup(surface, RZ_VIEW);
    assert(!state.state && !state.command && !state.drawable && !view.leases);
    assert(rinzu_macos_command_render_matching(command, surface, &clear, info.width, info.height) ==
           0);
    assert(rinzu_macos_command_state(command) == 1 && view.leases == 1);
    assert(state.targetFormat == 6);
    assert(rinzu_macos_command_tag_presentation(command, 0) == RZ_ARGUMENT);
    assert(rinzu_macos_command_tag_presentation(command, 17) == 0);
    assert(rinzu_macos_surface_presented_tag(surface, CACurrentMediaTime()) == 0);
    assert(rinzu_macos_surface_device(surface, device) == RZ_BUSY);
    assert(rinzu_macos_surface_format(surface, 2) == RZ_BUSY);
    assert(rinzu_macos_command_abandon(command) == 0 && !view.leases);
    assert(state.presentationTag == 0);
    assert(rinzu_macos_command_tag_presentation(command, 18) == RZ_BUSY);
    assert(rinzu_macos_surface_presented_tag(surface, NAN) == RZ_ARGUMENT);
    RZMacPresentations *history = [RZMacPresentations new];
    [history record:7 at:2.5];
    [history record:4 at:1.5];
    [history record:8 at:0];
    assert([history tagAt:1.0] == 0 && [history tagAt:1.5] == 4 && [history tagAt:3.0] == 7);
    for (int i = 0; i < RZ_PRESENTATION_LIMIT; ++i)
      [history record:100 + i at:4.0 + i];
    assert([history tagAt:3.0] == 0 && [history tagAt:4.0] == 100);
    void *replacement = rinzu_macos_device(rinzu_macos_device_create(session));
    assert(rinzu_macos_device_available(replacement));
    assert(rinzu_macos_surface_device(surface, replacement) == 0);
    assert(rinzu_macos_surface_device(surface, device) == 0);
    assert(rinzu_macos_device_destroy(replacement) == 0);
    assert(rinzu_macos_command_destroy(command) == 0);
    puts("PASS:frames:stale-drawable:idle-unleased:matching-abandon");
  }
  struct MacFrameTiming timing;
  assert(rinzu_macos_frame_timing(frame_clock, &timing) == 0);
  if (expected && ((RZMacFrameClock *)lookup(frame_clock, RZ_FRAME_CLOCK)).displayPaced) {
    if (@available(macOS 14.0, *))
      assert(timing.source == 1 && timing.maximumFPS > 0 && timing.period > 0);
  }
  assert(rinzu_macos_frame_finish(frame_clock, token) == 0);
  assert(!rinzu_macos_frame_wait_owned(frame_clock, token));
}
static void receive(void *raw, const struct MacEvent *event) {
  assert(raw == session);
  if (event->kind == RZ_STARTED) {
    assert(phase == 0);
    begin();
    phase = 1;
  }
}
int main(int argc, const char **argv) {
  @autoreleasepool {
    fixture_visible = argc == 2 && !strcmp(argv[1], "fixture");
    if (fixture_visible) {
      // Preserve the KVO subclass installed by AppKit on each window.
      SEL getter = @selector(occlusionState);
      Method fixture = class_getInstanceMethod(RZFrameFixtureWindow.class, getter);
      assert(class_addMethod(RZMacNativeWindow.class, getter, method_getImplementation(fixture),
                             method_getTypeEncoding(fixture)));
    }
    session = rinzu_macos_session(rinzu_macos_open());
    if (!rinzu_macos_metal_available())
      return 77;
    device = rinzu_macos_device(rinzu_macos_device_create(session));
    void *window = rinzu_macos_window(
        rinzu_macos_window_create(session, (const uint8_t *)"Frame frame_clock", 11, 320, 180));
    root = rinzu_macos_window_content(window);
    struct MacRect rect = {0, 0, 320, 180};
    surface = rinzu_macos_view(rinzu_macos_surface_scoped(device, window, &rect));
    assert(rinzu_macos_surface_pixel_format(surface) == 2);
    assert(rinzu_macos_surface_format(surface, 1) == RZ_ARGUMENT);
    assert(rinzu_macos_surface_format(root, 6) == RZ_ARGUMENT);
    assert(rinzu_macos_surface_format(surface, 6) == 0);
    assert(rinzu_macos_surface_pixel_format(surface) == 6);
    RZMacView *colorView = (RZMacView *)lookup(surface, RZ_VIEW);
    CAMetalLayer *layer = (CAMetalLayer *)colorView.view.layer;
    assert(layer.pixelFormat == MTLPixelFormatBGRA8Unorm_sRGB && layer.colorspace);
    assert(rinzu_macos_view_add(root, surface) == 0);
    assert(rinzu_macos_frame_create(surface, 0) == RZ_ARGUMENT);
    BOOL display = argc == 2 && !strcmp(argv[1], "display");
    frame_clock = rinzu_macos_frame(display ? rinzu_macos_frame_create_display(surface, 120)
                                            : rinzu_macos_frame_create(surface, 120));
    assert(frame_clock && rinzu_macos_frame_create(surface, 60) == RZ_BUSY);
    assert(rinzu_macos_frame_state(frame_clock) == 0);
    assert(rinzu_macos_frame_wait_begin(frame_clock, rinzu_macos_wait_token()) == RZ_BUSY);
    assert(rinzu_macos_window_show(window) == 0);
    __block unsigned guard = 0;
    NSTimer *driver = [NSTimer
        scheduledTimerWithTimeInterval:0.002
                               repeats:YES
                                 block:^(NSTimer *tick) {
                                   (void)tick;
                                   ++guard;
                                   if (!fixture_visible && guard == 125 && phase == 1 && !ready()) {
                                     skipped_visible = YES;
                                     assert(rinzu_macos_stop(session) == 0);
                                     return;
                                   }
                                   assert(guard < 4000);
                                   double now = CACurrentMediaTime();
                                   if (phase == 1 && ready()) {
                                     finish(1);
                                     begin();
                                     for (unsigned i = 0; i < 1000; ++i)
                                       assert(rinzu_macos_frame_request(frame_clock) == 0);
                                     struct MacFrameStatistics stats;
                                     assert(rinzu_macos_frame_statistics(frame_clock, &stats) ==
                                                0 &&
                                            stats.coalesced >= 999);
                                     phase = 2;
                                   } else if (phase == 2 && ready()) {
                                     finish(1);
                                     idleTicks =
                                         ((RZMacFrameClock *)lookup(frame_clock, RZ_FRAME_CLOCK))
                                             .ticks;
                                     begin();
                                     entered = now;
                                     phase = 3;
                                   } else if (phase == 3 && ready()) {
                                     // AppKit can deliver its initial exposure after the second
                                     // frame, particularly under TSan. Begin the idle interval
                                     // after the last legitimate invalidation has been consumed.
                                     finish(1);
                                     idleTicks =
                                         ((RZMacFrameClock *)lookup(frame_clock, RZ_FRAME_CLOCK))
                                             .ticks;
                                     begin();
                                     entered = now;
                                   } else if (phase == 3 && now - entered > 0.05) {
                                     RZMacFrameClock *state =
                                         (RZMacFrameClock *)lookup(frame_clock, RZ_FRAME_CLOCK);
                                     assert(!ready() && !state.timer && state.ticks == idleTicks);
                                     assert(rinzu_macos_view_hidden(root, true) == 0);
                                     assert(rinzu_macos_frame_request(frame_clock) == 0);
                                     entered = now;
                                     phase = 4;
                                   } else if (phase == 4 && now - entered > 0.05) {
                                     RZMacFrameClock *state =
                                         (RZMacFrameClock *)lookup(frame_clock, RZ_FRAME_CLOCK);
                                     assert(!ready() && !state.timer && state.ticks == idleTicks);
                                     assert(rinzu_macos_view_hidden(root, false) == 0);
                                     phase = 5;
                                   } else if (phase == 5 && ready()) {
                                     finish(1);
                                     begin();
                                     rinzu_native_completion_t *completion =
                                         rinzu_macos_frame_completion(frame_clock, token);
                                     atomic_store_explicit(&completion->cancelled, 1,
                                                           memory_order_release);
                                     wake_application();
                                     phase = 6;
                                   } else if (phase == 6 && ready()) {
                                     finish(0);
                                     assert(rinzu_macos_frame_request(frame_clock) == 0);
                                     begin();
                                     phase = 7;
                                   } else if (phase == 7 && ready()) {
                                     finish(1);
                                     for (unsigned i = 0; i < 8; ++i)
                                       assert(rinzu_macos_frame_retry(frame_clock) == 0);
                                     assert(((RZMacFrameClock *)lookup(frame_clock, RZ_FRAME_CLOCK))
                                                .retryDelay == 0.25);
                                     begin();
                                     entered = now;
                                     phase = 8;
                                   } else if (phase == 8 && ready()) {
                                     assert(now - entered >= 0.20);
                                     finish(1);
                                     assert(rinzu_macos_frame_presented(frame_clock) == 0);
                                     assert(((RZMacFrameClock *)lookup(frame_clock, RZ_FRAME_CLOCK))
                                                .retryDelay == 0);
                                     begin();
                                     assert(rinzu_macos_view_destroy(surface) == 0);
                                     assert(ready());
                                     assert(rinzu_macos_frame_destroy(frame_clock) == RZ_BUSY);
                                     finish(0);
                                     assert(rinzu_macos_frame_destroy(frame_clock) == 0);
                                     assert(rinzu_macos_frame_request(frame_clock) == RZ_INVALID);
                                     phase = 9;
                                     assert(rinzu_macos_stop(session) == 0);
                                   }
                                 }];
    assert(rinzu_macos_run(session, session, receive) == 0);
    [driver invalidate];
    if (skipped_visible) {
      finish(0);
      assert(rinzu_macos_frame_destroy(frame_clock) == 0);
      assert(rinzu_macos_close(session) == 0);
      puts("SKIP:frames:real-window-occluded");
      return 77;
    }
    assert(phase == 9);
    assert(rinzu_macos_close(session) == 0);
    struct MacStatistics stats;
    assert(rinzu_macos_statistics(&stats) == 0 && !stats.retainedControls && !stats.frameTimers &&
           !stats.frameWaiters);
    puts(fixture_visible ? "PASS:frames:fixture-occlusion" : "PASS:frames:real-occlusion");
    puts("PASS:frames:1000-coalesced:idle-zero:hidden-zero:cancel-idle:retry:view-destroy:closed");
  }
  return 0;
}
