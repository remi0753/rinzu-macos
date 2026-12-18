#import <AppKit/AppKit.h>
#import <Metal/Metal.h>
#import <QuartzCore/CAMetalLayer.h>
#import <QuartzCore/CATransaction.h>
#import <QuartzCore/CADisplayLink.h>
#import <ImageIO/ImageIO.h>
#import <CoreText/CoreText.h>
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>
#include "rinzu_macos.h"
#include "rinzu/native_completion.h"
#include <math.h>
#include <stdlib.h>
#include <string.h>
#include <zlib.h>

enum {
  RZ_OWNER = -7801,
  RZ_INVALID = -7802,
  RZ_BUSY = -7803,
  RZ_ARGUMENT = -7804,
  RZ_NO_METAL = -7805,
  RZ_SHADER = -7806,
  RZ_EXCEPTION = -7807,
  RZ_OVERFLOW = -7808,
  RZ_GPU = -7809,
  RZ_NO_DRAWABLE = -7810
};
enum {
  RZ_SESSION = 1,
  RZ_WINDOW,
  RZ_VIEW,
  RZ_DEVICE,
  RZ_BUFFER,
  RZ_LIBRARY,
  RZ_COMPUTE,
  RZ_RENDER,
  RZ_COMMAND,
  RZ_MENU,
  RZ_TEXTURE,
  RZ_SAMPLER,
  RZ_FONT,
  RZ_TEXT,
  RZ_FRAME_CLOCK
};
enum {
  RZ_STARTED = 1,
  RZ_CLOSE_REQUESTED,
  RZ_RESIZED,
  RZ_DRAW,
  RZ_QUIT_REQUESTED,
  RZ_KEY_DOWN,
  RZ_KEY_UP,
  RZ_MOUSE_DOWN,
  RZ_MOUSE_UP,
  RZ_MOUSE_MOVED,
  RZ_STOPPED,
  RZ_ACTION,
  RZ_TEXT_CHANGED,
  RZ_SELECTION_CHANGED,
  RZ_SCROLL,
  RZ_FOCUS,
  RZ_WINDOW_STATE,
  RZ_TASK_FINISHED,
  RZ_INPUT_LIMIT,
  RZ_DATA,
  RZ_ENVIRONMENT,
  RZ_INPUT,
  RZ_EVENT_OVERFLOW,
  RZ_WINDOW_PLACEMENT,
  RZ_WINDOW_TABS,
  RZ_DIVIDER,
  RZ_REOPEN,
  RZ_NEW_TAB
};
enum {
  RZ_EVENT_LIMIT = 256,
  RZ_BUFFER_LIMIT = 268435456,
  RZ_TEXT_LIMIT = 1048576,
  RZ_CLIPBOARD_LIMIT = 8 * 1024 * 1024,
  RZ_EVENT_BYTES_LIMIT = 8388608
};
enum { RZ_ALPHA_DEFAULT, RZ_ALPHA_PREMULTIPLIED, RZ_ALPHA_STRAIGHT };
@class RZMacSession, RZMacWindow, RZMacView, RZMacDevice, RZMacCommand, RZMacMenu, RZMacSheet,
    RZMacFrameClock, RZMacDataController;
@interface RZMacHandle : NSObject
@property(nonatomic) int kind;
@property(nonatomic) int64_t identity;
@property(nonatomic) BOOL closed;
@property(nonatomic) NSUInteger leases;
@property(nonatomic, weak) RZMacSession *owner;
@end
@implementation RZMacHandle
@end

@interface RZMacSession : RZMacHandle <NSApplicationDelegate> {
@public
  struct MacEvent events[RZ_EVENT_LIMIT];
  unsigned head, count;
  int64_t sequence;
  void (*handler)(void *, const struct MacEvent *);
  void *handlerContext;
  rinzu_native_completion_v2_t eventCompletion;
  rinzu_native_completion_v2_t runCompletion;
  rinzu_native_byte_array_t eventSnapshot;
  rinzu_native_byte_array_t clipboardSnapshot;
  rinzu_native_byte_array_t resourceRootSnapshot;
  rinzu_native_byte_array_t fontCatalogSnapshot;
  struct MacEvent selectedEvent;
}
@property(nonatomic) BOOL running, stopping, overflow, closing, scheduled, delivering;
@property(nonatomic) BOOL streaming, eventSelected, hasRun, streamPrepared, streamCancelled;
@property(nonatomic) BOOL activationConfigured;
@property(nonatomic) BOOL recoverEventOverflow;
@property(nonatomic) int64_t eventWaitToken, runWaitToken, payloadBytes;
@property(nonatomic) int64_t scopeToken;
@property(nonatomic, strong) NSMutableDictionary<NSNumber *, NSData *> *payloads;
@property(nonatomic, strong) NSData *selectedText;
@property(nonatomic, strong) id previousDelegate;
@property(nonatomic, strong) NSMenu *previousMenu;
@property(nonatomic, strong) NSMenu *fallbackMenu;
@property(nonatomic, strong) RZMacMenu *sharedMenu;
@property(nonatomic, strong) NSPasteboard *pasteboard;
@property(nonatomic, strong) NSData *clipboardData;
@property(nonatomic, strong) NSData *resourceRootData;
@property(nonatomic, strong) NSData *fontCatalogData;
@property(nonatomic) BOOL fontCatalogValid;
@property(nonatomic) int64_t clipboardToken;
@property(nonatomic) int64_t environmentGeneration, fontGeneration;
@property(nonatomic, strong) NSMutableArray *environmentObservers;
@property(nonatomic) BOOL observingEnvironment;
@property(nonatomic, strong) id<NSObject> deviceObserver;
@property(nonatomic, weak) RZMacWindow *activeWindow;
- (void)enqueue:(struct MacEvent)event;
- (void)enqueue:(struct MacEvent)event text:(NSData *)text;
- (void)clearEvents;
- (void)eventOverflow;
- (void)deliverEvents;
- (void)drain;
- (void)started;
@end
@interface RZMacWindow : RZMacHandle <NSWindowDelegate>
@property(nonatomic) int64_t scopeToken;
@property(nonatomic) BOOL activateOnShow;
@property(nonatomic) BOOL closing, sheetsStopping, stateKnown, inFullScreenTransition;
@property(nonatomic) BOOL placementKnown;
@property(nonatomic) BOOL liveResizePreview, previewingLiveResize;
@property(nonatomic) NSRect lastFrame;
@property(nonatomic) int64_t lastDisplay;
@property(nonatomic) struct MacWindowTabs lastTabs;
@property(nonatomic) int32_t lastState;
@property(nonatomic, strong) NSWindow *window;
@property(nonatomic, strong) RZMacView *content;
@property(nonatomic, weak) RZMacView *textKeyView;
@property(nonatomic, strong) NSColor *savedBackgroundColor;
@property(nonatomic) BOOL transparentBackground, savedOpaque;
@property(nonatomic, strong) RZMacMenu *menu;
@property(nonatomic, strong) RZMacSheet *sheet;
@end
@interface RZMacSheet : NSObject {
@public
  rinzu_native_completion_v2_t completion;
  rinzu_native_byte_array_t snapshot;
}
@property(nonatomic) int64_t token;
@property(nonatomic) int32_t result;
@property(nonatomic) BOOL cancelRequested, dismissIssued, finished;
@property(nonatomic, weak) RZMacWindow *parent;
@property(nonatomic, strong) NSWindow *window;
@property(nonatomic, strong) id payload;
@property(nonatomic, strong) NSData *path;
@property(nonatomic, strong) NSString *failure;
@end
@implementation RZMacSheet
@end
@interface RZMacNativeWindow : NSWindow
@property(nonatomic, weak) RZMacWindow *control;
@end
@interface RZMacMenu : RZMacHandle
@property(nonatomic, strong) NSMenu *menu;
@property(nonatomic, weak) RZMacMenu *parent;
@property(nonatomic, weak) RZMacWindow *scopeWindow;
- (void)activated:(NSMenuItem *)sender;
@end
// Only tagged drawables allocate a timeline. Metal callbacks retain it alone,
// never a view, drawable, command or the Main-only handle registry.
enum { RZ_PRESENTATION_LIMIT = 64 };
@interface RZMacPresentations : NSObject {
  double times[RZ_PRESENTATION_LIMIT];
  int64_t tags[RZ_PRESENTATION_LIMIT];
  unsigned next;
}
- (void)record:(int64_t)tag at:(double)time;
- (int64_t)tagAt:(double)time;
@end
@implementation RZMacPresentations
- (void)record:(int64_t)tag at:(double)time {
  if (!(time > 0) || !isfinite(time))
    return;
  @synchronized(self) {
    times[next] = time;
    tags[next] = tag;
    next = (next + 1) % RZ_PRESENTATION_LIMIT;
  }
}
- (int64_t)tagAt:(double)time {
  // Callback delivery order is not a substitute for presentation order.
  double best = 0;
  int64_t tag = 0;
  @synchronized(self) {
    for (unsigned i = 0; i < RZ_PRESENTATION_LIMIT; ++i) {
      if (times[i] <= time && times[i] > best) {
        best = times[i];
        tag = tags[i];
      }
    }
  }
  return tag;
}
@end

@interface RZMacView : RZMacHandle <NSTextViewDelegate, NSTextFieldDelegate> {
@public
  rinzu_native_byte_array_t textSnapshot;
}
@property(nonatomic, strong) NSView *view;
@property(nonatomic, weak) RZMacView *parent;
@property(nonatomic, weak) RZMacWindow *rootWindow;
@property(nonatomic, weak) RZMacWindow *scopeWindow;
@property(nonatomic, strong) RZMacDevice *device;
@property(nonatomic, strong) CAMetalLayer *metalLayer;
@property(nonatomic, strong) RZMacPresentations *presentations;
@property(nonatomic, strong) CALayer *resizeRight, *resizeBelow;
@property(nonatomic, strong) NSColor *resizeBackground;
@property(nonatomic) BOOL holdingResizeContents;
@property(nonatomic) BOOL savedSurfaceClipping;
@property(nonatomic) int widgetKind;
@property(nonatomic) int64_t action, snapshotToken;
@property(nonatomic) BOOL updating, enabled, marking;
@property(nonatomic, strong) NSData *snapshotData;
@property(nonatomic, strong) NSTextView *fieldEditor;
@property(nonatomic) BOOL textEditable;
@property(nonatomic) NSUInteger textKeyFlags;
@property(nonatomic, copy) NSArray<NSArray *> *textKeys;
@property(nonatomic) NSPoint scrollOrigin;
@property(nonatomic, weak) RZMacFrameClock *clock;
@property(nonatomic, strong) RZMacDataController *dataController;
@end
@interface RZMacDataNode : NSObject
@property(nonatomic) int64_t identity;
@property(nonatomic) NSUInteger depth;
@property(nonatomic, weak) RZMacDataNode *parent;
@property(nonatomic, strong) NSArray<NSString *> *cells;
@property(nonatomic, strong) NSMutableArray<RZMacDataNode *> *children;
@property(nonatomic) NSInteger flatRow;
@end
@interface RZMacDataModel : NSObject
@property(nonatomic, strong) NSMutableArray<RZMacDataNode *> *rows, *roots;
@property(nonatomic, strong) NSMutableDictionary<NSNumber *, RZMacDataNode *> *byId;
@property(nonatomic) int64_t bytes;
@end
@interface RZMacDataController : NSObject <NSTableViewDataSource, NSTableViewDelegate,
                                           NSOutlineViewDataSource, NSOutlineViewDelegate>
@property(nonatomic, weak) RZMacView *view;
@property(nonatomic, weak) NSTableView *table;
@property(nonatomic, strong) RZMacDataModel *model, *pending;
@property(nonatomic, strong) NSMutableSet<NSNumber *> *expanded;
@property(nonatomic, strong) NSHashTable<NSTableCellView *> *cells;
@property(nonatomic) int64_t token, revision, columnBytes;
@property(nonatomic) NSInteger sortColumn;
@property(nonatomic) BOOL tree, updating, ascending, applicationSort;
- (RZMacDataNode *)nodeAtRow:(NSInteger)row;
- (NSInteger)rowForNode:(RZMacDataNode *)node;
- (int64_t)selectedId;
- (NSArray<NSNumber *> *)selectedIds;
- (void)reloadKeeping:(NSArray<NSNumber *> *)identities;
- (void)sortModel;
- (void)emit:(int64_t)kind row:(NSInteger)row;
- (void)activated:(id)sender;
@end
struct RZInputSpan {
  NSRange range;
  NSRect rect;
  NSInteger line;
};
@interface RZMacNativeView : NSView <NSTextInputClient>
@property(nonatomic, weak) RZMacView *control;
@property(nonatomic, strong) NSDictionary *inputSnapshot;
@property(nonatomic, strong) NSData *inputData, *inputGridData, *inputSpans;
@property(nonatomic, strong) NSTextInputContext *ownedInputContext;
@property(nonatomic, strong) NSString *inputTransientText, *inputCommand;
@property(nonatomic, strong) NSEvent *inputKey;
@property(nonatomic) NSRange inputMarkedRange, inputSelection;
@property(nonatomic) BOOL acceptsFileDrops;
@property(nonatomic) BOOL inputProduced, suppressInput, inputPending, inputActive, inputFocused;
@property(nonatomic) int64_t inputEpoch, inputMutationSequence, inputAcknowledged, inputRangeBase;
@property(nonatomic, strong) NSTrackingArea *inputTracking;
@property(nonatomic, strong) NSCursor *explicitCursor;
- (BOOL)inputEnabled;
- (NSString *)inputQueryText;
- (void)clearInputMark;
- (void)detachInput;
- (void)syncInputContext;
- (void)emitInput:(NSInteger)kind
             text:(NSString *)text
        selection:(NSRange)selection
      replacement:(NSRange)replacement
              key:(NSEvent *)key
            flags:(NSInteger)flags;
@end
@interface RZMacDevice : RZMacHandle
@property(nonatomic, strong) id<MTLDevice> device;
@property(nonatomic, strong) id<MTLCommandQueue> queue;
@property(nonatomic) BOOL removed;
@end
@interface RZMacBuffer : RZMacHandle {
@public
  rinzu_native_byte_array_t snapshot;
}
@property(nonatomic, strong) RZMacDevice *device;
@property(nonatomic, strong) id<MTLBuffer> buffer;
@property(nonatomic) NSUInteger length;
@end
@interface RZMacLibrary : RZMacHandle
@property(nonatomic, strong) RZMacDevice *device;
@property(nonatomic, strong) id<MTLLibrary> library;
@end
@interface RZMacTexture : RZMacHandle {
@public
  rinzu_native_byte_array_t snapshot;
}
@property(nonatomic, strong) RZMacDevice *device;
@property(nonatomic, strong) id<MTLTexture> texture;
@property(nonatomic, strong) NSData *readback;
@property(nonatomic) int format, usage, alphaMode;
@end
@interface RZMacSampler : RZMacHandle
@property(nonatomic, strong) RZMacDevice *device;
@property(nonatomic, strong) id<MTLSamplerState> sampler;
@end
@interface RZMacFont : RZMacHandle {
@public
  CTFontRef font;
  rinzu_native_byte_array_t infoSnapshot;
}
@property(nonatomic, strong) NSData *infoData;
@end
@interface RZMacText : RZMacHandle {
@public
  CTFrameRef frame;
  CTLineRef line;
  rinzu_native_byte_array_t shapeSnapshot;
  struct MacTextMetrics metrics;
}
@property(nonatomic, strong) RZMacFont *font;
@property(nonatomic, strong) NSAttributedString *attributed;
@property(nonatomic) int64_t bytes;
@property(nonatomic) double frameHeight;
@property(nonatomic, strong) NSData *shapeData, *glyphData;
@property(nonatomic) BOOL fragment;
@property(nonatomic) int64_t rangeStart, rangeEnd;
@property(nonatomic) double anchorX;
@end
@interface RZMacFrameClock : RZMacHandle {
@public
  rinzu_native_completion_v2_t completion;
  struct MacFrameInfo info;
  struct MacFrameTiming timing;
}
@property(nonatomic, weak) RZMacView *view;
@property(nonatomic, strong) NSTimer *timer;
@property(nonatomic, strong) CADisplayLink *displayLink API_AVAILABLE(macos(14.0));
@property(nonatomic) BOOL displayPaced;
- (void)displayFrame:(CADisplayLink *)link API_AVAILABLE(macos(14.0));
@property(nonatomic) BOOL dirty, animating, stopped, available, wasVisible;
@property(nonatomic) int64_t token, requests, coalesced, ticks, retries;
@property(nonatomic) int32_t failure;
@property(nonatomic) double interval, started, lastTick, retryDelay;
@end
@interface RZMacPipeline : RZMacHandle
@property(nonatomic, strong) RZMacDevice *device;
@property(nonatomic, strong) id<MTLComputePipelineState> compute;
@property(nonatomic, strong) id<MTLRenderPipelineState> render;
@property(nonatomic) int format;
@end
@interface RZMacCommand : RZMacHandle {
@public
  rinzu_native_completion_v2_t completion;
  int32_t result;
  _Atomic uint64_t submitted;
  uint64_t generation;
}
@property(nonatomic, strong) RZMacDevice *device;
@property(nonatomic, strong) id<MTLCommandBuffer> command;
@property(nonatomic, strong) id<MTLComputeCommandEncoder> compute;
@property(nonatomic, strong) id<MTLRenderCommandEncoder> render;
@property(nonatomic, strong) id<CAMetalDrawable> drawable;
@property(nonatomic) int64_t presentationTag;
@property(nonatomic, weak) RZMacView *surface;
@property(nonatomic, strong) RZMacPipeline *pipeline;
@property(nonatomic, strong) RZMacTexture *target;
@property(nonatomic) NSUInteger targetWidth, targetHeight;
@property(nonatomic) int targetFormat;
@property(nonatomic) int targetAlphaMode;
@property(nonatomic, strong) NSMutableArray<RZMacHandle *> *pins;
@property(nonatomic, strong) NSString *failure;
@property(nonatomic) int state; // 0 idle, 1 recording, 2 submitted; reusable after finish.
@property(nonatomic) int64_t waiterToken;
@end
@implementation RZMacView
@end
@implementation RZMacDevice
@end
@implementation RZMacBuffer
@end
@implementation RZMacLibrary
@end
@implementation RZMacTexture
@end
@implementation RZMacSampler
@end
@implementation RZMacFont
- (void)dealloc {
  if (font)
    CFRelease(font);
}
@end
@implementation RZMacText
- (void)dealloc {
  if (frame)
    CFRelease(frame);
  if (line)
    CFRelease(line);
}
@end
static void publish_frame(RZMacFrameClock *clock);
@implementation RZMacFrameClock
- (void)displayFrame:(CADisplayLink *)link API_AVAILABLE(macos(14.0)) {
  @autoreleasepool {
    __attribute__((objc_precise_lifetime)) RZMacFrameClock *current = self;
    link.paused = YES;
    current->timing.timestamp = link.timestamp;
    current->timing.targetTimestamp = link.targetTimestamp;
    current->timing.period = link.targetTimestamp - link.timestamp;
    publish_frame(current);
  }
}
@end
@implementation RZMacPipeline
@end
@implementation RZMacCommand
@end

// Opaque values carry monotonic logical identities, never NSObject addresses.
// Removing an active entry releases its control; an old alias cannot acquire a
// subsequently allocated object at the same address (ABA).
static NSMutableDictionary<NSNumber *, RZMacHandle *> *handles;
static int64_t next_identity;
static int64_t next_waiter;
static _Atomic int64_t next_document_id;
static NSData *diagnostic_data;
static rinzu_native_byte_array_t diagnostic_snapshot;
static int32_t fail(int32_t code, NSString *message) {
  @autoreleasepool {
    @try {
      if ([NSThread isMainThread])
        diagnostic_data =
            [(message ?: @"macOS operation failed") dataUsingEncoding:NSUTF8StringEncoding];
    } @catch (NSException *exception) {
      (void)exception;
      // Failure to allocate/encode the diagnostic must not unwind across C.
      _Exit(70);
    }
  }
  return code;
}
static int32_t caught(NSException *exception) {
  if ([exception.name isEqualToString:NSMallocException])
    _Exit(70);
  return fail(RZ_EXCEPTION, exception.reason ?: exception.name);
}
static RZMacHandle *lookup(void *raw, int kind) {
  if (![NSThread isMainThread] || !raw)
    return nil;
  uintptr_t identity = (uintptr_t)raw;
  if (identity > (uint64_t)next_identity)
    return nil;
  RZMacHandle *handle = handles[@(identity)];
  return handle && !handle.closed && handle.kind == kind ? handle : nil;
}
static void *reference(RZMacHandle *handle) {
  return handle ? (void *)(uintptr_t)handle.identity : NULL;
}
static void retire(RZMacHandle *handle) {
  handle.closed = YES;
  [handles removeObjectForKey:@(handle.identity)];
}
static int32_t missing(void) {
  return fail([NSThread isMainThread] ? RZ_INVALID : RZ_OWNER,
              @"invalid, closed, wrong-kind or wrong-thread handle");
}
static BOOL accepting(RZMacHandle *handle) {
  if (handle.owner.closing)
    return NO;
  if (handle.kind == RZ_WINDOW)
    return !((RZMacWindow *)handle).closing;
  if (handle.kind == RZ_VIEW)
    return !((RZMacView *)handle).scopeWindow.closing;
  if (handle.kind == RZ_MENU)
    return !((RZMacMenu *)handle).scopeWindow.closing;
  return YES;
}
static int64_t publish(RZMacHandle *handle, int kind, RZMacSession *owner) {
  if (!handle || next_identity == INT64_MAX)
    _Exit(70);
  if (!handles)
    handles = [NSMutableDictionary new];
  if (!handles)
    _Exit(70);
  handle.kind = kind;
  handle.identity = ++next_identity;
  handle.owner = owner;
  handles[@(handle.identity)] = handle;
  return handle.identity;
}
static void *by_id(int64_t identity, int kind) {
  if (![NSThread isMainThread] || identity <= 0)
    return NULL;
  RZMacHandle *handle = lookup((void *)(uintptr_t)identity, kind);
  return reference(handle);
}
static NSString *text(const uint8_t *bytes, size_t length) {
  if ((length && !bytes) || length > RZ_BUFFER_LIMIT)
    return nil;
  return [[NSString alloc] initWithBytes:bytes length:length encoding:NSUTF8StringEncoding];
}
static BOOL rect_valid(const struct MacRect *rect) {
  return rect && isfinite(rect->x) && isfinite(rect->y) && isfinite(rect->width) &&
         isfinite(rect->height) && fabs(rect->x) <= 1000000 && fabs(rect->y) <= 1000000 &&
         rect->width >= 0 && rect->height >= 0 && rect->width <= 1000000 && rect->height <= 1000000;
}
static NSRect nsrect(const struct MacRect *rect) {
  return NSMakeRect(rect->x, rect->y, rect->width, rect->height);
}
static RZMacWindow *view_window(RZMacView *view) {
  while (view.parent)
    view = view.parent;
  return view.rootWindow;
}
static struct MacEvent view_event(RZMacView *view, int kind) {
  NSRect bounds = view.view.bounds;
  double scale = view.view.window ? view.view.window.backingScaleFactor : 1.0;
  RZMacWindow *window = view_window(view);
  struct MacEvent event = {.kind = kind,
                           .windowId = window.identity,
                           .viewId = view.identity,
                           .width = bounds.size.width,
                           .height = bounds.size.height,
                           .scale = scale};
  return event;
}
static void cancel_sheet(RZMacSheet *sheet);
static void stop_after_sheets(RZMacSession *session);
static void drain_sheets(RZMacSession *session);
static void wake_application(void) {
  NSEvent *wake = [NSEvent otherEventWithType:NSEventTypeApplicationDefined
                                     location:NSZeroPoint
                                modifierFlags:0
                                    timestamp:0
                                 windowNumber:0
                                      context:nil
                                      subtype:0
                                        data1:0
                                        data2:0];
  [NSApp postEvent:wake atStart:NO];
}
static NSUInteger pixel_bytes(int64_t format);
static void refresh_frame(RZMacFrameClock *clock, BOOL dirty);
static void stop_frame(RZMacFrameClock *clock);
static void stop_frames(RZMacSession *session, RZMacWindow *window);
static BOOL selected_tab(NSWindow *window) {
  NSWindow *selected = window.tabGroup.selectedWindow;
  return !selected || selected == window;
}
static int64_t screen_identity(NSScreen *screen) {
  return [screen.deviceDescription[@"NSScreenNumber"] longLongValue];
}
static RZMacWindow *window_control(NSWindow *window) {
  if (![window isKindOfClass:RZMacNativeWindow.class])
    return nil;
  return ((RZMacNativeWindow *)window).control;
}
static struct MacWindowTabs window_tabs(RZMacWindow *window) {
  NSWindowTabGroup *group = window.window.tabGroup;
  NSArray<NSWindow *> *windows = group.windows;
  NSUInteger index = [windows indexOfObjectIdenticalTo:window.window];
  RZMacWindow *first = window_control(windows.firstObject) ?: window;
  RZMacWindow *selected = window_control(group.selectedWindow) ?: window;
  return (struct MacWindowTabs){.first = first.identity,
                                .selected = selected.identity,
                                .index = index == NSNotFound ? 0 : (int64_t)index,
                                .count = windows.count ?: 1};
}
static void window_tab_state(RZMacWindow *window) {
  if (!window || window.closed || !window.identity)
    return;
  struct MacWindowTabs next = window_tabs(window), last = window.lastTabs;
  if (next.first == last.first && next.selected == last.selected && next.index == last.index &&
      next.count == last.count)
    return;
  window.lastTabs = next;
  [window.owner enqueue:(struct MacEvent){.kind = RZ_WINDOW_TABS, .windowId = window.identity}];
}
static int32_t window_flags(RZMacWindow *window) {
  NSWindow *native = window.window;
  BOOL full = window.inFullScreenTransition ? (window.lastState & 32) != 0
                                            : (native.styleMask & NSWindowStyleMaskFullScreen) != 0;
  return (native.visible ? 1 : 0) | (native.keyWindow ? 2 : 0) | (native.mainWindow ? 4 : 0) |
         (native.miniaturized ? 8 : 0) | (native.zoomed ? 16 : 0) | (full ? 32 : 0) |
         ((native.occlusionState & NSWindowOcclusionStateVisible) && selected_tab(native) ? 0 : 64);
}
static void window_placement(RZMacWindow *window) {
  if (!window || window.closed || !window.identity || window.inFullScreenTransition ||
      window.previewingLiveResize)
    return;
  NSRect rect = window.window.frame;
  int64_t display = screen_identity(window.window.screen);
  int32_t full = (window.window.styleMask & NSWindowStyleMaskFullScreen) != 0;
  if (window.placementKnown && NSEqualRects(window.lastFrame, rect) &&
      display == window.lastDisplay && full == ((window.lastState & 32) != 0))
    return;
  window.placementKnown = YES;
  window.lastFrame = rect;
  window.lastDisplay = display;
  [window.owner enqueue:(struct MacEvent){.kind = RZ_WINDOW_PLACEMENT,
                                          .windowId = window.identity,
                                          .action = display,
                                          .flags = full,
                                          .x = rect.origin.x,
                                          .y = rect.origin.y,
                                          .width = rect.size.width,
                                          .height = rect.size.height}];
}
static void window_state(RZMacWindow *window) {
  if (!window || window.closed || !window.identity)
    return;
  int32_t flags = window_flags(window);
  if (window.stateKnown && flags == window.lastState)
    return;
  window.stateKnown = YES;
  window.lastState = flags;
  // Transitions are rare. Move/resize and repeated AppKit notifications need
  // not rescan all live handles or invalidate every attached surface.
  for (RZMacHandle *handle in handles.allValues) {
    if (handle.kind == RZ_VIEW) {
      RZMacView *target = (RZMacView *)handle;
      if (target.scopeWindow == window && [target.view isKindOfClass:RZMacNativeView.class])
        [(RZMacNativeView *)target.view syncInputContext];
    } else if (handle.kind == RZ_FRAME_CLOCK) {
      RZMacFrameClock *clock = (RZMacFrameClock *)handle;
      if (clock.view.scopeWindow == window || clock.view.rootWindow == window)
        refresh_frame(clock, YES);
    }
  }
  [window.owner enqueue:(struct MacEvent){
                            .kind = RZ_WINDOW_STATE, .windowId = window.identity, .flags = flags}];
}
static RZMacView *responder_view(NSResponder *responder) {
  if ([responder isKindOfClass:RZMacNativeView.class])
    return ((RZMacNativeView *)responder).control;
  if (![responder isKindOfClass:NSView.class])
    return nil;
  for (RZMacHandle *handle in handles.allValues)
    if (handle.kind == RZ_VIEW && (((RZMacView *)handle).view == responder ||
                                   ((RZMacView *)handle).fieldEditor == responder ||
                                   ((RZMacView *)handle).dataController.table == responder))
      return (RZMacView *)handle;
  return nil;
}
static BOOL route_text_key(RZMacWindow *window, NSEvent *event);

@implementation RZMacNativeWindow
- (BOOL)performKeyEquivalent:(NSEvent *)event {
  if (route_text_key(self.control, event))
    return YES;
  return [super performKeyEquivalent:event];
}
- (void)sendEvent:(NSEvent *)event {
  if (!route_text_key(self.control, event))
    [super sendEvent:event];
}
- (BOOL)makeFirstResponder:(NSResponder *)responder {
  RZMacView *before = responder_view(self.firstResponder);
  BOOL accepted = [super makeFirstResponder:responder];
  RZMacView *after = responder_view(self.firstResponder);
  if ([before.view isKindOfClass:RZMacNativeView.class])
    [(RZMacNativeView *)before.view syncInputContext];
  if (after != before && [after.view isKindOfClass:RZMacNativeView.class])
    [(RZMacNativeView *)after.view syncInputContext];
  if (before != after) {
    if (before && !before.closed) {
      struct MacEvent event = view_event(before, RZ_FOCUS);
      event.value = 0;
      [before.owner enqueue:event];
    }
    if (after && !after.closed) {
      struct MacEvent event = view_event(after, RZ_FOCUS);
      event.value = 1;
      [after.owner enqueue:event];
    }
  }
  return accepted;
}
- (void)orderWindow:(NSWindowOrderingMode)place relativeTo:(NSInteger)other {
  [super orderWindow:place relativeTo:other];
  window_state(self.control);
}
- (void)newWindowForTab:(id)sender {
  (void)sender;
  RZMacWindow *window = self.control;
  [window.owner enqueue:(struct MacEvent){.kind = RZ_NEW_TAB, .windowId = window.identity}];
}
- (void)moveTabToNewWindow:(id)sender {
  NSArray<NSWindow *> *previous = self.tabGroup.windows;
  [super moveTabToNewWindow:sender];
  for (NSWindow *member in previous) {
    RZMacWindow *control = window_control(member);
    window_tab_state(control);
    window_state(control);
  }
}
- (void)zoom:(id)sender {
  [super zoom:sender];
  window_state(self.control);
}
@end
static void install_resize_layers(RZMacView *view) {
  if (!view.scopeWindow.liveResizePreview || view.resizeRight)
    return;
  CALayer *host = [CALayer layer];
  view.resizeRight = [CALayer layer];
  view.resizeBelow = [CALayer layer];
  view.resizeRight.backgroundColor = view.resizeBackground.CGColor;
  view.resizeBelow.backgroundColor = view.resizeBackground.CGColor;
  view.view.layer = host;
  view.view.clipsToBounds = YES;
  host.masksToBounds = YES;
  [host addSublayer:view.metalLayer];
  [host addSublayer:view.resizeRight];
  [host addSublayer:view.resizeBelow];
}

static void layout_metal_layer(RZMacView *view) {
  if (!view.resizeRight)
    return;
  NSSize bounds = view.view.bounds.size;
  CAMetalLayer *layer = view.metalLayer;
  CGSize shown = view.holdingResizeContents ? layer.bounds.size : bounds;
  CGFloat coveredWidth = MIN(shown.width, bounds.width);
  // Keep the last drawable at its original size, anchored at the top left.
  // The two fill rectangles never overlap its pixels, including with alpha.
  [CATransaction begin];
  [CATransaction setDisableActions:YES];
  layer.frame = CGRectMake(0, bounds.height - shown.height, shown.width, shown.height);
  view.resizeRight.frame = CGRectMake(coveredWidth, 0, bounds.width - coveredWidth, bounds.height);
  view.resizeBelow.frame = CGRectMake(0, 0, coveredWidth, MAX(0, bounds.height - shown.height));
  [CATransaction commit];
}

static void resized(RZMacView *view) {
  if (!view || view.closed)
    return;
  BOOL previewing = view.scopeWindow.previewingLiveResize;
  if (view.device)
    layout_metal_layer(view);
  if (previewing && (view.device || view.rootWindow))
    return;
  if (view.device) {
    CAMetalLayer *layer = view.metalLayer;
    NSSize size = [view.view convertRectToBacking:view.view.bounds].size;
    layer.contentsScale = view.view.window ? view.view.window.backingScaleFactor : 1.0;
    layer.drawableSize = CGSizeMake(size.width, size.height);
  }
  [view.owner enqueue:view_event(view, RZ_RESIZED)];
  if (view.device)
    [view.owner enqueue:view_event(view, RZ_DRAW)];
  refresh_frame(view.clock, YES);
}
static void input(RZMacView *view, NSEvent *input_event, int kind) {
  if (!view || view.closed)
    return;
  struct MacEvent event = view_event(view, kind);
  NSData *characters = nil;
  if (kind == RZ_KEY_DOWN || kind == RZ_KEY_UP) {
    event.keyCode = input_event.keyCode;
    event.flags = input_event.isARepeat ? 1 : 0;
    characters = [input_event.characters dataUsingEncoding:NSUTF8StringEncoding];
  } else {
    NSPoint point = [view.view convertPoint:input_event.locationInWindow fromView:nil];
    event.x = point.x;
    event.y = point.y;
    // Raw pointer events have no control value. Keep the native event layout.
    event.value = input_event.timestamp;
  }
  event.modifiers = (int64_t)input_event.modifierFlags;
  [view.owner enqueue:event text:characters];
}
// A custom view publishes an immutable, bounded text/geometry projection.
// These methods adapt AppKit only; edits and input permissions belong to its
// Rinzu owner. Proposed replacement ranges are transported without editing the
// application's document or interpreting any application protocol.
static BOOL input_boundary(NSString *text, NSUInteger index) {
  if (index > text.length)
    return NO;
  return index == 0 || index == text.length ||
         !(CFStringIsSurrogateHighCharacter([text characterAtIndex:index - 1]) &&
           CFStringIsSurrogateLowCharacter([text characterAtIndex:index]));
}
static BOOL input_range(NSString *text, NSRange range) {
  return range.location != NSNotFound && range.location <= text.length &&
         range.length <= text.length - range.location && input_boundary(text, range.location) &&
         input_boundary(text, NSMaxRange(range));
}
static NSRange input_pair(NSDictionary *snapshot, NSString *prefix) {
  int64_t start = [snapshot[[prefix stringByAppendingString:@"Start"]] longLongValue];
  NSUInteger length = [snapshot[[prefix stringByAppendingString:@"Length"]] unsignedIntegerValue];
  return NSMakeRange(start < 0 ? NSNotFound : (NSUInteger)start, length);
}
static NSRange input_selection(NSDictionary *snapshot) {
  return input_pair(snapshot, snapshot[@"inputStart"] ? @"input" : @"selected");
}
static NSUInteger input_first_span(const struct RZInputSpan *spans, NSUInteger count,
                                   NSUInteger index) {
  NSUInteger low = 0, high = count;
  while (low < high) {
    NSUInteger middle = low + (high - low) / 2;
    if (NSMaxRange(spans[middle].range) <= index)
      low = middle + 1;
    else
      high = middle;
  }
  return low;
}
static NSUInteger input_first_rect_span(const struct RZInputSpan *spans, NSUInteger count,
                                        NSRange range, NSUInteger textLength) {
  NSUInteger first = input_first_span(spans, count, range.location);
  // At the end of transient text, keep the preceding span's trailing edge.
  if (!range.length && range.location == textLength && first &&
      NSMaxRange(spans[first - 1].range) == range.location)
    --first;
  return first;
}
static struct RZInputSpan input_index_span(NSData *data, NSInteger index) {
  if (index >= 0) {
    const struct RZInputSpan *spans = data.bytes;
    NSUInteger count = data.length / sizeof(*spans);
    NSUInteger position = input_first_span(spans, count, (NSUInteger)index);
    if (position < count && NSLocationInRange((NSUInteger)index, spans[position].range))
      return spans[position];
  }
  return (struct RZInputSpan){.range = NSMakeRange(NSNotFound, 0), .line = NSNotFound};
}
static NSRect input_local_rect(RZMacNativeView *view, NSRect rect) {
  if (!view.isFlipped)
    rect.origin.y = NSHeight(view.bounds) - NSMaxY(rect);
  return rect;
}
static NSRect input_caret(RZMacNativeView *view) {
  NSArray *value = view.inputSnapshot[@"caret"];
  if (value.count != 4)
    return NSZeroRect;
  return input_local_rect(view, NSMakeRect([value[0] doubleValue], [value[1] doubleValue],
                                           [value[2] doubleValue], [value[3] doubleValue]));
}
static NSRect input_screen_rect(RZMacNativeView *view, NSRect rect) {
  NSRect window = [view convertRect:rect toView:nil];
  return view.window ? [view.window convertRectToScreen:window] : NSZeroRect;
}
static NSRect input_character_rect(RZMacNativeView *view, NSRange range, BOOL transient,
                                   NSRangePointer actual) {
  NSString *text = transient ? [view inputQueryText] : (view.inputSnapshot[@"text"] ?: @"");
  NSRange selection = transient ? view.selectedRange : input_selection(view.inputSnapshot);
  NSRange insertion = NSMakeRange(selection.location == NSNotFound ? 0 : NSMaxRange(selection), 0);
  if (range.location == NSNotFound)
    range = insertion;
  if (!input_range(text, range)) {
    if (actual)
      *actual = NSMakeRange(NSNotFound, 0);
    return NSZeroRect;
  }
  if (!range.length && range.location == insertion.location) {
    if (actual)
      *actual = range;
    return input_screen_rect(view, input_caret(view));
  }
  if (transient && view.inputTransientText && view.hasMarkedText) {
    NSRange marked = view.markedRange;
    NSRange covered = NSIntersectionRange(range, marked);
    if (covered.length || (!range.length && NSLocationInRange(range.location, marked))) {
      if (actual)
        *actual = range.length ? covered : range;
      // The owner has not supplied layout for this transient text yet.
      return input_screen_rect(view, input_caret(view));
    }
  }
  NS_VALID_UNTIL_END_OF_SCOPE NSData *data = view.inputSpans;
  const struct RZInputSpan *spans = data.bytes;
  NSUInteger count = data.length / sizeof(*spans);
  NSUInteger first = input_first_rect_span(spans, count, range, text.length);
  NSRect rect = NSZeroRect;
  NSRange covered = NSMakeRange(NSNotFound, 0);
  NSInteger line = -1;
  for (NSUInteger index = first; index < count; ++index) {
    const struct RZInputSpan *span = spans + index;
    NSRange candidate = span->range;
    if (!range.length) {
      if (NSLocationInRange(range.location, candidate) ||
          (range.location == text.length && NSMaxRange(candidate) == text.length)) {
        NSRect next = input_local_rect(view, span->rect);
        if (range.location == NSMaxRange(candidate))
          next.origin.x = NSMaxX(next);
        next.size.width = 0;
        if (actual)
          *actual =
              NSMakeRange(range.location == text.length ? text.length : candidate.location, 0);
        return input_screen_rect(view, next);
      }
      break;
    }
    if (candidate.location >= NSMaxRange(range) || (line >= 0 && line != span->line))
      break;
    NSRect next = input_local_rect(view, span->rect);
    rect = line < 0 ? next : NSUnionRect(rect, next);
    covered = line < 0 ? candidate : NSUnionRange(covered, candidate);
    line = span->line;
  }
  if (actual)
    *actual = covered;
  return line < 0 ? NSZeroRect : input_screen_rect(view, rect);
}
@implementation RZMacNativeView
- (BOOL)inputEnabled {
  return self.inputSnapshot && [self.inputSnapshot[@"enabled"] boolValue] && self.control &&
         !self.control.closed && !self.control.owner.stopping;
}
- (NSTextInputContext *)inputContext {
  if (!self.inputSnapshot)
    return [super inputContext];
  if (!self.ownedInputContext)
    self.ownedInputContext = [[NSTextInputContext alloc] initWithClient:self];
  return self.ownedInputContext;
}
- (void)detachInput {
  self.suppressInput = YES;
  [self.ownedInputContext discardMarkedText];
  [self.ownedInputContext deactivate];
  self.inputActive = NO;
  self.inputFocused = NO;
  self.ownedInputContext = nil;
  self.inputSnapshot = nil;
  self.inputPending = NO;
  self.inputData = nil;
  self.inputGridData = nil;
  self.inputSpans = nil;
  [self clearInputMark];
  self.inputKey = nil;
  self.inputCommand = nil;
  if (self.inputTracking)
    [self removeTrackingArea:self.inputTracking];
  self.inputTracking = nil;
  self.suppressInput = NO;
}
- (void)clearInputMark {
  self.inputTransientText = nil;
  self.inputMarkedRange = NSMakeRange(NSNotFound, 0);
  self.inputSelection = NSMakeRange(0, 0);
}
- (NSDragOperation)draggingEntered:(id<NSDraggingInfo>)sender {
  if (!self.acceptsFileDrops || !self.inputSnapshot || !self.inputEnabled || self.hasMarkedText ||
      !(sender.draggingSourceOperationMask & NSDragOperationCopy))
    return NSDragOperationNone;
  return [sender.draggingPasteboard
             canReadObjectForClasses:@[ NSURL.class ]
                             options:@{NSPasteboardURLReadingFileURLsOnlyKey : @YES}]
             ? NSDragOperationCopy
             : NSDragOperationNone;
}
- (BOOL)performDragOperation:(id<NSDraggingInfo>)sender {
  if ([self draggingEntered:sender] == NSDragOperationNone)
    return NO;
  NSArray<NSURL *> *urls = [sender.draggingPasteboard
      readObjectsForClasses:@[ NSURL.class ]
                    options:@{NSPasteboardURLReadingFileURLsOnlyKey : @YES}];
  if (!urls.count || urls.count > 128)
    return NO;
  NSMutableArray *paths = [NSMutableArray arrayWithCapacity:urls.count];
  NSUInteger size = 0;
  for (NSURL *url in urls) {
    NSString *path = url.path;
    if (!url.isFileURL || !path.isAbsolutePath ||
        (size += [path lengthOfBytesUsingEncoding:NSUTF8StringEncoding]) > 65536)
      return NO;
    [paths addObject:path];
  }
  NSData *data = [NSJSONSerialization dataWithJSONObject:paths options:0 error:NULL];
  if (!data.length || data.length > 65536 || ![self.window makeFirstResponder:self])
    return NO;
  NSString *value = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
  [self emitInput:15
             text:value
        selection:NSMakeRange(NSNotFound, 0)
      replacement:NSMakeRange(NSNotFound, 0)
              key:nil
            flags:0];
  return YES;
}
- (void)syncInputContext {
  if (!self.inputSnapshot)
    return;
  BOOL focused = self.isAccessibilityFocused;
  if (focused != self.inputFocused) {
    self.inputFocused = focused;
    [self emitInput:12
               text:nil
          selection:NSMakeRange(NSNotFound, 0)
        replacement:NSMakeRange(NSNotFound, 0)
                key:nil
              flags:(focused ? 1 : 0) | (NSApp.active ? 2 : 0)];
  }
  BOOL active = self.inputEnabled && focused;
  if (active == self.inputActive)
    return;
  self.inputActive = active;
  if (active)
    [[self inputContext] activate];
  else
    [self.ownedInputContext deactivate];
}
- (void)emitInput:(NSInteger)kind
             text:(NSString *)text
        selection:(NSRange)selection
      replacement:(NSRange)replacement
              key:(NSEvent *)key
            flags:(NSInteger)flags {
  if (self.suppressInput || !self.control || self.control.closed || !self.inputSnapshot)
    return;
  BOOL keyboard = key && (key.type == NSEventTypeKeyDown || key.type == NSEventTypeKeyUp ||
                          key.type == NSEventTypeFlagsChanged);
  BOOL charactersAvailable = keyboard && key.type != NSEventTypeFlagsChanged;
  BOOL scroll = key && key.type == NSEventTypeScrollWheel;
  NSString *characters = text ?: (charactersAvailable ? (key.characters ?: @"") : @"");
  NSString *unmodified = charactersAvailable
                             ? ([key charactersByApplyingModifiers:0] ?: key.charactersIgnoringModifiers ?: @"")
                             : @"";
  if ([characters lengthOfBytesUsingEncoding:NSUTF8StringEncoding] > 65536 ||
      [unmodified lengthOfBytesUsingEncoding:NSUTF8StringEncoding] > 65536) {
    kind = 7; // Bounded ingress failure; the owner revokes its input epoch.
    characters = unmodified = @"";
  }
  NSPoint point = key ? [self convertPoint:key.locationInWindow fromView:nil] : NSZeroPoint;
  if (key && !self.isFlipped)
    point.y = NSHeight(self.bounds) - point.y;
  NSDictionary *packet = @{
    @"version" : @1,
    @"kind" : @(kind),
    @"epoch" : self.inputSnapshot[@"epoch"],
    @"revision" : self.inputSnapshot[@"revision"],
    @"rangeBase" : @(self.inputRangeBase),
    @"keyCode" : keyboard ? @(key.keyCode) : @(-1),
    @"keyType" : keyboard ? @((int64_t)key.type) : @0,
    @"modifiers" : key ? @((int64_t)key.modifierFlags) : @0,
    @"flags" : @(flags),
    @"text" : characters,
    @"unmodified" : unmodified,
    @"source" : [self inputContext].selectedKeyboardInputSource ?: @"",
    @"command" : self.inputCommand ?: @"",
    @"selectionStart" : selection.location == NSNotFound ? @(-1) : @(selection.location),
    @"selectionLength" : @(selection.length),
    @"replacementStart" : replacement.location == NSNotFound ? @(-1) : @(replacement.location),
    @"replacementLength" : @(replacement.length),
    @"x" : @(point.x),
    @"y" : @(point.y),
    @"button" : key && (kind == 8 || kind == 9) ? @(key.buttonNumber) : @0,
    @"buttons" : key && !keyboard ? @((int64_t)NSEvent.pressedMouseButtons) : @0,
    @"clicks" : key && (kind == 8 || kind == 9) ? @(key.clickCount) : @0,
    @"deltaX" : scroll ? @(key.scrollingDeltaX) : @0.0,
    @"deltaY" : scroll ? @(key.scrollingDeltaY) : @0.0,
    @"phase" : scroll ? @((int64_t)key.phase) : @0,
    @"momentum" : scroll ? @((int64_t)key.momentumPhase) : @0
  };
  NSData *data = [NSJSONSerialization dataWithJSONObject:packet options:0 error:NULL];
  if (!data) {
    [self.control.owner eventOverflow];
    return;
  }
  struct MacEvent event = view_event(self.control, RZ_INPUT);
  event.action = [self.inputSnapshot[@"epoch"] longLongValue];
  event.flags = kind;
  [self.control.owner enqueue:event text:data];
  if (kind == 3 || kind == 4 || kind == 5)
    self.inputMutationSequence = self.control.owner->sequence;
}
- (BOOL)becomeFirstResponder {
  BOOL result = [super becomeFirstResponder];
  if (result)
    [self syncInputContext];
  return result;
}
- (BOOL)resignFirstResponder {
  BOOL result = [super resignFirstResponder];
  if (result && self.inputSnapshot) {
    if (self.inputFocused) {
      self.inputFocused = NO;
      [self emitInput:12
                 text:nil
            selection:NSMakeRange(NSNotFound, 0)
          replacement:NSMakeRange(NSNotFound, 0)
                  key:nil
                flags:NSApp.active ? 2 : 0];
    }
    if (self.inputActive) {
      self.inputActive = NO;
      [self.ownedInputContext deactivate];
    }
  }
  return result;
}
- (BOOL)hasMarkedText {
  return self.inputMarkedRange.length != 0;
}
- (NSRange)markedRange {
  return self.hasMarkedText ? self.inputMarkedRange : NSMakeRange(NSNotFound, 0);
}
- (NSRange)selectedRange {
  if (self.inputTransientText)
    return self.inputSelection;
  return self.inputSnapshot ? input_selection(self.inputSnapshot) : NSMakeRange(NSNotFound, 0);
}
- (void)setMarkedText:(id)value
        selectedRange:(NSRange)selection
     replacementRange:(NSRange)replacement {
  if (!self.inputEnabled)
    return;
  NSRange previous = self.hasMarkedText ? self.markedRange : self.selectedRange;
  self.inputRangeBase = (int64_t)previous.location;
  NSString *text = [value isKindOfClass:NSAttributedString.class] ? [value string] : value;
  NSString *current = [self inputQueryText];
  NSRange replaced = replacement.location == NSNotFound ? previous : replacement;
  NSString *updated = nil;
  if ([text isKindOfClass:NSString.class] && input_range(text, selection) &&
      [text lengthOfBytesUsingEncoding:NSUTF8StringEncoding] <= 65536 &&
      input_range(current, replaced))
    updated = [current stringByReplacingCharactersInRange:replaced withString:text];
  if (!updated ||
      [updated lengthOfBytesUsingEncoding:NSUTF8StringEncoding] > RZ_TEXT_LIMIT + 65536) {
    [self emitInput:7
               text:nil
          selection:NSMakeRange(NSNotFound, 0)
        replacement:NSMakeRange(NSNotFound, 0)
                key:nil
              flags:0];
    return;
  }
  self.inputProduced = YES;
  self.inputPending = NO;
  self.inputTransientText = updated;
  self.inputMarkedRange = NSMakeRange(replaced.location, text.length);
  self.inputSelection = NSMakeRange(replaced.location + selection.location, selection.length);
  [self emitInput:text.length ? 3 : 5
             text:text
        selection:selection
      replacement:replacement
              key:nil
            flags:0];
}
- (void)unmarkText {
  if (!self.hasMarkedText)
    return;
  self.inputRangeBase = (int64_t)self.markedRange.location;
  self.inputProduced = YES;
  self.inputPending = NO;
  [self clearInputMark];
  [self emitInput:5
             text:nil
        selection:NSMakeRange(NSNotFound, 0)
      replacement:NSMakeRange(NSNotFound, 0)
              key:nil
            flags:0];
}
- (void)insertText:(id)value replacementRange:(NSRange)replacement {
  if (!self.inputEnabled)
    return;
  self.inputRangeBase =
      (int64_t)(self.hasMarkedText ? self.markedRange.location : self.selectedRange.location);
  NSString *text = [value isKindOfClass:NSAttributedString.class] ? [value string] : value;
  if (![text isKindOfClass:NSString.class])
    return;
  self.inputProduced = YES;
  NSInteger flags = ((self.hasMarkedText || self.inputPending) ? 4 : 0) |
                    (self.inputKey.type == NSEventTypeKeyDown && self.inputKey.isARepeat ? 1 : 0);
  self.inputPending = NO;
  [self clearInputMark];
  [self emitInput:4
             text:text
        selection:NSMakeRange(NSNotFound, 0)
      replacement:replacement
              key:self.inputKey
            flags:flags];
}
- (void)doCommandBySelector:(SEL)selector {
  if (!self.inputEnabled)
    return;
  self.inputPending = NO;
  self.inputCommand = NSStringFromSelector(selector);
  if (!self.inputKey) {
    [self emitInput:6
               text:nil
          selection:NSMakeRange(NSNotFound, 0)
        replacement:NSMakeRange(NSNotFound, 0)
                key:nil
              flags:0];
    self.inputCommand = nil;
  }
}
- (NSArray<NSAttributedStringKey> *)validAttributesForMarkedText {
  return @[];
}
- (NSString *)inputQueryText {
  return self.inputTransientText ?: (self.inputSnapshot[@"text"] ?: @"");
}
- (NSAttributedString *)attributedSubstringForProposedRange:(NSRange)range
                                                actualRange:(NSRangePointer)actual {
  NSString *text = [self inputQueryText];
  if (!input_range(text, range)) {
    if (actual)
      *actual = NSMakeRange(NSNotFound, 0);
    return nil;
  }
  NSRange adjusted = [text rangeOfComposedCharacterSequencesForRange:range];
  if (actual)
    *actual = adjusted;
  return [[NSAttributedString alloc] initWithString:[text substringWithRange:adjusted]];
}
- (NSRect)firstRectForCharacterRange:(NSRange)range actualRange:(NSRangePointer)actual {
  return input_character_rect(self, range, YES, actual);
}
- (NSUInteger)characterIndexForPoint:(NSPoint)point {
  if (!self.window || !self.inputSnapshot)
    return NSNotFound;
  point = [self convertPoint:[self.window convertPointFromScreen:point] fromView:nil];
  NS_VALID_UNTIL_END_OF_SCOPE NSData *data = self.inputSpans;
  const struct RZInputSpan *spans = data.bytes;
  NSUInteger count = data.length / sizeof(*spans);
  for (NSUInteger index = 0; index < count; ++index)
    if (NSPointInRect(point, input_local_rect(self, spans[index].rect)))
      return spans[index].range.location;
  return NSNotFound;
}
- (BOOL)drawsVerticallyForCharacterAtIndex:(NSUInteger)index {
  (void)index;
  return NO;
}
- (BOOL)isAccessibilityElement {
  return self.inputSnapshot ? YES : [super isAccessibilityElement];
}
- (NSString *)accessibilityRole {
  return self.inputSnapshot ? NSAccessibilityTextAreaRole : [super accessibilityRole];
}
- (id)accessibilityValue {
  return self.inputSnapshot ? self.inputSnapshot[@"text"] : [super accessibilityValue];
}
- (BOOL)isAccessibilityFocused {
  return NSApp.active && self.window.isVisible && self.window.isKeyWindow &&
         self.window.firstResponder == self && !self.hiddenOrHasHiddenAncestor;
}
- (void)setAccessibilityFocused:(BOOL)focused {
  if (focused)
    [self.window makeFirstResponder:self];
}
- (NSInteger)accessibilityNumberOfCharacters {
  return (NSInteger)[self.inputSnapshot[@"text"] length];
}
- (NSRange)accessibilityVisibleCharacterRange {
  NSData *data = self.inputSpans;
  const struct RZInputSpan *spans = data.bytes;
  NSUInteger count = data.length / sizeof(*spans);
  return count ? NSUnionRange(spans[0].range, spans[count - 1].range) : NSMakeRange(0, 0);
}
- (NSRange)accessibilitySelectedTextRange {
  return input_pair(self.inputSnapshot, @"selected");
}
- (NSArray<NSValue *> *)accessibilitySelectedTextRanges {
  return @[ [NSValue valueWithRange:self.accessibilitySelectedTextRange] ];
}
- (NSString *)accessibilitySelectedText {
  NSString *text = self.inputSnapshot[@"text"] ?: @"";
  NSRange range = self.accessibilitySelectedTextRange;
  return input_range(text, range) ? [text substringWithRange:range] : @"";
}
- (void)setAccessibilitySelectedTextRange:(NSRange)range {
  if (input_range(self.inputSnapshot[@"text"] ?: @"", range))
    [self emitInput:13
               text:nil
          selection:range
        replacement:NSMakeRange(NSNotFound, 0)
                key:nil
              flags:0];
}
- (NSString *)accessibilityStringForRange:(NSRange)range {
  NSString *text = self.inputSnapshot[@"text"] ?: @"";
  return input_range(text, range) ? [text substringWithRange:range] : nil;
}
- (NSAttributedString *)accessibilityAttributedStringForRange:(NSRange)range {
  NSString *text = [self accessibilityStringForRange:range];
  return text ? [[NSAttributedString alloc] initWithString:text] : nil;
}
- (NSRect)accessibilityFrameForRange:(NSRange)range {
  return input_character_rect(self, range, NO, NULL);
}
- (NSRange)accessibilityRangeForPosition:(NSPoint)point {
  NSUInteger index = [self characterIndexForPoint:point];
  if (index == NSNotFound)
    return NSMakeRange(NSNotFound, 0);
  return [self accessibilityRangeForIndex:(NSInteger)index];
}
- (NSRange)accessibilityRangeForIndex:(NSInteger)index {
  struct RZInputSpan span = input_index_span(self.inputSpans, index);
  if (span.range.location != NSNotFound)
    return span.range;
  NSString *text = self.inputSnapshot[@"text"] ?: @"";
  return index >= 0 && (NSUInteger)index < text.length
             ? [text rangeOfComposedCharacterSequenceAtIndex:(NSUInteger)index]
             : NSMakeRange(NSNotFound, 0);
}
- (NSInteger)accessibilityLineForIndex:(NSInteger)index {
  return input_index_span(self.inputSpans, index).line;
}
- (NSRange)accessibilityRangeForLine:(NSInteger)line {
  NSRange range = NSMakeRange(NSNotFound, 0);
  NSData *data = self.inputSpans;
  const struct RZInputSpan *spans = data.bytes;
  NSUInteger count = data.length / sizeof(*spans);
  for (NSUInteger index = 0; index < count; ++index) {
    if (spans[index].line > line)
      break;
    if (spans[index].line == line) {
      NSRange next = spans[index].range;
      range = range.location == NSNotFound ? next : NSUnionRange(range, next);
    }
  }
  return range;
}
- (NSInteger)accessibilityInsertionPointLineNumber {
  NSRange input = input_selection(self.inputSnapshot);
  return [self accessibilityLineForIndex:(NSInteger)NSMaxRange(input)];
}
- (BOOL)acceptsFirstResponder {
  return YES;
}
- (void)resetCursorRects {
  [super resetCursorRects];
  if (self.explicitCursor)
    [self addCursorRect:self.bounds cursor:self.explicitCursor];
}
- (void)setFrameSize:(NSSize)size {
  NSSize previous = self.frame.size;
  [super setFrameSize:size];
  if (!NSEqualSizes(previous, self.frame.size))
    resized(self.control);
}
- (void)viewDidMoveToWindow {
  [super viewDidMoveToWindow];
  if (self.inputSnapshot)
    self.window.acceptsMouseMovedEvents = YES;
  [self syncInputContext];
  resized(self.control);
}
- (void)updateTrackingAreas {
  [super updateTrackingAreas];
  if (self.inputTracking)
    [self removeTrackingArea:self.inputTracking];
  self.inputTracking = nil;
  if (self.inputSnapshot) {
    self.inputTracking = [[NSTrackingArea alloc]
        initWithRect:NSZeroRect
             options:NSTrackingMouseMoved | NSTrackingActiveInKeyWindow | NSTrackingInVisibleRect
               owner:self
            userInfo:nil];
    [self addTrackingArea:self.inputTracking];
  }
}
- (void)viewDidChangeBackingProperties {
  [super viewDidChangeBackingProperties];
  resized(self.control);
}
- (void)setHidden:(BOOL)hidden {
  BOOL changed = self.hidden != hidden;
  [super setHidden:hidden];
  [self syncInputContext];
  if (changed)
    for (RZMacHandle *handle in handles.allValues)
      if (handle.kind == RZ_FRAME_CLOCK)
        refresh_frame((RZMacFrameClock *)handle, YES);
}
- (void)drawRect:(NSRect)rect {
  if (self.control.device) {
    if (self.control.scopeWindow.previewingLiveResize)
      return;
    [self.control.owner enqueue:view_event(self.control, RZ_DRAW)];
    refresh_frame(self.control.clock, YES);
  } else
    [super drawRect:rect];
}
- (void)keyDown:(NSEvent *)event {
  if (self.inputSnapshot) {
    if (!self.inputEnabled || !self.isAccessibilityFocused)
      return;
    self.inputKey = event;
    self.inputCommand = nil;
    self.inputProduced = NO;
    BOOL raw =
        !self.hasMarkedText && !self.inputPending &&
        ([self.inputSnapshot[@"raw"] boolValue] ||
         (event.modifierFlags & [self.inputSnapshot[@"rawModifiers"] unsignedLongLongValue]) ||
         [self.inputSnapshot[@"rawCodes"] containsObject:@(event.keyCode)]);
    BOOL handled = raw ? NO : [[self inputContext] handleEvent:event];
    self.inputPending = handled && !self.inputProduced && !self.inputCommand;
    NSInteger flags = (event.isARepeat ? 1 : 0) |
                      ((!self.inputCommand && (self.inputProduced || handled)) ? 2 : 0);
    [self emitInput:1
               text:nil
          selection:NSMakeRange(NSNotFound, 0)
        replacement:NSMakeRange(NSNotFound, 0)
                key:event
              flags:flags];
    self.inputKey = nil;
    self.inputCommand = nil;
    return;
  }
  input(self.control, event, RZ_KEY_DOWN);
}
- (void)keyUp:(NSEvent *)event {
  if (self.inputSnapshot) {
    if (self.inputEnabled && self.isAccessibilityFocused) {
      [self emitInput:2
                 text:nil
            selection:NSMakeRange(NSNotFound, 0)
          replacement:NSMakeRange(NSNotFound, 0)
                  key:event
                flags:(self.hasMarkedText || self.inputPending) ? 2 : 0];
    }
    return;
  }
  input(self.control, event, RZ_KEY_UP);
}
- (void)flagsChanged:(NSEvent *)event {
  if (self.inputEnabled && self.isAccessibilityFocused) {
    [self emitInput:14
               text:nil
          selection:NSMakeRange(NSNotFound, 0)
        replacement:NSMakeRange(NSNotFound, 0)
                key:event
              flags:(self.hasMarkedText || self.inputPending) ? 2 : 0];
  } else
    [super flagsChanged:event];
}
- (void)mouseDown:(NSEvent *)event {
  [self.window makeFirstResponder:self];
  if (self.inputSnapshot) {
    [self emitInput:8
               text:nil
          selection:NSMakeRange(NSNotFound, 0)
        replacement:NSMakeRange(NSNotFound, 0)
                key:event
              flags:0];
    return;
  }
  input(self.control, event, RZ_MOUSE_DOWN);
}
- (void)mouseUp:(NSEvent *)event {
  if (self.inputSnapshot) {
    [self emitInput:9
               text:nil
          selection:NSMakeRange(NSNotFound, 0)
        replacement:NSMakeRange(NSNotFound, 0)
                key:event
              flags:0];
    return;
  }
  input(self.control, event, RZ_MOUSE_UP);
}
- (void)mouseMoved:(NSEvent *)event {
  if (self.inputSnapshot) {
    [self emitInput:10
               text:nil
          selection:NSMakeRange(NSNotFound, 0)
        replacement:NSMakeRange(NSNotFound, 0)
                key:event
              flags:0];
    return;
  }
  input(self.control, event, RZ_MOUSE_MOVED);
}
- (void)scrollWheel:(NSEvent *)input_event {
  if (self.inputSnapshot) {
    [self emitInput:11
               text:nil
          selection:NSMakeRange(NSNotFound, 0)
        replacement:NSMakeRange(NSNotFound, 0)
                key:input_event
              flags:input_event.hasPreciseScrollingDeltas ? 1 : 0];
    return;
  }
  struct MacEvent event = view_event(self.control, RZ_SCROLL);
  event.deltaX = input_event.scrollingDeltaX;
  event.deltaY = input_event.scrollingDeltaY;
  event.flags = input_event.hasPreciseScrollingDeltas ? 1 : 0;
  [self.control.owner enqueue:event];
}
- (void)mouseDragged:(NSEvent *)event {
  [self mouseMoved:event];
}
- (void)rightMouseDown:(NSEvent *)event {
  [self mouseDown:event];
}
- (void)rightMouseUp:(NSEvent *)event {
  [self mouseUp:event];
}
- (void)rightMouseDragged:(NSEvent *)event {
  [self mouseMoved:event];
}
- (void)otherMouseDown:(NSEvent *)event {
  [self mouseDown:event];
}
- (void)otherMouseUp:(NSEvent *)event {
  [self mouseUp:event];
}
- (void)otherMouseDragged:(NSEvent *)event {
  [self mouseMoved:event];
}
@end

static void complete_event_wait(RZMacSession *session) {
  if (session.eventWaitToken && !rinzu_native_completion_is_done(&session->eventCompletion.base))
    rinzu_native_completion_v2_publish(&session->eventCompletion);
}
static BOOL event_live(struct MacEvent event) {
  return (!event.viewId || lookup((void *)(uintptr_t)event.viewId, RZ_VIEW)) &&
         (!event.windowId || lookup((void *)(uintptr_t)event.windowId, RZ_WINDOW));
}
static void event_wait_observer(CFRunLoopObserverRef observer, CFRunLoopActivity activity,
                                void *raw) {
  (void)observer;
  (void)activity;
  RZMacSession *session = (__bridge RZMacSession *)raw;
  if (session.eventWaitToken &&
      atomic_load_explicit(&session->eventCompletion.base.cancelled, memory_order_acquire))
    complete_event_wait(session);
  for (RZMacHandle *handle in handles.allValues)
    if (handle.kind == RZ_WINDOW && handle.owner == session) {
      RZMacSheet *sheet = ((RZMacWindow *)handle).sheet;
      if (sheet && (sheet.cancelRequested ||
                    atomic_load_explicit(&sheet->completion.base.cancelled, memory_order_acquire)))
        cancel_sheet(sheet);
    }
  for (RZMacHandle *handle in handles.allValues)
    if (handle.kind == RZ_FRAME_CLOCK && handle.owner == session) {
      RZMacFrameClock *clock = (RZMacFrameClock *)handle;
      if (clock.token &&
          atomic_load_explicit(&clock->completion.base.cancelled, memory_order_acquire))
        rinzu_macos_frame_cancel(reference(clock), clock.token);
      else
        // Observe visibility on existing RunLoop turns; this creates no wakeups.
        refresh_frame(clock, NO);
    }
  stop_after_sheets(session);
}
// Capture application activation even when an attached sheet already owns
// the first responder. A later reactivation cannot erase the loss event.
static void application_input_focus(RZMacSession *session, BOOL active) {
  if (session.closed || session.stopping)
    return;
  for (RZMacHandle *handle in handles.allValues) {
    if (handle.closed || handle.kind != RZ_VIEW || handle.owner != session)
      continue;
    NSView *native = ((RZMacView *)handle).view;
    if (![native isKindOfClass:RZMacNativeView.class])
      continue;
    RZMacNativeView *view = (RZMacNativeView *)native;
    if (!view.inputSnapshot)
      continue;
    BOOL focused = active && view.isAccessibilityFocused;
    view.inputFocused = focused;
    [view emitInput:12
               text:nil
          selection:NSMakeRange(NSNotFound, 0)
        replacement:NSMakeRange(NSNotFound, 0)
                key:nil
              flags:(focused ? 1 : 0) | (active ? 2 : 0)];
    BOOL contextActive = focused && view.inputEnabled;
    if (view.inputActive != contextActive) {
      view.inputActive = contextActive;
      if (contextActive)
        [[view inputContext] activate];
      else
        [view.ownedInputContext deactivate];
    }
  }
}

@implementation RZMacSession
- (void)applicationDidBecomeActive:(NSNotification *)notification {
  (void)notification;
  application_input_focus(self, YES);
}
- (void)applicationDidResignActive:(NSNotification *)notification {
  (void)notification;
  application_input_focus(self, NO);
}
- (void)clearEvents {
  [self.payloads removeAllObjects];
  self.payloadBytes = (int64_t)self.selectedText.length;
  head = count = 0;
}
- (void)enqueue:(struct MacEvent)event {
  [self enqueue:event text:nil];
}
- (void)enqueue:(struct MacEvent)event text:(NSData *)text {
  if ((!handler && !self.streaming) || self.stopping)
    return;
  if (text.length > RZ_TEXT_LIMIT) {
    [self eventOverflow];
    return;
  }
  struct MacEvent *last = count ? &events[(head + count - 1) % RZ_EVENT_LIMIT] : NULL;
  // A text replacement can notify selection before its edit. Preserve the edit
  // and its resulting selection together. Keep the selection if the edit cannot enter.
  struct MacEvent *selection = last && event.kind == RZ_TEXT_CHANGED &&
                                       last->kind == RZ_SELECTION_CHANGED &&
                                       last->viewId == event.viewId
                                   ? last
                                   : NULL;
  if (selection)
    last = count > 1 ? &events[(head + count - 2) % RZ_EVENT_LIMIT] : NULL;
  BOOL replaceable =
      event.kind == RZ_DRAW || event.kind == RZ_RESIZED || event.kind == RZ_MOUSE_MOVED ||
      event.kind == RZ_TEXT_CHANGED || event.kind == RZ_SELECTION_CHANGED ||
      event.kind == RZ_TASK_FINISHED || event.kind == RZ_WINDOW_STATE || event.kind == RZ_SCROLL ||
      event.kind == RZ_WINDOW_PLACEMENT || event.kind == RZ_WINDOW_TABS ||
      event.kind == RZ_DIVIDER || event.kind == RZ_REOPEN || event.kind == RZ_ENVIRONMENT ||
      (event.kind == RZ_DATA && event.flags == 1) || (event.kind == RZ_INPUT && event.flags == 10);
  BOOL replace = last && replaceable && last->kind == event.kind && last->viewId == event.viewId &&
                 last->windowId == event.windowId && last->flags == event.flags &&
                 (event.kind != RZ_INPUT || last->action == event.action);
  if (replace && event.kind == RZ_SCROLL) {
    event.deltaX += last->deltaX;
    event.deltaY += last->deltaY;
  }
  int64_t previous = replace ? (int64_t)self.payloads[@(last->sequence)].length : 0;
  if (selection)
    previous += (int64_t)self.payloads[@(selection->sequence)].length;
  unsigned limit = self.recoverEventOverflow ? RZ_EVENT_LIMIT - 1 : RZ_EVENT_LIMIT;
  if ((!replace && count - (selection != NULL) >= limit) || sequence == INT64_MAX ||
      self.payloadBytes - previous + (int64_t)text.length > RZ_EVENT_BYTES_LIMIT) {
    [self eventOverflow];
    return;
  }
  // A coalesced payload is still newer input. Snapshot barriers must distinguish
  // it from the previous contents of the same queue slot.
  event.sequence = ++sequence;
  if (selection) {
    [self.payloads removeObjectForKey:@(selection->sequence)];
    --count;
  }
  if (replace) {
    [self.payloads removeObjectForKey:@(last->sequence)];
    *last = event;
  } else {
    events[(head + count++) % RZ_EVENT_LIMIT] = event;
  }
  if (text)
    self.payloads[@(event.sequence)] = [text copy];
  self.payloadBytes += (int64_t)text.length - previous;
  [self deliverEvents];
}
- (void)eventOverflow {
  if ((!handler && !self.streaming) || self.stopping)
    return;
  if (!self.recoverEventOverflow || sequence == INT64_MAX) {
    self.overflow = YES;
    rinzu_macos_stop(reference(self));
    return;
  }
  struct MacEvent *last = count ? &events[(head + count - 1) % RZ_EVENT_LIMIT] : NULL;
  if (last && last->kind == RZ_EVENT_OVERFLOW) {
    ++last->action;
    last->sequence = ++sequence;
  } else {
    // Normal admissions reserve one slot for a notice at the position of the loss.
    events[(head + count++) % RZ_EVENT_LIMIT] =
        (struct MacEvent){.kind = RZ_EVENT_OVERFLOW, .sequence = ++sequence, .action = 1};
  }
  [self deliverEvents];
}
- (void)deliverEvents {
  if (self.streaming) {
    complete_event_wait(self);
  } else if (!self.scheduled) {
    self.scheduled = YES;
    [self performSelector:@selector(drain) withObject:nil afterDelay:0];
  }
}
- (void)drain {
  self.scheduled = NO;
  if (!handler || self.stopping || self.delivering)
    return;
  if (!NSApp.running) {
    self.scheduled = YES;
    [self performSelector:@selector(drain) withObject:nil afterDelay:0.001];
    return;
  }
  self.delivering = YES;
  @try {
    unsigned budget = 64;
    while (handler && !self.stopping && count && budget--) {
      struct MacEvent event = events[head];
      head = (head + 1) % RZ_EVENT_LIMIT;
      --count;
      self.payloadBytes -= (int64_t)self.payloads[@(event.sequence)].length;
      [self.payloads removeObjectForKey:@(event.sequence)];
      if (event_live(event))
        handler(handlerContext, &event);
    }
  } @finally {
    self.delivering = NO;
  }
  if (count && handler && !self.stopping && !self.scheduled) {
    self.scheduled = YES;
    [self performSelector:@selector(drain) withObject:nil afterDelay:0];
  }
}
- (void)started {
  if ((!handler && !self.streaming) || self.stopping)
    return;
  if (!NSApp.running) {
    [self performSelector:@selector(started) withObject:nil afterDelay:0.001];
    return;
  }
  [self enqueue:(struct MacEvent){.kind = RZ_STARTED}];
  // A new app can receive its first show request before AppKit finishes launching.
  // Fulfil that request once the OS loop is running, without repeatedly stealing focus.
  if (self.activeWindow.activateOnShow && self.activeWindow.window.visible &&
      !self.activeWindow.window.miniaturized) {
    [self.activeWindow.window makeKeyAndOrderFront:nil];
    [NSApp activateIgnoringOtherApps:YES];
  }
  for (RZMacHandle *handle in handles.allValues)
    if (handle.kind == RZ_WINDOW && handle.owner == self) {
      ((RZMacWindow *)handle).stateKnown = NO;
      window_state((RZMacWindow *)handle);
    }
}
- (BOOL)applicationShouldHandleReopen:(NSApplication *)sender hasVisibleWindows:(BOOL)visible {
  (void)sender;
  if (!self.sharedMenu)
    return YES;
  [self enqueue:(struct MacEvent){.kind = RZ_REOPEN, .flags = visible ? 1 : 0}];
  return NO;
}
- (NSApplicationTerminateReply)applicationShouldTerminate:(NSApplication *)sender {
  (void)sender;
  [self enqueue:(struct MacEvent){.kind = RZ_QUIT_REQUESTED}];
  return NSTerminateCancel;
}
@end
static void refresh_menu(RZMacSession *session) {
  if (!session.running)
    return;
  NSApp.mainMenu = session.activeWindow.menu.menu ?: session.sharedMenu.menu ?: session.fallbackMenu;
}
@implementation RZMacWindow
- (BOOL)windowShouldClose:(NSWindow *)sender {
  (void)sender;
  [self.owner enqueue:(struct MacEvent){.kind = RZ_CLOSE_REQUESTED, .windowId = self.identity}];
  return NO;
}
- (void)windowWillStartLiveResize:(NSNotification *)notification {
  (void)notification;
  self.previewingLiveResize = self.liveResizePreview;
  if (self.previewingLiveResize)
    for (RZMacHandle *handle in handles.allValues)
      if (handle.kind == RZ_VIEW) {
        RZMacView *view = (RZMacView *)handle;
        if (view.scopeWindow == self && view.resizeRight)
          view.holdingResizeContents = YES;
      }
}
- (void)windowDidEndLiveResize:(NSNotification *)notification {
  (void)notification;
  if (!self.previewingLiveResize)
    return;
  self.previewingLiveResize = NO;
  // AppKit has laid out the views. Publish their final Metal extents together.
  resized(self.content);
  for (RZMacHandle *handle in handles.allValues)
    if (handle.kind == RZ_VIEW) {
      RZMacView *view = (RZMacView *)handle;
      if (view.scopeWindow == self && view.device)
        resized(view);
    }
  window_placement(self);
  window_state(self);
}
- (void)windowDidResize:(NSNotification *)notification {
  (void)notification;
  resized(self.content);
  window_placement(self);
  window_state(self);
}
- (void)windowDidMove:(NSNotification *)notification {
  (void)notification;
  window_placement(self);
  window_tab_state(self);
}
- (void)windowDidChangeScreen:(NSNotification *)notification {
  (void)notification;
  window_placement(self);
}
- (void)windowDidChangeOcclusionState:(NSNotification *)notification {
  (void)notification;
  window_state(self);
}
- (void)windowDidBecomeKey:(NSNotification *)notification {
  (void)notification;
  self.owner.activeWindow = self;
  refresh_menu(self.owner);
  for (NSWindow *member in self.window.tabGroup.windows) {
    RZMacWindow *control = window_control(member);
    window_tab_state(control);
    window_state(control);
  }
  window_tab_state(self);
  window_state(self);
}
- (void)windowDidResignKey:(NSNotification *)notification {
  (void)notification;
  window_state(self);
}
- (void)windowDidBecomeMain:(NSNotification *)notification {
  (void)notification;
  window_state(self);
}
- (void)windowDidResignMain:(NSNotification *)notification {
  (void)notification;
  window_state(self);
}
- (void)windowDidMiniaturize:(NSNotification *)notification {
  (void)notification;
  window_state(self);
}
- (void)windowDidDeminiaturize:(NSNotification *)notification {
  (void)notification;
  window_state(self);
}
- (void)windowWillEnterFullScreen:(NSNotification *)notification {
  (void)notification;
  self.inFullScreenTransition = YES;
}
- (void)windowWillExitFullScreen:(NSNotification *)notification {
  (void)notification;
  self.inFullScreenTransition = YES;
}
- (void)finishFullScreenTransition {
  self.inFullScreenTransition = NO;
  self.placementKnown = NO;
  window_placement(self);
  window_state(self);
}
- (void)windowDidEnterFullScreen:(NSNotification *)notification {
  (void)notification;
  [self finishFullScreenTransition];
}
- (void)windowDidExitFullScreen:(NSNotification *)notification {
  (void)notification;
  [self finishFullScreenTransition];
}
- (void)windowDidFailToEnterFullScreen:(NSWindow *)window {
  (void)window;
  [self finishFullScreenTransition];
}
- (void)windowDidFailToExitFullScreen:(NSWindow *)window {
  (void)window;
  [self finishFullScreenTransition];
}
- (id)windowWillReturnFieldEditor:(NSWindow *)sender toObject:(id)client {
  (void)sender;
  for (RZMacHandle *handle in handles.allValues)
    if (handle.kind == RZ_VIEW && ((RZMacView *)handle).view == client)
      return ((RZMacView *)handle).fieldEditor;
  return nil;
}
@end

static int64_t open_session(int64_t scopeToken) {
  @autoreleasepool {
    @try {
      if (![NSThread isMainThread])
        return missing();
      if (rinzu_macos_has_owner_session())
        return fail(RZ_BUSY, @"a Session is already open");
      RZMacSession *session = [RZMacSession new];
      session.scopeToken = scopeToken;
      session.payloads = [NSMutableDictionary new];
      NSBundle *bundle = [NSBundle mainBundle];
      if ([[bundle objectForInfoDictionaryKey:@"RinzuResourceDirectory"] isEqual:@"app"] &&
          [[bundle objectForInfoDictionaryKey:@"CFBundlePackageType"] isEqual:@"APPL"]) {
        NSString *root =
            [bundle.resourceURL URLByAppendingPathComponent:@"app" isDirectory:YES].path;
        session.resourceRootData = [root dataUsingEncoding:NSUTF8StringEncoding];
        if (!session.resourceRootData)
          _Exit(70);
        session->resourceRootSnapshot =
            (rinzu_native_byte_array_t){.data = (uint8_t *)session.resourceRootData.bytes,
                                        .length = session.resourceRootData.length};
      }
      if (!session.payloads)
        _Exit(70);
      rinzu_native_completion_v2_init(&session->runCompletion);
      rinzu_native_completion_v2_publish(&session->runCompletion);
      int64_t identity = publish(session, RZ_SESSION, nil);
      session.owner = session;
      return identity;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
int64_t rinzu_macos_open(void) {
  return open_session(0);
}
int64_t rinzu_macos_open_scoped(int64_t token) {
  if (![NSThread isMainThread])
    return missing();
  if (token <= 0 || token > next_waiter)
    return fail(RZ_ARGUMENT, @"invalid Session scope identity");
  return open_session(token);
}
int64_t rinzu_macos_session_scope_id(int64_t token) {
  @autoreleasepool {
    RZMacSession *session = (RZMacSession *)lookup(rinzu_macos_owner_session(), RZ_SESSION);
    return token > 0 && session.scopeToken == token ? session.identity : 0;
  }
}
int64_t rinzu_macos_document_id(void) {
  int64_t previous = atomic_fetch_add_explicit(&next_document_id, 1, memory_order_relaxed);
  if (previous == INT64_MAX)
    _Exit(70);
  return previous + 1;
}
void *rinzu_macos_session(int64_t identity) {
  @autoreleasepool {
    return by_id(identity, RZ_SESSION);
  }
}
_Bool rinzu_macos_has_owner_session(void) {
  @autoreleasepool {
    return rinzu_macos_owner_session() != NULL;
  }
}
void *rinzu_macos_owner_session(void) {
  @autoreleasepool {
    if (![NSThread isMainThread])
      return NULL;
    for (RZMacHandle *handle in handles.allValues)
      if (handle.kind == RZ_SESSION && !handle.closed)
        return reference(handle);
    return NULL;
  }
}
const rinzu_native_byte_array_t *rinzu_macos_diagnostic(void) {
  @autoreleasepool {
    if (![NSThread isMainThread])
      return NULL;
    diagnostic_snapshot.data = (uint8_t *)diagnostic_data.bytes;
    diagnostic_snapshot.length = diagnostic_data.length;
    return &diagnostic_snapshot;
  }
}
int64_t rinzu_macos_resource_root_size(void *raw) {
  @autoreleasepool {
    RZMacSession *session = (RZMacSession *)lookup(raw, RZ_SESSION);
    return session ? (int64_t)session.resourceRootData.length : missing();
  }
}
const rinzu_native_byte_array_t *rinzu_macos_resource_root_bytes(void *raw) {
  @autoreleasepool {
    RZMacSession *session = (RZMacSession *)lookup(raw, RZ_SESSION);
    return session ? &session->resourceRootSnapshot : NULL;
  }
}
int32_t rinzu_macos_resource_relative(const uint8_t *bytes, size_t length) {
  @autoreleasepool {
    if (!length || length > 4096 || !bytes || bytes[0] == '/' || memchr(bytes, 0, length) ||
        !text(bytes, length))
      return fail(RZ_ARGUMENT, @"resource path must be normalized and relative");
    size_t start = 0;
    for (size_t i = 0; i <= length; ++i) {
      if (i < length && bytes[i] != '/')
        continue;
      size_t size = i - start;
      if (!size || (size == 1 && bytes[start] == '.') ||
          (size == 2 && bytes[start] == '.' && bytes[start + 1] == '.'))
        return fail(RZ_ARGUMENT, @"resource path cannot contain empty, dot or parent components");
      start = i + 1;
    }
    return 0;
  }
}
int32_t rinzu_macos_statistics(struct MacStatistics *output) {
  @autoreleasepool {
    if (![NSThread isMainThread])
      return missing();
    if (!output)
      return fail(RZ_ARGUMENT, @"missing statistics output");
    *output = (struct MacStatistics){0};
    output->retainedControls = (int64_t)handles.count;
    for (RZMacHandle *handle in handles.allValues) {
      if (handle.closed)
        continue;
      switch (handle.kind) {
      case RZ_SESSION:
        ++output->sessions;
        output->queuedEvents += ((RZMacSession *)handle)->count;
        output->eventPayloadBytes += ((RZMacSession *)handle).payloadBytes;
        output->snapshotBytes += (int64_t)(((RZMacSession *)handle).clipboardData.length +
                                           ((RZMacSession *)handle).fontCatalogData.length);
        break;
      case RZ_WINDOW:
        ++output->windows;
        if (((RZMacWindow *)handle).sheet) {
          ++output->sheets;
          output->sheetBytes += (int64_t)((RZMacWindow *)handle).sheet.path.length;
        }
        break;
      case RZ_MENU:
        break;
      case RZ_VIEW:
        ++output->views;
        output->snapshotBytes += (int64_t)((RZMacView *)handle).snapshotData.length;
        if ([((RZMacView *)handle).view isKindOfClass:RZMacNativeView.class]) {
          RZMacNativeView *view = (RZMacNativeView *)((RZMacView *)handle).view;
          output->snapshotBytes +=
              (int64_t)(view.inputData.length +
                        [view.inputTransientText lengthOfBytesUsingEncoding:NSUTF8StringEncoding]);
        }
        if (((RZMacView *)handle).dataController) {
          RZMacDataController *data = ((RZMacView *)handle).dataController;
          output->dataRows += (int64_t)(data.model.rows.count + data.pending.rows.count);
          output->dataBytes += data.model.bytes + data.pending.bytes + data.columnBytes;
          output->dataUpdates += data.token != 0;
        }
        break;
      case RZ_DEVICE:
        ++output->devices;
        break;
      case RZ_BUFFER:
        ++output->buffers;
        output->bufferBytes += (int64_t)((RZMacBuffer *)handle).length;
        break;
      case RZ_TEXTURE: {
        RZMacTexture *texture = (RZMacTexture *)handle;
        ++output->textures;
        output->textureBytes +=
            (int64_t)(texture.texture.width * texture.texture.height * pixel_bytes(texture.format));
        output->snapshotBytes += (int64_t)texture.readback.length;
        break;
      }
      case RZ_SAMPLER:
        ++output->samplers;
        break;
      case RZ_FONT:
        ++output->fonts;
        output->snapshotBytes += (int64_t)((RZMacFont *)handle).infoData.length;
        break;
      case RZ_TEXT:
        ++output->textLayouts;
        output->textBytes +=
            ((RZMacText *)handle).bytes + (int64_t)((RZMacText *)handle).glyphData.length;
        output->snapshotBytes += (int64_t)((RZMacText *)handle).shapeData.length;
        break;
      case RZ_FRAME_CLOCK: {
        RZMacFrameClock *clock = (RZMacFrameClock *)handle;
        ++output->frameClocks;
        BOOL active = clock.timer.valid;
        if (@available(macOS 14.0, *))
          active = active || (clock.displayLink && !clock.displayLink.paused);
        output->frameTimers += active;
        output->frameWaiters += clock.token != 0;
        break;
      }
      case RZ_LIBRARY:
        ++output->libraries;
        break;
      case RZ_COMPUTE:
      case RZ_RENDER:
        ++output->pipelines;
        break;
      case RZ_COMMAND:
        ++output->commands;
        break;
      default:
        _Exit(86);
      }
    }
    return 0;
  }
}

static BOOL descendant(RZMacView *view, RZMacView *root) {
  for (RZMacView *cursor = view; cursor; cursor = cursor.parent)
    if (cursor == root)
      return YES;
  return NO;
}
static BOOL view_busy(RZMacView *root) {
  if (root.leases)
    return YES;
  if (root.view.subviews.count == 0)
    return NO;
  for (RZMacHandle *handle in handles.allValues)
    if (!handle.closed && handle.kind == RZ_VIEW && handle.leases &&
        descendant((RZMacView *)handle, root))
      return YES;
  return NO;
}
static void close_menu(RZMacMenu *root) {
  if (!root || root.closed)
    return;
  for (RZMacHandle *handle in handles.allValues)
    if (handle.kind == RZ_MENU && ((RZMacMenu *)handle).parent == root)
      close_menu((RZMacMenu *)handle);
  for (NSMenuItem *item in root.menu.itemArray)
    item.target = nil;
  if (root.scopeWindow.menu == root)
    root.scopeWindow.menu = nil;
  if (root.owner.sharedMenu == root)
    root.owner.sharedMenu = nil;
  refresh_menu(root.owner);
  if (root.parent)
    for (NSMenuItem *item in root.parent.menu.itemArray)
      if (item.submenu == root.menu)
        [root.parent.menu removeItem:item];
  [root.menu removeAllItems];
  root.menu = nil;
  root.parent = nil;
  root.scopeWindow = nil;
  retire(root);
}
static void close_view(RZMacView *root) {
  if (!root || root.closed)
    return;
  RZMacWindow *window = view_window(root);
  if (window.textKeyView == root)
    window.textKeyView = nil;
  root.textKeys = nil;
  stop_frame(root.clock);
  root.clock.view = nil;
  root.clock = nil;
  if ([root.view isKindOfClass:RZMacNativeView.class])
    [(RZMacNativeView *)root.view detachInput];
  if (root.dataController) {
    RZMacDataController *data = root.dataController;
    data.table.delegate = nil;
    data.table.dataSource = nil;
    data.table.target = nil;
    data.model = nil;
    data.pending = nil;
    data.token = 0;
    data.view = nil;
    root.dataController = nil;
  }
  [[NSNotificationCenter defaultCenter] removeObserver:root];
  for (RZMacHandle *handle in handles.allValues)
    if (!handle.closed && handle.kind == RZ_VIEW && ((RZMacView *)handle).parent == root)
      close_view((RZMacView *)handle);
  if ([root.view respondsToSelector:@selector(setControl:)])
    ((RZMacNativeView *)root.view).control = nil;
  if ([root.view isKindOfClass:[NSTextView class]])
    ((NSTextView *)root.view).delegate = nil;
  if ([root.view isKindOfClass:[NSTextField class]])
    ((NSTextField *)root.view).delegate = nil;
  if ([root.view isKindOfClass:[NSControl class]])
    ((NSControl *)root.view).target = nil;
  if (root.fieldEditor) {
    root.fieldEditor.delegate = nil;
    [(id)root.fieldEditor setControl:nil];
    root.fieldEditor = nil;
  }
  [root.view removeFromSuperview];
  root.snapshotData = nil;
  root.view = nil;
  root.device = nil;
  root.parent = nil;
  root.rootWindow = nil;
  root.scopeWindow = nil;
  retire(root);
}
int32_t rinzu_macos_close(void *raw) {
  @autoreleasepool {
    @try {
      RZMacSession *session = (RZMacSession *)lookup(raw, RZ_SESSION);
      if (!session)
        return missing();
      if (session.running || session.eventWaitToken || session.runWaitToken ||
          session.clipboardToken)
        return fail(RZ_BUSY, @"stop run and join event readers before closing Session");
      for (RZMacHandle *handle in handles.allValues)
        if (handle.owner == session && handle.kind == RZ_WINDOW && ((RZMacWindow *)handle).sheet)
          return fail(RZ_BUSY, @"join sheet results before Session close");
      for (RZMacHandle *handle in handles.allValues)
        if (handle.owner == session && handle.kind == RZ_VIEW &&
            ((RZMacView *)handle).snapshotToken)
          return fail(RZ_BUSY, @"join text snapshots before Session close");
      stop_frames(session, nil);
      for (RZMacHandle *handle in handles.allValues)
        if (handle.owner == session && handle.kind == RZ_FRAME_CLOCK &&
            ((RZMacFrameClock *)handle).token)
          return fail(RZ_BUSY, @"join frame readers before Session close");
      for (RZMacHandle *handle in handles.allValues)
        if (!handle.closed && handle.owner == session && handle.kind == RZ_COMMAND &&
            ((RZMacCommand *)handle).state != 0)
          return fail(RZ_BUSY, @"RZ_GPU command must be physically settled before Session close");
      for (RZMacHandle *handle in handles.allValues) {
        if (handle.closed || handle.owner != session || handle.kind != RZ_WINDOW)
          continue;
        int32_t status = rinzu_macos_window_destroy(reference(handle));
        if (status)
          return status;
      }
      for (RZMacHandle *handle in handles.allValues) {
        if (handle.closed || handle.owner != session)
          continue;
        switch (handle.kind) {
        case RZ_MENU:
          close_menu((RZMacMenu *)handle);
          break;
        case RZ_VIEW:
          close_view((RZMacView *)handle);
          break;
        case RZ_BUFFER:
          ((RZMacBuffer *)handle).buffer = nil;
          ((RZMacBuffer *)handle).device = nil;
          break;
        case RZ_TEXTURE:
          ((RZMacTexture *)handle).texture = nil;
          ((RZMacTexture *)handle).device = nil;
          ((RZMacTexture *)handle).readback = nil;
          break;
        case RZ_SAMPLER:
          ((RZMacSampler *)handle).sampler = nil;
          ((RZMacSampler *)handle).device = nil;
          break;
        case RZ_FONT: {
          RZMacFont *font = (RZMacFont *)handle;
          if (font->font)
            CFRelease(font->font);
          font->font = NULL;
          font.infoData = nil;
          break;
        }
        case RZ_TEXT: {
          RZMacText *text = (RZMacText *)handle;
          if (text->frame)
            CFRelease(text->frame);
          text->frame = NULL;
          if (text->line)
            CFRelease(text->line);
          text->line = NULL;
          text.shapeData = nil;
          text.glyphData = nil;
          text.attributed = nil;
          text.font = nil;
          break;
        }
        case RZ_FRAME_CLOCK:
          stop_frame((RZMacFrameClock *)handle);
          ((RZMacFrameClock *)handle).view.clock = nil;
          ((RZMacFrameClock *)handle).view = nil;
          break;
        case RZ_LIBRARY:
          ((RZMacLibrary *)handle).library = nil;
          ((RZMacLibrary *)handle).device = nil;
          break;
        case RZ_COMPUTE:
        case RZ_RENDER: {
          RZMacPipeline *pipeline = (RZMacPipeline *)handle;
          pipeline.compute = nil;
          pipeline.render = nil;
          pipeline.device = nil;
          break;
        }
        case RZ_COMMAND:
          ((RZMacCommand *)handle).device = nil;
          ((RZMacCommand *)handle).pins = nil;
          ((RZMacCommand *)handle).failure = nil;
          break;
        case RZ_DEVICE:
          ((RZMacDevice *)handle).queue = nil;
          ((RZMacDevice *)handle).device = nil;
          break;
        case RZ_SESSION:
          rinzu_macos_environment_watch(reference(session), NO);
          [session clearEvents];
          session.payloads = nil;
          session.clipboardData = nil;
          session.resourceRootData = nil;
          session.fontCatalogData = nil;
          session->fontCatalogSnapshot = (rinzu_native_byte_array_t){0};
          session->resourceRootSnapshot = (rinzu_native_byte_array_t){0};
          session.pasteboard = nil;
          break;
        default:
          _Exit(86);
        }
        if (handle != session)
          retire(handle);
      }
      retire(session);
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
int32_t rinzu_macos_prepare_close(void *raw) {
  @autoreleasepool {
    RZMacSession *session = (RZMacSession *)lookup(raw, RZ_SESSION);
    if (!session)
      return missing();
    if (session.running || session.eventWaitToken || session.runWaitToken || session.clipboardToken)
      return fail(RZ_BUSY, @"stop run and join event readers before closing Session");
    stop_frames(session, nil);
    for (RZMacHandle *handle in handles.allValues)
      if (handle.owner == session && handle.kind == RZ_FRAME_CLOCK &&
          ((RZMacFrameClock *)handle).token)
        return fail(RZ_BUSY, @"join frame readers before Session close");
    for (RZMacHandle *handle in handles.allValues)
      if (handle.owner == session && handle.kind == RZ_WINDOW && ((RZMacWindow *)handle).sheet)
        return fail(RZ_BUSY, @"join sheet results before Session close");
    for (RZMacHandle *handle in handles.allValues)
      if (!handle.closed && handle.owner == session && handle.kind == RZ_COMMAND &&
          ((RZMacCommand *)handle).waiterToken)
        return fail(RZ_BUSY, @"join command waiters before closing Session");
    session.closing = YES;
    return 0;
  }
}

static void stop_after_sheets(RZMacSession *session) {
  if (!session.running || !session.stopping)
    return;
  for (RZMacHandle *handle in handles.allValues)
    if (handle.kind == RZ_WINDOW && handle.owner == session && ((RZMacWindow *)handle).sheet &&
        !((RZMacWindow *)handle).sheet.finished)
      return;
  [NSApp stop:nil];
  wake_application();
}
int32_t rinzu_macos_stop(void *raw) {
  @autoreleasepool {
    @try {
      RZMacSession *session = (RZMacSession *)lookup(raw, RZ_SESSION);
      if (!session)
        return missing();
      if (!session.running)
        return fail(RZ_BUSY, @"Session is not running");
      session.stopping = YES;
      stop_frames(session, nil);
      complete_event_wait(session);
      for (RZMacHandle *handle in handles.allValues)
        if (handle.kind == RZ_WINDOW && handle.owner == session)
          cancel_sheet(((RZMacWindow *)handle).sheet);
      stop_after_sheets(session);
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
static int32_t run_session(void *raw, void *context,
                           void (*handler)(void *, const struct MacEvent *), BOOL stream) {
  @autoreleasepool {
    @try {
      RZMacSession *session = (RZMacSession *)lookup(raw, RZ_SESSION);
      if (!session)
        return missing();
      if (stream && session.streamCancelled)
        return 0;
      if ((stream && session.hasRun) || (!stream && session.streamPrepared))
        return fail(RZ_BUSY, @"event-stream Session cannot restart or switch loop modes");
      if (!handler && !stream)
        return fail(RZ_ARGUMENT, @"missing event handler");
      if (session.running || session.closing || session.eventWaitToken || session.runWaitToken)
        return fail(RZ_BUSY, @"Session is running or closing");
      BOOL has_window = NO;
      @autoreleasepool {
        for (RZMacHandle *handle in handles.allValues)
          if (!handle.closed && handle.owner == session && handle.kind == RZ_WINDOW)
            has_window = YES;
      }
      if (!has_window)
        return fail(RZ_ARGUMENT, @"run requires a live Window");
      NSApplication *application = [NSApplication sharedApplication];
      if (application.running)
        return fail(RZ_BUSY, @"NSApplication is already running");
      session.previousDelegate = application.delegate;
      session.previousMenu = application.mainMenu;
      rinzu_native_completion_v2_init(&session->runCompletion);
      session.running = YES;
      session.hasRun = YES;
      session.stopping = NO;
      session.overflow = NO;
      [session clearEvents];
      session.streaming = stream;
      session->handler = handler;
      session->handlerContext = context;
      CFRunLoopObserverRef eventObserver = NULL;
      int32_t result = 0;
      @try {
        {
          CFRunLoopObserverContext context = {.info = (__bridge void *)session};
          eventObserver =
              CFRunLoopObserverCreate(NULL, kCFRunLoopBeforeWaiting | kCFRunLoopAfterWaiting, true,
                                      0, event_wait_observer, &context);
          if (!eventObserver)
            _Exit(70);
          CFRunLoopAddObserver(CFRunLoopGetCurrent(), eventObserver, kCFRunLoopCommonModes);
        }
        application.delegate = session;
        if (!application.mainMenu) {
          NSMenu *menu = [NSMenu new];
          NSMenuItem *item = [NSMenuItem new];
          item.submenu = [NSMenu new];
          NSMenuItem *quit = [[NSMenuItem alloc] initWithTitle:@"Quit"
                                                        action:@selector(terminate:)
                                                 keyEquivalent:@"q"];
          if (!menu || !item || !item.submenu || !quit)
            _Exit(70);
          quit.target = application;
          [item.submenu addItem:quit];
          [menu addItem:item];
          application.mainMenu = menu;
        }
        session.fallbackMenu = application.mainMenu;
        refresh_menu(session);
        [session performSelector:@selector(started) withObject:nil afterDelay:0];
        [application run];
      } @finally {
        session->handler = NULL;
        session->handlerContext = NULL;
        session.streaming = NO;
        // AppKit can also return/throw without our stop entry point. Keep the
        // native carriers pinned and physically dismiss their sheets before
        // removing the loop observer or publishing run completion.
        session.stopping = YES;
        drain_sheets(session);
        if (eventObserver) {
          CFRunLoopObserverInvalidate(eventObserver);
          CFRelease(eventObserver);
        }
        complete_event_wait(session);
        [NSObject cancelPreviousPerformRequestsWithTarget:session];
        session.running = NO;
        stop_frames(session, nil);
        application.delegate = session.previousDelegate;
        // AppKit may synthesize a menu when set to nil. Keep the native-only
        // fallback instead of letting an installed Window menu survive its scope.
        application.mainMenu = session.previousMenu ?: session.fallbackMenu;
        session.previousDelegate = nil;
        session.previousMenu = nil;
        session.fallbackMenu = nil;
        session.stopping = NO;
        session.scheduled = NO;
        [session clearEvents];
        result = session.overflow ? fail(RZ_OVERFLOW, @"macOS event queue overflow") : 0;
        // LAST Session access; awaiting stop may now release its registry entry.
        rinzu_native_completion_v2_publish(&session->runCompletion);
      }
      return result;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
int32_t rinzu_macos_run(void *raw, void *context,
                        void (*handler)(void *, const struct MacEvent *)) {
  return run_session(raw, context, handler, NO);
}
int32_t rinzu_macos_stream_state(void *raw) {
  @autoreleasepool {
    RZMacSession *session = (RZMacSession *)lookup(raw, RZ_SESSION);
    return session ? (session.running ? 1 : session.hasRun ? 2 : 0) : missing();
  }
}
int32_t rinzu_macos_prepare_events(void *raw) {
  @autoreleasepool {
    RZMacSession *session = (RZMacSession *)lookup(raw, RZ_SESSION);
    if (!session)
      return missing();
    if (session.streamPrepared || (session.hasRun && !session.streamCancelled) || session.running ||
        session.closing || session.runWaitToken)
      return fail(RZ_BUSY, @"one event-stream run is allowed per Session");
    session.streamPrepared = YES;
    if (session.streamCancelled) {
      session.hasRun = YES;
    } else {
      rinzu_native_completion_v2_init(&session->runCompletion);
    }
    return 0;
  }
}
int32_t rinzu_macos_event_overflow_recovery(void *raw, _Bool enabled) {
  @autoreleasepool {
    RZMacSession *session = (RZMacSession *)lookup(raw, RZ_SESSION);
    if (!session)
      return missing();
    if (session.running || session.streamPrepared || session.closing)
      return fail(RZ_BUSY, @"configure event overflow before starting the run loop");
    session.recoverEventOverflow = enabled;
    return 0;
  }
}
int32_t rinzu_macos_request_stop(void *raw) {
  @autoreleasepool {
    RZMacSession *session = (RZMacSession *)lookup(raw, RZ_SESSION);
    if (!session)
      return missing();
    if (session.running)
      return rinzu_macos_stop(raw);
    stop_frames(session, nil);
    session.streamCancelled = YES;
    session.hasRun = YES;
    complete_event_wait(session);
    if (!rinzu_native_completion_is_done(&session->runCompletion.base))
      rinzu_native_completion_v2_publish(&session->runCompletion);
    return 0;
  }
}
_Bool rinzu_macos_has_run(void *raw) {
  @autoreleasepool {
    RZMacSession *session = (RZMacSession *)lookup(raw, RZ_SESSION);
    return session && session.hasRun;
  }
}
int32_t rinzu_macos_run_events(void *raw) {
  return run_session(raw, NULL, NULL, YES);
}
_Bool rinzu_macos_running(void *raw) {
  @autoreleasepool {
    RZMacSession *session = (RZMacSession *)lookup(raw, RZ_SESSION);
    return session && session.running;
  }
}
int32_t rinzu_macos_run_wait_begin(void *raw, int64_t token) {
  @autoreleasepool {
    RZMacSession *session = (RZMacSession *)lookup(raw, RZ_SESSION);
    if (!session)
      return missing();
    if (token <= 0 || token > next_waiter || session.runWaitToken)
      return fail(RZ_BUSY, @"run completion requires one valid waiter");
    session.runWaitToken = token;
    return 0;
  }
}
_Bool rinzu_macos_run_wait_owned(void *raw, int64_t token) {
  @autoreleasepool {
    RZMacSession *session = (RZMacSession *)lookup(raw, RZ_SESSION);
    return session && token > 0 && session.runWaitToken == token;
  }
}
void *rinzu_macos_run_completion(void *raw, int64_t token) {
  @autoreleasepool {
    RZMacSession *session = (RZMacSession *)lookup(raw, RZ_SESSION);
    return session && token > 0 && session.runWaitToken == token ? &session->runCompletion.base
                                                                 : NULL;
  }
}
int32_t rinzu_macos_run_wait_finish(void *raw, int64_t token) {
  @autoreleasepool {
    RZMacSession *session = (RZMacSession *)lookup(raw, RZ_SESSION);
    if (!session)
      return missing();
    if (token <= 0 || session.runWaitToken != token ||
        !rinzu_native_completion_is_done(&session->runCompletion.base))
      return fail(RZ_BUSY, @"run must physically return before releasing its waiter");
    session.runWaitToken = 0;
    return 0;
  }
}
int32_t rinzu_macos_event_wait_begin(void *raw, int64_t token) {
  @autoreleasepool {
    RZMacSession *session = (RZMacSession *)lookup(raw, RZ_SESSION);
    if (!session)
      return missing();
    if ((!session.running && !session.hasRun) || (session.running && !session.streaming) ||
        session.eventWaitToken || token <= 0 || token > next_waiter)
      return fail(RZ_BUSY, @"event wait requires a running stream and one reader");
    rinzu_native_completion_v2_init(&session->eventCompletion);
    session.eventWaitToken = token;
    if (session->count || session.stopping || !session.running)
      complete_event_wait(session);
    return 0;
  }
}
_Bool rinzu_macos_event_wait_owned(void *raw, int64_t token) {
  @autoreleasepool {
    RZMacSession *session = (RZMacSession *)lookup(raw, RZ_SESSION);
    return session && token > 0 && session.eventWaitToken == token;
  }
}
void *rinzu_macos_event_completion(void *raw, int64_t token) {
  @autoreleasepool {
    RZMacSession *session = (RZMacSession *)lookup(raw, RZ_SESSION);
    return session && token > 0 && session.eventWaitToken == token ? &session->eventCompletion.base
                                                                   : NULL;
  }
}
int32_t rinzu_macos_event_take(void *raw, int64_t token, struct MacEvent *output) {
  @autoreleasepool {
    @try {
      RZMacSession *session = (RZMacSession *)lookup(raw, RZ_SESSION);
      if (!session)
        return missing();
      if (!output)
        return fail(RZ_ARGUMENT, @"missing event output");
      if (session.eventWaitToken != token || token <= 0 || session.eventSelected ||
          !rinzu_native_completion_is_done(&session->eventCompletion.base))
        return fail(RZ_BUSY, @"event snapshot requires a completed reader");
      *output = (struct MacEvent){.kind = RZ_STOPPED};
      if (!session.stopping && session.running) {
        *output = (struct MacEvent){0};
        while (session->count) {
          struct MacEvent event = session->events[session->head];
          session->head = (session->head + 1) % RZ_EVENT_LIMIT;
          --session->count;
          NSData *text = session.payloads[@(event.sequence)];
          [session.payloads removeObjectForKey:@(event.sequence)];
          if (!event_live(event)) {
            session.payloadBytes -= (int64_t)text.length;
            continue;
          }
          *output = event;
          session.selectedText = text;
          break;
        }
      }
      session->selectedEvent = *output;
      session.eventSelected = YES;
      return output->kind ? 1 : 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
const rinzu_native_byte_array_t *rinzu_macos_event_bytes(void *raw, int64_t token) {
  @autoreleasepool {
    RZMacSession *session = (RZMacSession *)lookup(raw, RZ_SESSION);
    if (!session || token <= 0 || session.eventWaitToken != token || !session.eventSelected)
      return NULL;
    session->eventSnapshot = (rinzu_native_byte_array_t){
        .data = (uint8_t *)session.selectedText.bytes, .length = session.selectedText.length};
    return &session->eventSnapshot;
  }
}
int32_t rinzu_macos_event_cancel(void *raw, int64_t token) {
  @autoreleasepool {
    RZMacSession *session = (RZMacSession *)lookup(raw, RZ_SESSION);
    if (!session)
      return missing();
    if (session.eventWaitToken != token || token <= 0)
      return fail(RZ_BUSY, @"event reader identity mismatch");
    complete_event_wait(session);
    return 0;
  }
}
int32_t rinzu_macos_event_finish(void *raw, int64_t token) {
  @autoreleasepool {
    RZMacSession *session = (RZMacSession *)lookup(raw, RZ_SESSION);
    if (!session)
      return missing();
    if (session.eventWaitToken != token || token <= 0 ||
        !rinzu_native_completion_is_done(&session->eventCompletion.base))
      return fail(RZ_BUSY, @"event reader must physically complete before finish");
    session.payloadBytes -= (int64_t)session.selectedText.length;
    session.selectedText = nil;
    session.eventSelected = NO;
    session.eventWaitToken = 0;
    session->eventSnapshot = (rinzu_native_byte_array_t){0};
    return 0;
  }
}

int64_t rinzu_macos_window_configured(void *raw, int64_t token, const uint8_t *title, size_t length,
                                      const struct MacRect *rect, int64_t style, _Bool centered,
                                      _Bool activate_on_show) {
  @autoreleasepool {
    @try {
      RZMacSession *session = (RZMacSession *)lookup(raw, RZ_SESSION);
      if (!session)
        return missing();
      if (!accepting(session))
        return fail(RZ_BUSY, @"Session is closing");
      NSString *name = text(title, length);
      if (!name || !rect_valid(rect) || rect->width == 0 || rect->height == 0 || style < 0 ||
          style > 15 || token < 0 || token > next_waiter)
        return fail(RZ_ARGUMENT, @"invalid window title, frame, style or scope identity");
      if (token)
        for (RZMacHandle *handle in handles.allValues)
          if (handle.kind == RZ_WINDOW && handle.owner == session &&
              ((RZMacWindow *)handle).scopeToken == token)
            return fail(RZ_BUSY, @"window scope is already active");
      NSApplication *application = [NSApplication sharedApplication];
      if (!session.activationConfigured &&
          application.activationPolicy != NSApplicationActivationPolicyRegular)
        [application setActivationPolicy:NSApplicationActivationPolicyRegular];
      RZMacWindow *window = [RZMacWindow new];
      window.scopeToken = token;
      window.activateOnShow = activate_on_show;
      window.window = [[RZMacNativeWindow alloc] initWithContentRect:nsrect(rect)
                                                           styleMask:(NSWindowStyleMask)style
                                                             backing:NSBackingStoreBuffered
                                                               defer:NO];
      if (!window.window)
        _Exit(70);
      ((RZMacNativeWindow *)window.window).control = window;
      RZMacView *view = [RZMacView new];
      view.enabled = YES;
      view.view =
          [[RZMacNativeView alloc] initWithFrame:NSMakeRect(0, 0, rect->width, rect->height)];
      if (!view.view)
        _Exit(70);
      ((RZMacNativeView *)view.view).control = view;
      view.rootWindow = window;
      view.scopeWindow = window;
      window.content = view;
      window.window.releasedWhenClosed = NO;
      window.window.restorable = NO;
      window.window.title = name;
      window.window.contentView = view.view;
      window.window.delegate = window;
      window.window.acceptsMouseMovedEvents = YES;
      if (centered)
        [window.window center];
      else
        [window.window setFrame:[window.window frameRectForContentRect:nsrect(rect)] display:NO];
      int64_t identity = publish(window, RZ_WINDOW, session);
      publish(view, RZ_VIEW, session);
      return identity;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
static int64_t default_window(void *raw, int64_t token, const uint8_t *title, size_t length,
                              double width, double height) {
  struct MacRect frame = {0, 0, width, height};
  return rinzu_macos_window_configured(raw, token, title, length, &frame,
                                       NSWindowStyleMaskTitled | NSWindowStyleMaskClosable |
                                           NSWindowStyleMaskResizable |
                                           NSWindowStyleMaskMiniaturizable,
                                       YES, YES);
}
int64_t rinzu_macos_window_create(void *raw, const uint8_t *title, size_t length, double width,
                                  double height) {
  return default_window(raw, 0, title, length, width, height);
}
int64_t rinzu_macos_window_scoped(void *raw, int64_t token, const uint8_t *title, size_t length,
                                  double width, double height) {
  @autoreleasepool {
    if (token <= 0)
      return fail(RZ_ARGUMENT, @"invalid window scope identity");
    return default_window(raw, token, title, length, width, height);
  }
}
int32_t rinzu_macos_activation_policy(void *raw, int64_t policy) {
  @autoreleasepool {
    @try {
      RZMacSession *session = (RZMacSession *)lookup(raw, RZ_SESSION);
      if (!session)
        return missing();
      if (policy < -1 || policy > NSApplicationActivationPolicyAccessory)
        return fail(RZ_ARGUMENT, @"invalid application activation policy");
      if (!accepting(session))
        return fail(RZ_BUSY, @"Session is closing");
      if (policy >= 0) {
        NSApplication *application = NSApplication.sharedApplication;
        NSApplicationActivationPolicy requested = (NSApplicationActivationPolicy)policy;
        if (application.activationPolicy != requested &&
            ![application setActivationPolicy:requested] &&
            application.activationPolicy != requested)
          return fail(RZ_BUSY, @"AppKit rejected the requested activation policy");
      }
      session.activationConfigured = YES;
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
int32_t rinzu_macos_window_scope_close(void *raw, int64_t token) {
  @autoreleasepool {
    RZMacSession *session = (RZMacSession *)lookup(raw, RZ_SESSION);
    if (!session)
      return missing();
    if (token <= 0 || token > next_waiter)
      return fail(RZ_ARGUMENT, @"invalid window scope identity");
    for (RZMacHandle *handle in handles.allValues)
      if (handle.kind == RZ_WINDOW && handle.owner == session &&
          ((RZMacWindow *)handle).scopeToken == token)
        return rinzu_macos_window_destroy(reference(handle));
    return 0;
  }
}
int32_t rinzu_macos_scope_notify(void *raw, int64_t window_id) {
  @autoreleasepool {
    @try {
      RZMacSession *session = (RZMacSession *)lookup(raw, RZ_SESSION);
      if (!session)
        return missing();
      RZMacWindow *window = (RZMacWindow *)lookup((void *)(uintptr_t)window_id, RZ_WINDOW);
      if (window && window.owner == session)
        [session enqueue:(struct MacEvent){.kind = RZ_TASK_FINISHED, .windowId = window_id}];
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
int64_t rinzu_macos_event_sequence(void *raw) {
  @autoreleasepool {
    RZMacSession *session = (RZMacSession *)lookup(raw, RZ_SESSION);
    return session ? session->sequence : missing();
  }
}
void *rinzu_macos_window(int64_t identity) {
  @autoreleasepool {
    return by_id(identity, RZ_WINDOW);
  }
}
int64_t rinzu_macos_window_id(void *raw) {
  @autoreleasepool {
    RZMacHandle *handle = lookup(raw, RZ_WINDOW);
    return handle ? handle.identity : missing();
  }
}
int32_t rinzu_macos_window_show(void *raw) {
  @autoreleasepool {
    @try {
      RZMacWindow *window = (RZMacWindow *)lookup(raw, RZ_WINDOW);
      if (!window)
        return missing();
      if (window.activateOnShow) {
        [window.window makeKeyAndOrderFront:nil];
        [NSApp activateIgnoringOtherApps:YES];
        window.owner.activeWindow = window;
        refresh_menu(window.owner);
      } else {
        [window.window orderFront:nil];
      }
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
int32_t rinzu_macos_window_title(void *raw, const uint8_t *bytes, size_t length) {
  @autoreleasepool {
    @try {
      RZMacWindow *window = (RZMacWindow *)lookup(raw, RZ_WINDOW);
      if (!window)
        return missing();
      NSString *title = text(bytes, length);
      if (!title)
        return fail(RZ_ARGUMENT, @"invalid UTF-8 title");
      window.window.title = title;
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
int32_t rinzu_macos_window_size(void *raw, double width, double height) {
  @autoreleasepool {
    @try {
      RZMacWindow *window = (RZMacWindow *)lookup(raw, RZ_WINDOW);
      if (!window)
        return missing();
      struct MacRect rect = {0, 0, width, height};
      if (!rect_valid(&rect) || width == 0 || height == 0)
        return fail(RZ_ARGUMENT, @"invalid content size");
      if (NSEqualSizes(window.window.contentView.bounds.size, NSMakeSize(width, height)))
        return 0;
      if (view_busy(window.content))
        return fail(RZ_BUSY, @"window has a leased Metal surface");
      [window.window setContentSize:NSMakeSize(width, height)];
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
int32_t rinzu_macos_window_destroy(void *raw) {
  @autoreleasepool {
    @try {
      RZMacWindow *window = (RZMacWindow *)lookup(raw, RZ_WINDOW);
      if (!window)
        return missing();
      if (window.sheet) {
        window.sheetsStopping = YES;
        cancel_sheet(window.sheet);
        return fail(RZ_BUSY, @"join sheet result before Window destruction");
      }
      for (RZMacHandle *handle in handles.allValues)
        if (handle.kind == RZ_VIEW && ((RZMacView *)handle).scopeWindow == window && handle.leases)
          return fail(RZ_BUSY, @"window scope has a leased Metal surface");
      NSArray<NSWindow *> *peers = window.window.tabGroup.windows;
      window.window.delegate = nil;
      if (window.owner.activeWindow == window)
        window.owner.activeWindow = nil;
      for (RZMacHandle *handle in handles.allValues)
        if (handle.kind == RZ_MENU && ((RZMacMenu *)handle).scopeWindow == window)
          close_menu((RZMacMenu *)handle);
      close_view(window.content);
      for (RZMacHandle *handle in handles.allValues)
        if (handle.kind == RZ_VIEW && ((RZMacView *)handle).scopeWindow == window)
          close_view((RZMacView *)handle);
      [window.window orderOut:nil];
      [window.window close];
      for (NSWindow *peer in peers)
        if (peer != window.window) {
          RZMacWindow *control = window_control(peer);
          window_tab_state(control);
          window_state(control);
        }
      refresh_menu(window.owner);
      window.content = nil;
      window.window = nil;
      retire(window);
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
int32_t rinzu_macos_window_frame(void *raw, struct MacRect *frame) {
  @autoreleasepool {
    RZMacWindow *window = (RZMacWindow *)lookup(raw, RZ_WINDOW);
    if (!window)
      return missing();
    if (!frame)
      return fail(RZ_ARGUMENT, @"missing window frame output");
    NSRect value = window.window.frame;
    *frame = (struct MacRect){value.origin.x, value.origin.y, value.size.width, value.size.height};
    return 0;
  }
}
int32_t rinzu_macos_window_set_frame(void *raw, const struct MacRect *frame) {
  @autoreleasepool {
    @try {
      RZMacWindow *window = (RZMacWindow *)lookup(raw, RZ_WINDOW);
      if (!window)
        return missing();
      if (!rect_valid(frame) || frame->width == 0 || frame->height == 0)
        return fail(RZ_ARGUMENT, @"invalid window frame");
      if (!accepting(window) || window.inFullScreenTransition ||
          (window.window.styleMask & NSWindowStyleMaskFullScreen))
        return fail(RZ_BUSY, @"window frame is unavailable during fullscreen or close");
      if (!NSEqualRects(window.window.frame, nsrect(frame)))
        [window.window setFrame:nsrect(frame) display:YES];
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
int32_t rinzu_macos_window_fullscreen(void *raw, _Bool enabled) {
  @autoreleasepool {
    @try {
      RZMacWindow *window = (RZMacWindow *)lookup(raw, RZ_WINDOW);
      if (!window)
        return missing();
      if (!accepting(window))
        return fail(RZ_BUSY, @"Window is closing");
      if (window.inFullScreenTransition)
        return 0;
      BOOL current = (window.window.styleMask & NSWindowStyleMaskFullScreen) != 0;
      if (current != enabled)
        [window.window toggleFullScreen:nil];
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
int64_t rinzu_macos_window_display(void *raw) {
  @autoreleasepool {
    RZMacWindow *window = (RZMacWindow *)lookup(raw, RZ_WINDOW);
    return window ? screen_identity(window.window.screen) : missing();
  }
}
int64_t rinzu_macos_display_count(void *raw) {
  @autoreleasepool {
    return lookup(raw, RZ_SESSION) ? (int64_t)NSScreen.screens.count : missing();
  }
}
int32_t rinzu_macos_display_at(void *raw, int64_t index, struct MacDisplay *display) {
  @autoreleasepool {
    if (!lookup(raw, RZ_SESSION))
      return missing();
    NSArray<NSScreen *> *screens = NSScreen.screens;
    if (!display || index < 0 || (uint64_t)index >= screens.count)
      return fail(RZ_ARGUMENT, @"invalid display index");
    NSScreen *screen = screens[(NSUInteger)index];
    NSRect frame = screen.visibleFrame;
    *display = (struct MacDisplay){screen_identity(screen), frame.origin.x, frame.origin.y,
                                   frame.size.width, frame.size.height};
    return 0;
  }
}
int32_t rinzu_macos_window_tab_identity(void *raw, int64_t group) {
  @autoreleasepool {
    @try {
      RZMacWindow *window = (RZMacWindow *)lookup(raw, RZ_WINDOW);
      if (!window)
        return missing();
      if (group < 0)
        return fail(RZ_ARGUMENT, @"invalid tabbing group");
      window.window.tabbingIdentifier = [NSString stringWithFormat:@"rinzu.%lld", group];
      window.window.tabbingMode =
          group ? NSWindowTabbingModePreferred : NSWindowTabbingModeDisallowed;
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
int32_t rinzu_macos_window_tab_attach(void *raw, void *childRaw) {
  @autoreleasepool {
    @try {
      RZMacWindow *window = (RZMacWindow *)lookup(raw, RZ_WINDOW);
      RZMacWindow *child = (RZMacWindow *)lookup(childRaw, RZ_WINDOW);
      if (!window || !child)
        return missing();
      if (window == child || window.owner != child.owner || !accepting(window) || !accepting(child))
        return fail(RZ_ARGUMENT, @"tab windows must be distinct and live in one Session");
      if ([window.window.tabGroup.windows containsObject:child.window])
        return 0;
      if (child.window.tabGroup.windows.count > 1)
        return fail(RZ_BUSY, @"detach the tab from its current group first");
      child.window.tabbingIdentifier = window.window.tabbingIdentifier;
      NSWindowTabGroup *group = window.window.tabGroup;
      if (group.windows.count > 1)
        [group insertWindow:child.window atIndex:(NSInteger)group.windows.count];
      else
        [window.window addTabbedWindow:child.window ordered:NSWindowAbove];
      if (![window.window.tabGroup.windows containsObject:child.window])
        return fail(RZ_BUSY, @"AppKit did not attach the tab");
      for (NSWindow *peer in window.window.tabGroup.windows) {
        RZMacWindow *control = window_control(peer);
        window_tab_state(control);
        window_state(control);
      }
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
int32_t rinzu_macos_window_tab_select(void *raw) {
  @autoreleasepool {
    @try {
      RZMacWindow *window = (RZMacWindow *)lookup(raw, RZ_WINDOW);
      if (!window)
        return missing();
      window.window.tabGroup.selectedWindow = window.window;
      return rinzu_macos_window_show(raw);
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
int32_t rinzu_macos_window_tab_detach(void *raw) {
  @autoreleasepool {
    @try {
      RZMacWindow *window = (RZMacWindow *)lookup(raw, RZ_WINDOW);
      if (!window)
        return missing();
      if (window.window.tabGroup.windows.count > 1)
        [window.window moveTabToNewWindow:nil];
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
int32_t rinzu_macos_window_tabs(void *raw, struct MacWindowTabs *tabs) {
  @autoreleasepool {
    RZMacWindow *window = (RZMacWindow *)lookup(raw, RZ_WINDOW);
    if (!window)
      return missing();
    if (!tabs)
      return fail(RZ_ARGUMENT, @"missing tab state output");
    *tabs = window_tabs(window);
    return 0;
  }
}

@interface RZMacTabIndicator : NSView
@property(nonatomic, strong) NSColor *color;
@end
@implementation RZMacTabIndicator
- (void)drawRect:(NSRect)dirtyRect {
  (void)dirtyRect;
  [self.color setFill];
  [[NSBezierPath bezierPathWithOvalInRect:NSInsetRect(self.bounds, 1, 1)] fill];
}
@end
int32_t rinzu_macos_window_tab_color(void *raw, int64_t rgb) {
  @autoreleasepool {
    @try {
      RZMacWindow *window = (RZMacWindow *)lookup(raw, RZ_WINDOW);
      if (!window)
        return missing();
      if (rgb < -1 || rgb > 0xffffff)
        return fail(RZ_ARGUMENT, @"invalid tab RGB color");
      RZMacTabIndicator *view = nil;
      if (rgb >= 0) {
        view = [[RZMacTabIndicator alloc] initWithFrame:NSMakeRect(0, 0, 10, 10)];
        view.color = [NSColor colorWithSRGBRed:((rgb >> 16) & 255) / 255.0
                                         green:((rgb >> 8) & 255) / 255.0
                                          blue:(rgb & 255) / 255.0
                                         alpha:1.0];
      }
      window.window.tab.accessoryView = view;
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
int32_t rinzu_macos_application_menu(void *raw, void *menuRaw) {
  @autoreleasepool {
    @try {
      RZMacSession *session = (RZMacSession *)lookup(raw, RZ_SESSION);
      RZMacMenu *menu = (RZMacMenu *)lookup(menuRaw, RZ_MENU);
      if (!session || !menu)
        return missing();
      if (menu.owner != session || menu.parent || !accepting(menu))
        return fail(RZ_ARGUMENT, @"application menu must be a live root of this Session");
      session.sharedMenu = menu;
      refresh_menu(session);
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}

@interface RZMacDivider : NSView
@property(nonatomic, weak) RZMacView *control;
@property(nonatomic) BOOL vertical;
@end
@implementation RZMacDivider
- (void)drawRect:(NSRect)dirtyRect {
  (void)dirtyRect;
  [NSColor.separatorColor setFill];
  NSRect line = self.bounds;
  if (self.vertical) {
    line.origin.x = floor(NSMidX(line));
    line.size.width = 1;
  } else {
    line.origin.y = floor(NSMidY(line));
    line.size.height = 1;
  }
  NSRectFill(line);
}
- (void)resetCursorRects {
  [self addCursorRect:self.bounds
               cursor:self.vertical ? NSCursor.resizeLeftRightCursor : NSCursor.resizeUpDownCursor];
}
- (void)mouseDown:(NSEvent *)inputEvent {
  (void)inputEvent;
}
- (void)mouseDragged:(NSEvent *)inputEvent {
  RZMacView *control = self.control;
  if (!control || control.closed || !self.superview)
    return;
  NSPoint point = [self.superview convertPoint:inputEvent.locationInWindow fromView:nil];
  struct MacEvent event = view_event(control, RZ_DIVIDER);
  event.x = point.x;
  event.y = point.y;
  [control.owner enqueue:event];
}
- (BOOL)isAccessibilityElement {
  return YES;
}
- (NSString *)accessibilityRole {
  return NSAccessibilitySplitterRole;
}
- (NSAccessibilityOrientation)accessibilityOrientation {
  return self.vertical ? NSAccessibilityOrientationVertical : NSAccessibilityOrientationHorizontal;
}
@end

int64_t rinzu_macos_divider_create(void *raw, _Bool vertical) {
  @autoreleasepool {
    @try {
      RZMacWindow *window = (RZMacWindow *)lookup(raw, RZ_WINDOW);
      if (!window)
        return missing();
      if (!accepting(window))
        return fail(RZ_BUSY, @"Window is closing");
      RZMacView *control = [RZMacView new];
      RZMacDivider *divider = [[RZMacDivider alloc] initWithFrame:NSZeroRect];
      control.enabled = YES;
      control.scopeWindow = window;
      control.view = divider;
      divider.control = control;
      divider.vertical = vertical;
      return publish(control, RZ_VIEW, window.owner);
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
int32_t rinzu_macos_directory(void *raw, const uint8_t *bytes, size_t length, _Bool create) {
  @autoreleasepool {
    @try {
      if (!lookup(raw, RZ_SESSION))
        return missing();
      NSString *path = text(bytes, length);
      if (!path.isAbsolutePath || !length || length > 4096 || memchr(bytes, 0, length) != NULL)
        return fail(RZ_ARGUMENT, @"invalid directory path");
      NSFileManager *manager = NSFileManager.defaultManager;
      if (create && ![manager createDirectoryAtPath:path
                        withIntermediateDirectories:YES
                                         attributes:@{
                                           NSFilePosixPermissions : @0700
                                         }
                                              error:NULL])
        return fail(RZ_ARGUMENT, @"could not create directory");
      BOOL directory = NO;
      return [manager fileExistsAtPath:path isDirectory:&directory] && directory &&
             [manager isExecutableFileAtPath:path];
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}

void *rinzu_macos_window_content(void *raw) {
  @autoreleasepool {
    RZMacWindow *window = (RZMacWindow *)lookup(raw, RZ_WINDOW);
    return window ? reference(window.content) : NULL;
  }
}
static int64_t create_view(RZMacSession *session, const struct MacRect *rect, RZMacDevice *device) {
  if (!accepting(session))
    return fail(RZ_BUSY, @"Session is closing");
  if (!rect_valid(rect))
    return fail(RZ_ARGUMENT, @"invalid view frame");
  RZMacView *view = [RZMacView new];
  view.enabled = YES;
  view.view = [[RZMacNativeView alloc] initWithFrame:nsrect(rect)];
  if (!view.view)
    _Exit(70);
  view.device = device;
  ((RZMacNativeView *)view.view).control = view;
  int64_t identity = publish(view, RZ_VIEW, session);
  if (device) {
    CAMetalLayer *layer = [CAMetalLayer layer];
    if (!layer)
      _Exit(70);
    layer.device = device.device;
    layer.pixelFormat = MTLPixelFormatBGRA8Unorm;
    layer.framebufferOnly = YES;
    view.view.wantsLayer = YES;
    view.view.layer = layer;
    view.metalLayer = layer;
    resized(view);
  }
  return identity;
}
int64_t rinzu_macos_view_create(void *raw, const struct MacRect *rect) {
  @autoreleasepool {
    @try {
      RZMacSession *session = (RZMacSession *)lookup(raw, RZ_SESSION);
      return session ? create_view(session, rect, nil) : missing();
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
void *rinzu_macos_view(int64_t identity) {
  @autoreleasepool {
    return by_id(identity, RZ_VIEW);
  }
}
int64_t rinzu_macos_view_id(void *raw) {
  @autoreleasepool {
    RZMacHandle *handle = lookup(raw, RZ_VIEW);
    return handle ? handle.identity : missing();
  }
}
int32_t rinzu_macos_view_frame(void *raw, struct MacRect *rect) {
  @autoreleasepool {
    @try {
      RZMacView *view = (RZMacView *)lookup(raw, RZ_VIEW);
      if (!view)
        return missing();
      if (!rect)
        return fail(RZ_ARGUMENT, @"missing frame output");
      NSRect frame = view.view.frame;
      *rect = (struct MacRect){frame.origin.x, frame.origin.y, frame.size.width, frame.size.height};
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
int32_t rinzu_macos_view_set_frame(void *raw, const struct MacRect *rect) {
  @autoreleasepool {
    @try {
      RZMacView *view = (RZMacView *)lookup(raw, RZ_VIEW);
      if (!view)
        return missing();
      if (!rect_valid(rect) || view.rootWindow)
        return fail(RZ_ARGUMENT, @"invalid frame or root view");
      if (NSEqualRects(view.view.frame, nsrect(rect)))
        return 0;
      if (view_busy(view))
        return fail(RZ_BUSY, @"view has a leased Metal surface");
      view.view.frame = nsrect(rect);
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
int32_t rinzu_macos_view_add(void *parent_raw, void *child_raw) {
  @autoreleasepool {
    @try {
      RZMacView *parent = (RZMacView *)lookup(parent_raw, RZ_VIEW);
      RZMacView *child = (RZMacView *)lookup(child_raw, RZ_VIEW);
      if (!parent || !child)
        return missing();
      if (!accepting(parent) || !accepting(child))
        return fail(RZ_BUSY, @"Window scope is closing");
      if (parent.owner != child.owner || child.rootWindow || descendant(parent, child))
        return fail(RZ_ARGUMENT, @"view cycle, root reparent or different Session");
      if (child.parent == parent)
        return 0;
      if (view_busy(child))
        return fail(RZ_BUSY, @"view has a leased Metal surface");
      child.parent = parent;
      RZMacWindow *scope = parent.scopeWindow ?: view_window(parent);
      if (scope)
        for (RZMacHandle *handle in handles.allValues)
          if (handle.kind == RZ_VIEW && descendant((RZMacView *)handle, child))
            ((RZMacView *)handle).scopeWindow = scope;
      [parent.view addSubview:child.view];
      if (child.device)
        install_resize_layers(child);
      resized(child);
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
int32_t rinzu_macos_view_remove(void *raw) {
  @autoreleasepool {
    @try {
      RZMacView *view = (RZMacView *)lookup(raw, RZ_VIEW);
      if (!view)
        return missing();
      if (view.rootWindow)
        return fail(RZ_ARGUMENT, @"cannot remove root view");
      if (view_busy(view))
        return fail(RZ_BUSY, @"view has a leased Metal surface");
      [view.view removeFromSuperview];
      view.parent = nil;
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
int32_t rinzu_macos_view_destroy(void *raw) {
  @autoreleasepool {
    @try {
      RZMacView *view = (RZMacView *)lookup(raw, RZ_VIEW);
      if (!view)
        return missing();
      if (view.rootWindow)
        return fail(RZ_ARGUMENT, @"destroy Window to close its content view");
      if (view_busy(view))
        return fail(RZ_BUSY, @"view has a leased Metal surface");
      close_view(view);
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
int32_t rinzu_macos_view_request_draw(void *raw) {
  @autoreleasepool {
    @try {
      RZMacView *view = (RZMacView *)lookup(raw, RZ_VIEW);
      if (!view)
        return missing();
      [view.owner enqueue:view_event(view, RZ_DRAW)];
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}

_Bool rinzu_macos_metal_available(void) {
  @autoreleasepool {
    @try {
      return [NSThread isMainThread] && MTLCreateSystemDefaultDevice() != nil;
    } @catch (NSException *exception) {
      (void)exception;
      return 0;
    }
  }
}
int64_t rinzu_macos_device_create(void *raw) {
  @autoreleasepool {
    @try {
      RZMacSession *session = (RZMacSession *)lookup(raw, RZ_SESSION);
      if (!session)
        return missing();
      if (!accepting(session))
        return fail(RZ_BUSY, @"Session is closing");
      id<MTLDevice> metal = MTLCreateSystemDefaultDevice();
      if (!metal)
        return fail(RZ_NO_METAL, @"no default Metal device is available");
      RZMacDevice *device = [RZMacDevice new];
      device.device = metal;
      device.queue = [metal newCommandQueue];
      if (!device.queue)
        _Exit(70);
      return publish(device, RZ_DEVICE, session);
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
void *rinzu_macos_device(int64_t identity) {
  @autoreleasepool {
    return by_id(identity, RZ_DEVICE);
  }
}
static int64_t create_buffer(RZMacDevice *device, const uint8_t *bytes, size_t length, BOOL copy) {
  if (!accepting(device))
    return fail(RZ_BUSY, @"Session is closing");
  if (length > RZ_BUFFER_LIMIT || length > device.device.maxBufferLength ||
      (copy && length && !bytes))
    return fail(RZ_ARGUMENT, @"buffer size or input is invalid (maximum 256 MiB)");
  RZMacBuffer *buffer = [RZMacBuffer new];
  buffer.device = device;
  buffer.length = length;
  buffer.buffer = [device.device newBufferWithLength:MAX(length, (size_t)1)
                                             options:MTLResourceStorageModeShared];
  if (!buffer.buffer)
    _Exit(70);
  if (copy && length)
    memcpy(buffer.buffer.contents, bytes, length);
  return publish(buffer, RZ_BUFFER, device.owner);
}
int64_t rinzu_macos_buffer_create(void *raw, const uint8_t *bytes, size_t length) {
  @autoreleasepool {
    @try {
      RZMacDevice *device = (RZMacDevice *)lookup(raw, RZ_DEVICE);
      return device ? create_buffer(device, bytes, length, YES) : missing();
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
int64_t rinzu_macos_buffer_allocate(void *raw, int64_t length) {
  @autoreleasepool {
    @try {
      RZMacDevice *device = (RZMacDevice *)lookup(raw, RZ_DEVICE);
      if (!device)
        return missing();
      if (length < 0)
        return fail(RZ_ARGUMENT, @"negative buffer size");
      return create_buffer(device, NULL, (size_t)length, NO);
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
void *rinzu_macos_buffer(int64_t identity) {
  @autoreleasepool {
    return by_id(identity, RZ_BUFFER);
  }
}
static BOOL range_valid(NSUInteger capacity, int64_t offset, uint64_t length) {
  return offset >= 0 && (uint64_t)offset <= capacity && length <= capacity - (uint64_t)offset;
}
// Decode a single zlib stream. The destination buffer is the hard output
// bound, including for compressed inputs without an advertised decoded size.
int64_t rinzu_macos_buffer_inflate_zlib(void *raw, const uint8_t *bytes, size_t length) {
  @autoreleasepool {
    @try {
      RZMacBuffer *buffer = (RZMacBuffer *)lookup(raw, RZ_BUFFER);
      if (!buffer)
        return missing();
      if (buffer.leases)
        return fail(RZ_BUSY, @"buffer is leased by a command");
      if (!bytes || !length || length > RZ_BUFFER_LIMIT)
        return fail(RZ_ARGUMENT, @"invalid compressed input size");
      uLongf produced = buffer.length;
      uLong consumed = length;
      int status = uncompress2(buffer.buffer.contents, &produced, bytes, &consumed);
      if (status != Z_OK || consumed != length)
        return fail(RZ_ARGUMENT, @"invalid zlib stream or insufficient output capacity");
      return (int64_t)produced;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
int32_t rinzu_macos_buffer_write(void *raw, int64_t offset, const uint8_t *bytes, size_t length) {
  @autoreleasepool {
    @try {
      RZMacBuffer *buffer = (RZMacBuffer *)lookup(raw, RZ_BUFFER);
      if (!buffer)
        return missing();
      if (buffer.leases)
        return fail(RZ_BUSY, @"buffer is leased by a command");
      if (!range_valid(buffer.length, offset, length) || (length && !bytes))
        return fail(RZ_ARGUMENT, @"buffer write range is invalid");
      if (length)
        memcpy((uint8_t *)buffer.buffer.contents + offset, bytes, length);
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
int32_t rinzu_macos_buffer_read(void *raw, int64_t offset, int64_t length) {
  @autoreleasepool {
    @try {
      RZMacBuffer *buffer = (RZMacBuffer *)lookup(raw, RZ_BUFFER);
      if (!buffer)
        return missing();
      if (buffer.leases)
        return fail(RZ_BUSY, @"buffer is leased by a command");
      if (length < 0 || !range_valid(buffer.length, offset, (uint64_t)length))
        return fail(RZ_ARGUMENT, @"buffer read range is invalid");
      buffer->snapshot.data = (uint8_t *)buffer.buffer.contents + offset;
      buffer->snapshot.length = (size_t)length;
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
const rinzu_native_byte_array_t *rinzu_macos_buffer_bytes(void *raw) {
  @autoreleasepool {
    RZMacBuffer *buffer = (RZMacBuffer *)lookup(raw, RZ_BUFFER);
    return buffer && !buffer.leases ? &buffer->snapshot : NULL;
  }
}
int32_t rinzu_macos_buffer_destroy(void *raw) {
  @autoreleasepool {
    @try {
      RZMacBuffer *buffer = (RZMacBuffer *)lookup(raw, RZ_BUFFER);
      if (!buffer)
        return missing();
      if (buffer.leases)
        return fail(RZ_BUSY, @"buffer is leased by a command");
      buffer.buffer = nil;
      buffer.device = nil;
      buffer->snapshot = (rinzu_native_byte_array_t){0};
      retire(buffer);
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
int64_t rinzu_macos_library_create(void *raw, const uint8_t *bytes, size_t length, _Bool file) {
  @autoreleasepool {
    @try {
      RZMacDevice *device = (RZMacDevice *)lookup(raw, RZ_DEVICE);
      if (!device)
        return missing();
      if (!accepting(device))
        return fail(RZ_BUSY, @"Session is closing");
      NSString *source = text(bytes, length);
      if (!source || !length)
        return fail(RZ_ARGUMENT, @"invalid shader source or library path");
      NSError *error = nil;
      id<MTLLibrary> metal =
          file ? [device.device newLibraryWithURL:[NSURL fileURLWithPath:source] error:&error]
               : [device.device newLibraryWithSource:source options:nil error:&error];
      if (!metal)
        return fail(RZ_SHADER, error.localizedDescription ?: @"Metal library creation failed");
      RZMacLibrary *library = [RZMacLibrary new];
      library.device = device;
      library.library = metal;
      return publish(library, RZ_LIBRARY, device.owner);
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
void *rinzu_macos_library(int64_t identity) {
  @autoreleasepool {
    return by_id(identity, RZ_LIBRARY);
  }
}
int64_t rinzu_macos_compute_pipeline(void *raw, const uint8_t *bytes, size_t length) {
  @autoreleasepool {
    @try {
      RZMacLibrary *library = (RZMacLibrary *)lookup(raw, RZ_LIBRARY);
      if (!library)
        return missing();
      if (!accepting(library))
        return fail(RZ_BUSY, @"Session is closing");
      NSString *name = text(bytes, length);
      if (!name || !length)
        return fail(RZ_ARGUMENT, @"invalid function name");
      id<MTLFunction> function = [library.library newFunctionWithName:name];
      if (!function)
        return fail(RZ_SHADER, @"compute function was not found");
      NSError *error = nil;
      id<MTLComputePipelineState> metal =
          [library.device.device newComputePipelineStateWithFunction:function error:&error];
      if (!metal)
        return fail(RZ_SHADER, error.localizedDescription ?: @"compute pipeline creation failed");
      RZMacPipeline *pipeline = [RZMacPipeline new];
      pipeline.device = library.device;
      pipeline.compute = metal;
      return publish(pipeline, RZ_COMPUTE, library.owner);
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
void *rinzu_macos_compute(int64_t identity) {
  @autoreleasepool {
    return by_id(identity, RZ_COMPUTE);
  }
}
// Public format numbers stay stable; Alpha8 is a sampled R8 swizzle.
static NSUInteger pixel_bytes(int64_t format) {
  return format == 3 || format == 4 ? 1 : 4;
}
static MTLPixelFormat pixel_format(int64_t format) {
  switch (format) {
  case 1:
    return MTLPixelFormatRGBA8Unorm;
  case 2:
    return MTLPixelFormatBGRA8Unorm;
  case 3:
  case 4:
    return MTLPixelFormatR8Unorm;
  case 5:
    return MTLPixelFormatRGBA8Unorm_sRGB;
  case 6:
    return MTLPixelFormatBGRA8Unorm_sRGB;
  default:
    return MTLPixelFormatInvalid;
  }
}
int64_t rinzu_macos_render_pipeline(void *raw, const uint8_t *vertex, size_t vertex_length,
                                    const uint8_t *fragment, size_t fragment_length) {
  return rinzu_macos_render_pipeline_options(raw, vertex, vertex_length, fragment, fragment_length,
                                             2, 0);
}
int64_t rinzu_macos_render_pipeline_options(void *raw, const uint8_t *vertex, size_t vertex_length,
                                            const uint8_t *fragment, size_t fragment_length,
                                            int64_t format, int64_t blend) {
  @autoreleasepool {
    @try {
      RZMacLibrary *library = (RZMacLibrary *)lookup(raw, RZ_LIBRARY);
      if (!library)
        return missing();
      if (!accepting(library))
        return fail(RZ_BUSY, @"Session is closing");
      if ((format < 1 || format > 6 || format == 4) || blend < 0 || blend > 2)
        return fail(RZ_ARGUMENT, @"invalid pipeline pixel format or blend mode");
      NSString *vertex_name = text(vertex, vertex_length),
               *fragment_name = text(fragment, fragment_length);
      if (!vertex_name || !fragment_name || !vertex_length || !fragment_length)
        return fail(RZ_ARGUMENT, @"invalid vertex or fragment function name");
      MTLRenderPipelineDescriptor *descriptor = [MTLRenderPipelineDescriptor new];
      if (!descriptor)
        _Exit(70);
      descriptor.vertexFunction = [library.library newFunctionWithName:vertex_name];
      descriptor.fragmentFunction = [library.library newFunctionWithName:fragment_name];
      if (!descriptor.vertexFunction || !descriptor.fragmentFunction)
        return fail(RZ_SHADER, @"render function was not found");
      MTLRenderPipelineColorAttachmentDescriptor *color = descriptor.colorAttachments[0];
      color.pixelFormat = pixel_format(format);
      if (blend) {
        color.blendingEnabled = YES;
        color.sourceRGBBlendFactor = blend == 1 ? MTLBlendFactorOne : MTLBlendFactorSourceAlpha;
        color.destinationRGBBlendFactor = MTLBlendFactorOneMinusSourceAlpha;
        color.sourceAlphaBlendFactor = MTLBlendFactorOne;
        color.destinationAlphaBlendFactor = MTLBlendFactorOneMinusSourceAlpha;
      }
      NSError *error = nil;
      id<MTLRenderPipelineState> metal =
          [library.device.device newRenderPipelineStateWithDescriptor:descriptor error:&error];
      if (!metal)
        return fail(RZ_SHADER, error.localizedDescription ?: @"render pipeline creation failed");
      RZMacPipeline *pipeline = [RZMacPipeline new];
      pipeline.device = library.device;
      pipeline.render = metal;
      pipeline.format = format;
      return publish(pipeline, RZ_RENDER, library.owner);
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
void *rinzu_macos_render(int64_t identity) {
  @autoreleasepool {
    return by_id(identity, RZ_RENDER);
  }
}
int64_t rinzu_macos_surface_create(void *raw, const struct MacRect *rect) {
  @autoreleasepool {
    @try {
      RZMacDevice *device = (RZMacDevice *)lookup(raw, RZ_DEVICE);
      return device ? create_view(device.owner, rect, device) : missing();
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}

static void pin(RZMacCommand *command, RZMacHandle *handle) {
  if ([command.pins containsObject:handle])
    return;
  if (handle.leases == NSUIntegerMax)
    _Exit(70);
  ++handle.leases;
  [command.pins addObject:handle];
}
static void release_command(RZMacCommand *command) {
  for (RZMacHandle *handle in command.pins) {
    if (!handle.leases)
      _Exit(86);
    --handle.leases;
  }
  [command.pins removeAllObjects];
  command.compute = nil;
  command.render = nil;
  command.command = nil;
  command.drawable = nil;
  command.presentationTag = 0;
  command.surface = nil;
  command.pipeline = nil;
  command.target = nil;
  command.targetAlphaMode = RZ_ALPHA_DEFAULT;
  command.targetWidth = command.targetHeight = 0;
  command.targetFormat = 0;
  command.failure = nil;
  command.state = 0;
}
static int32_t begin_command(RZMacCommand *command) {
  if (!accepting(command))
    return fail(RZ_BUSY, @"Session is closing");
  if (command.state || command.waiterToken)
    return fail(RZ_BUSY, @"command is not idle; wait or abandon first");
  command.command = [command.device.queue commandBuffer];
  if (!command.command)
    _Exit(70);
  command.state = 1;
  command->result = 0;
  command.failure = nil;
  rinzu_native_completion_v2_init(&command->completion);
  return 0;
}
int64_t rinzu_macos_command_create(void *raw) {
  @autoreleasepool {
    @try {
      RZMacDevice *device = (RZMacDevice *)lookup(raw, RZ_DEVICE);
      if (!device)
        return missing();
      if (!accepting(device))
        return fail(RZ_BUSY, @"Session is closing");
      RZMacCommand *command = [RZMacCommand new];
      if (!command)
        _Exit(70);
      atomic_init(&command->submitted, 0);
      command.device = device;
      command.pins = [NSMutableArray new];
      if (!command.pins)
        _Exit(70);
      return publish(command, RZ_COMMAND, device.owner);
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
void *rinzu_macos_command(int64_t identity) {
  @autoreleasepool {
    return by_id(identity, RZ_COMMAND);
  }
}
int32_t rinzu_macos_command_compute(void *raw, void *pipeline_raw) {
  @autoreleasepool {
    @try {
      RZMacCommand *command = (RZMacCommand *)lookup(raw, RZ_COMMAND);
      RZMacPipeline *pipeline = (RZMacPipeline *)lookup(pipeline_raw, RZ_COMPUTE);
      if (!command || !pipeline)
        return missing();
      if (command.device != pipeline.device)
        return fail(RZ_ARGUMENT, @"pipeline belongs to another Device");
      int32_t status = begin_command(command);
      if (status)
        return status;
      command.compute = [command.command computeCommandEncoder];
      if (!command.compute)
        _Exit(70);
      command.pipeline = pipeline;
      [command.compute setComputePipelineState:pipeline.compute];
      pin(command, pipeline);
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
static int32_t begin_surface_render(void *raw, void *view_raw, const struct MacColor *clear,
                                    int64_t width, int64_t height, BOOL matching) {
  @autoreleasepool {
    @try {
      RZMacCommand *command = (RZMacCommand *)lookup(raw, RZ_COMMAND);
      RZMacView *view = (RZMacView *)lookup(view_raw, RZ_VIEW);
      if (!command || !view)
        return missing();
      if (!accepting(view))
        return fail(RZ_BUSY, @"surface Window is closing");
      if (view.device != command.device || !clear || !isfinite(clear->red) ||
          !isfinite(clear->green) || !isfinite(clear->blue) || !isfinite(clear->alpha))
        return fail(RZ_ARGUMENT, @"invalid surface, Device or clear color");
      if (matching && (width < 1 || height < 1 || width > 32768 || height > 32768))
        return fail(RZ_ARGUMENT, @"invalid expected drawable size");
      if (view.leases)
        return fail(RZ_BUSY, @"surface already has an unfinished command");
      if (!view.view.window || !view.view.window.visible || view.view.hidden ||
          view.view.bounds.size.width <= 0 || view.view.bounds.size.height <= 0)
        return fail(RZ_NO_DRAWABLE, @"surface is not visible");
      if (command.state || command.waiterToken)
        return fail(RZ_BUSY, @"command is not idle");
      CAMetalLayer *layer = view.metalLayer;
      if (view.scopeWindow.previewingLiveResize)
        return fail(RZ_NO_DRAWABLE, @"surface is preserving its live resize preview");
      id<CAMetalDrawable> drawable = [layer nextDrawable];
      if (!drawable)
        return fail(RZ_NO_DRAWABLE, @"Metal drawable is temporarily unavailable");
      // A queued frame can outlive a resize. Reject before command/lease admission,
      // so its caller can obtain fresh geometry without encoding a stale scissor.
      if (matching && (drawable.texture.width != (NSUInteger)width ||
                       drawable.texture.height != (NSUInteger)height))
        return fail(RZ_NO_DRAWABLE, @"drawable geometry changed before render admission");
      int32_t status = begin_command(command);
      if (status)
        return status;
      command.drawable = drawable;
      command.surface = view;
      command.targetWidth = drawable.texture.width;
      command.targetHeight = drawable.texture.height;
      command.targetFormat = layer.pixelFormat == MTLPixelFormatBGRA8Unorm_sRGB ? 6 : 2;
      MTLRenderPassDescriptor *pass = [MTLRenderPassDescriptor renderPassDescriptor];
      if (!pass)
        _Exit(70);
      pass.colorAttachments[0].texture = drawable.texture;
      pass.colorAttachments[0].loadAction = MTLLoadActionClear;
      pass.colorAttachments[0].storeAction = MTLStoreActionStore;
      pass.colorAttachments[0].clearColor =
          MTLClearColorMake(clear->red, clear->green, clear->blue, clear->alpha);
      command.render = [command.command renderCommandEncoderWithDescriptor:pass];
      if (!command.render)
        _Exit(70);
      pin(command, view);
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
int32_t rinzu_macos_command_render(void *raw, void *view_raw, const struct MacColor *clear) {
  return begin_surface_render(raw, view_raw, clear, 0, 0, NO);
}
int32_t rinzu_macos_command_render_matching(void *raw, void *view_raw, const struct MacColor *clear,
                                            int64_t width, int64_t height) {
  return begin_surface_render(raw, view_raw, clear, width, height, YES);
}
int32_t rinzu_macos_command_pipeline(void *raw, void *pipeline_raw) {
  @autoreleasepool {
    @try {
      RZMacCommand *command = (RZMacCommand *)lookup(raw, RZ_COMMAND);
      RZMacPipeline *pipeline = (RZMacPipeline *)lookup(pipeline_raw, RZ_RENDER);
      if (!command || !pipeline)
        return missing();
      if (command.state != 1 || !command.render)
        return fail(RZ_BUSY, @"command is not encoding a render pass");
      if (command.device != pipeline.device)
        return fail(RZ_ARGUMENT, @"pipeline belongs to another Device");
      if (pipeline.format != command.targetFormat)
        return fail(RZ_ARGUMENT, @"pipeline pixel format disagrees with the render target");
      [command.render setRenderPipelineState:pipeline.render];
      command.pipeline = pipeline;
      pin(command, pipeline);
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
int32_t rinzu_macos_command_buffer(void *raw, void *buffer_raw, int64_t offset, int64_t index,
                                   int32_t stage) {
  @autoreleasepool {
    @try {
      RZMacCommand *command = (RZMacCommand *)lookup(raw, RZ_COMMAND);
      RZMacBuffer *buffer = (RZMacBuffer *)lookup(buffer_raw, RZ_BUFFER);
      if (!command || !buffer)
        return missing();
      if (command.state != 1)
        return fail(RZ_BUSY, @"command is not recording");
      if (buffer.device != command.device || !range_valid(buffer.length, offset, 0) || offset % 4 ||
          index < 0 || index > 30 || stage < 0 || stage > 2)
        return fail(RZ_ARGUMENT, @"invalid Device, aligned buffer offset, binding index or stage");
      if (buffer.leases && ![command.pins containsObject:buffer])
        return fail(RZ_BUSY, @"buffer is leased by another command");
      if ((stage == 0 && !command.compute) || (stage != 0 && !command.render))
        return fail(RZ_ARGUMENT, @"buffer stage disagrees with command encoder");
      if (stage == 0)
        [command.compute setBuffer:buffer.buffer
                            offset:(NSUInteger)offset
                           atIndex:(NSUInteger)index];
      else if (stage == 1)
        [command.render setVertexBuffer:buffer.buffer
                                 offset:(NSUInteger)offset
                                atIndex:(NSUInteger)index];
      else
        [command.render setFragmentBuffer:buffer.buffer
                                   offset:(NSUInteger)offset
                                  atIndex:(NSUInteger)index];
      pin(command, buffer);
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
int32_t rinzu_macos_command_dispatch(void *raw, int64_t x, int64_t y, int64_t z, int64_t tx,
                                     int64_t ty, int64_t tz) {
  @autoreleasepool {
    @try {
      RZMacCommand *command = (RZMacCommand *)lookup(raw, RZ_COMMAND);
      if (!command)
        return missing();
      if (command.state != 1 || !command.compute)
        return fail(RZ_BUSY, @"command is not encoding compute");
      MTLSize max = command.device.device.maxThreadsPerThreadgroup;
      uint64_t limit = command.pipeline.compute.maxTotalThreadsPerThreadgroup;
      if (x <= 0 || y <= 0 || z <= 0 || tx <= 0 || ty <= 0 || tz <= 0 || (uint64_t)tx > max.width ||
          (uint64_t)ty > max.height || (uint64_t)tz > max.depth || (uint64_t)tx > limit ||
          (uint64_t)ty > limit / (uint64_t)tx ||
          (uint64_t)tz > limit / ((uint64_t)tx * (uint64_t)ty))
        return fail(RZ_ARGUMENT, @"invalid dispatch size or threadgroup limit");
      [command.compute dispatchThreads:MTLSizeMake((NSUInteger)x, (NSUInteger)y, (NSUInteger)z)
                 threadsPerThreadgroup:MTLSizeMake((NSUInteger)tx, (NSUInteger)ty, (NSUInteger)tz)];
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
int32_t rinzu_macos_command_draw(void *raw, int64_t start, int64_t count) {
  return rinzu_macos_command_draw_instances(raw, start, count, 1, 0);
}
int32_t rinzu_macos_command_draw_instances(void *raw, int64_t start, int64_t count,
                                           int64_t instances, int64_t base) {
  @autoreleasepool {
    @try {
      RZMacCommand *command = (RZMacCommand *)lookup(raw, RZ_COMMAND);
      if (!command)
        return missing();
      if (command.state != 1 || !command.render || !command.pipeline)
        return fail(RZ_BUSY, @"render pipeline must be bound before drawing");
      if (start < 0 || count <= 0 || start > INT64_MAX - count || instances < 1 || base < 0 ||
          base > INT64_MAX - instances)
        return fail(RZ_ARGUMENT, @"invalid vertex or instance range");
      [command.render drawPrimitives:MTLPrimitiveTypeTriangle
                         vertexStart:(NSUInteger)start
                         vertexCount:(NSUInteger)count
                       instanceCount:(NSUInteger)instances
                        baseInstance:(NSUInteger)base];
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
static void present_resized_surface(RZMacCommand *command, RZMacView *view) {
  [command.command waitUntilScheduled];
  if (command.command.status == MTLCommandBufferStatusError)
    return;
  CAMetalLayer *layer = view.metalLayer;
  layer.presentsWithTransaction = YES;
  [CATransaction begin];
  @try {
    view.holdingResizeContents = NO;
    layout_metal_layer(view);
    [command.drawable present];
  } @finally {
    [CATransaction commit];
    layer.presentsWithTransaction = NO;
  }
}

int32_t rinzu_macos_command_tag_presentation(void *raw, int64_t tag) {
  @autoreleasepool {
    @try {
      RZMacCommand *command = (RZMacCommand *)lookup(raw, RZ_COMMAND);
      if (!command)
        return missing();
      if (command.state != 1 || !command.drawable || !command.surface)
        return fail(RZ_BUSY, @"presentation tag requires a recording surface command");
      if (tag <= 0)
        return fail(RZ_ARGUMENT, @"presentation tag must be positive");
      command.presentationTag = tag;
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}

int64_t rinzu_macos_surface_presented_tag(void *raw, double uptime) {
  @autoreleasepool {
    @try {
      RZMacView *view = (RZMacView *)lookup(raw, RZ_VIEW);
      if (!view)
        return missing();
      if (!view.metalLayer || !(uptime >= 0) || !isfinite(uptime))
        return fail(RZ_ARGUMENT, @"expected a Metal surface and a finite uptime");
      return [view.presentations tagAt:uptime];
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}

int32_t rinzu_macos_command_commit(void *raw) {
  @autoreleasepool {
    RZMacCommand *command = nil;
    @try {
      command = (RZMacCommand *)lookup(raw, RZ_COMMAND);
      if (!command)
        return missing();
      if (command.state != 1)
        return fail(RZ_BUSY, @"command is not recording");
      [command.compute endEncoding];
      [command.render endEncoding];
      command.compute = nil;
      command.render = nil;
      RZMacView *surface = command.surface;
      BOOL replacingPreview =
          command.drawable && surface.holdingResizeContents &&
          !surface.scopeWindow.previewingLiveResize &&
          command.drawable.texture.width == (NSUInteger)surface.metalLayer.drawableSize.width &&
          command.drawable.texture.height == (NSUInteger)surface.metalLayer.drawableSize.height;
      int64_t tag = command.presentationTag;
      if (tag && command.drawable && (replacingPreview || !surface.holdingResizeContents)) {
        if (!surface.presentations)
          surface.presentations = [RZMacPresentations new];
        RZMacPresentations *history = surface.presentations;
        [command.drawable addPresentedHandler:^(id<MTLDrawable> shown) {
          [history record:tag at:shown.presentedTime];
        }];
      }
      if (command.drawable && !replacingPreview && !surface.holdingResizeContents)
        [command.command presentDrawable:command.drawable];
      // The block retains the carrier through its last access. finish breaks
      // command -> MTLCommandBuffer -> block -> command after publication.
      RZMacCommand *carrier = command;
      if (command->generation == UINT64_MAX)
        _Exit(70);
      uint64_t generation = ++command->generation;
      [command.command addCompletedHandler:^(id<MTLCommandBuffer> completed) {
        @autoreleasepool {
          // Establish SDK-owned publication even when Metal's dispatch internals
          // are uninstrumented. The callback must belong to this submission.
          if (atomic_load_explicit(&carrier->submitted, memory_order_acquire) != generation)
            _Exit(86);
          carrier->result = completed.status == MTLCommandBufferStatusCompleted ? 0 : RZ_GPU;
          carrier.failure = completed.error.localizedDescription;
          // LAST carrier/payload access. No Main registry or managed entry here.
          rinzu_native_completion_v2_publish(&carrier->completion);
        }
      }];
      command.state = 2;
      atomic_store_explicit(&command->submitted, generation, memory_order_release);
      [command.command commit];
      if (replacingPreview)
        present_resized_surface(command, surface);
      return 0;
    } @catch (NSException *exception) {
      // If Metal rejected commit before submission, there will be no completion.
      // Submitted work keeps its pins and is drained through the normal path.
      if (command && command.state == 2 && command.command.status < MTLCommandBufferStatusCommitted)
        release_command(command);
      return caught(exception);
    }
  }
}
int32_t rinzu_macos_command_abandon(void *raw) {
  @autoreleasepool {
    @try {
      RZMacCommand *command = (RZMacCommand *)lookup(raw, RZ_COMMAND);
      if (!command)
        return missing();
      if (command.state == 2 || command.waiterToken)
        return fail(RZ_BUSY, @"submitted command requires physical completion");
      [command.compute endEncoding];
      [command.render endEncoding];
      release_command(command);
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
int64_t rinzu_macos_wait_token(void) {
  @autoreleasepool {
    if (![NSThread isMainThread])
      return missing();
    if (next_waiter == INT64_MAX)
      _Exit(70);
    return ++next_waiter;
  }
}
int32_t rinzu_macos_command_wait_begin(void *raw, int64_t token) {
  @autoreleasepool {
    RZMacCommand *command = (RZMacCommand *)lookup(raw, RZ_COMMAND);
    if (!command)
      return missing();
    if (command.state != 2 || command.waiterToken || token <= 0 || token > next_waiter)
      return fail(RZ_BUSY, @"wait requires a submitted command and one waiter");
    command.waiterToken = token;
    return 0;
  }
}
_Bool rinzu_macos_command_wait_owned(void *raw, int64_t token) {
  @autoreleasepool {
    RZMacCommand *command = (RZMacCommand *)lookup(raw, RZ_COMMAND);
    return command && token > 0 && command.waiterToken == token;
  }
}
int32_t rinzu_macos_command_state(void *raw) {
  @autoreleasepool {
    RZMacCommand *command = (RZMacCommand *)lookup(raw, RZ_COMMAND);
    return command ? command.state : missing();
  }
}
void *rinzu_macos_command_completion(void *raw, int64_t token) {
  @autoreleasepool {
    RZMacCommand *command = (RZMacCommand *)lookup(raw, RZ_COMMAND);
    return command && command.state == 2 && token > 0 && command.waiterToken == token
               ? &command->completion.base
               : NULL;
  }
}
int32_t rinzu_macos_command_status(void *raw) {
  @autoreleasepool {
    RZMacCommand *command = (RZMacCommand *)lookup(raw, RZ_COMMAND);
    if (!command)
      return missing();
    if (command.state != 2 || !rinzu_native_completion_is_done(&command->completion.base))
      return fail(RZ_BUSY, @"GPU command is not physically completed");
    return command->result ? fail(command->result, command.failure ?: @"GPU command failed") : 0;
  }
}
int32_t rinzu_macos_command_finish(void *raw, int64_t token) {
  @autoreleasepool {
    @try {
      RZMacCommand *command = (RZMacCommand *)lookup(raw, RZ_COMMAND);
      if (!command)
        return missing();
      if (command.state != 2 || token <= 0 || command.waiterToken != token ||
          !rinzu_native_completion_is_done(&command->completion.base))
        return fail(RZ_BUSY, @"finish requires a waiter and physical completion");
      if (!command->result && command.targetAlphaMode != RZ_ALPHA_DEFAULT)
        command.target.alphaMode = command.targetAlphaMode;
      release_command(command);
      command.waiterToken = 0;
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
static RZMacCommand *pending_command(void *raw) {
  RZMacSession *session = (RZMacSession *)lookup(raw, RZ_SESSION);
  if (!session)
    return nil;
  for (RZMacHandle *handle in handles.allValues)
    if (!handle.closed && handle.owner == session && handle.kind == RZ_COMMAND &&
        ((RZMacCommand *)handle).state)
      return (RZMacCommand *)handle;
  return nil;
}
_Bool rinzu_macos_has_pending_command(void *raw) {
  @autoreleasepool {
    return pending_command(raw) != nil;
  }
}
void *rinzu_macos_pending_command(void *raw) {
  @autoreleasepool {
    return reference(pending_command(raw));
  }
}

int32_t rinzu_macos_library_destroy(void *raw) {
  @autoreleasepool {
    @try {
      RZMacLibrary *library = (RZMacLibrary *)lookup(raw, RZ_LIBRARY);
      if (!library)
        return missing();
      library.library = nil;
      library.device = nil;
      retire(library);
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
static int32_t destroy_pipeline(void *raw, int kind) {
  RZMacPipeline *pipeline = (RZMacPipeline *)lookup(raw, kind);
  if (!pipeline)
    return missing();
  if (pipeline.leases)
    return fail(RZ_BUSY, @"pipeline is leased by a command");
  pipeline.compute = nil;
  pipeline.render = nil;
  pipeline.device = nil;
  retire(pipeline);
  return 0;
}
int32_t rinzu_macos_compute_destroy(void *raw) {
  @autoreleasepool {
    @try {
      return destroy_pipeline(raw, RZ_COMPUTE);
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
int32_t rinzu_macos_render_destroy(void *raw) {
  @autoreleasepool {
    @try {
      return destroy_pipeline(raw, RZ_RENDER);
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
int32_t rinzu_macos_command_destroy(void *raw) {
  @autoreleasepool {
    @try {
      RZMacCommand *command = (RZMacCommand *)lookup(raw, RZ_COMMAND);
      if (!command)
        return missing();
      if (command.state || command.waiterToken)
        return fail(RZ_BUSY, @"wait or abandon command before destroy");
      command.device = nil;
      command.pins = nil;
      command.failure = nil;
      retire(command);
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
static RZMacDevice *owning_device(RZMacHandle *handle) {
  switch (handle.kind) {
  case RZ_VIEW:
    return ((RZMacView *)handle).device;
  case RZ_BUFFER:
    return ((RZMacBuffer *)handle).device;
  case RZ_TEXTURE:
    return ((RZMacTexture *)handle).device;
  case RZ_SAMPLER:
    return ((RZMacSampler *)handle).device;
  case RZ_LIBRARY:
    return ((RZMacLibrary *)handle).device;
  case RZ_COMPUTE:
  case RZ_RENDER:
    return ((RZMacPipeline *)handle).device;
  case RZ_COMMAND:
    return ((RZMacCommand *)handle).device;
  default:
    return nil;
  }
}
int32_t rinzu_macos_device_destroy(void *raw) {
  @autoreleasepool {
    @try {
      RZMacDevice *device = (RZMacDevice *)lookup(raw, RZ_DEVICE);
      if (!device)
        return missing();
      for (RZMacHandle *handle in handles.allValues)
        if (!handle.closed && owning_device(handle) == device)
          return fail(RZ_BUSY, @"Device still owns live resources");
      device.queue = nil;
      device.device = nil;
      retire(device);
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}

// Standard widgets share the checked View registry and the Session event queue.
enum { RZ_LABEL = 1, RZ_BUTTON, RZ_CHECKBOX, RZ_TEXT_FIELD, RZ_TEXT_VIEW, RZ_SCROLL_VIEW };
static NSUInteger scalar_count(NSString *text, NSUInteger end) {
  NSUInteger result = 0;
  for (NSUInteger index = 0; index < MIN(end, text.length); ++index) {
    unichar value = [text characterAtIndex:index];
    if (CFStringIsSurrogateHighCharacter(value) && index + 1 < text.length &&
        CFStringIsSurrogateLowCharacter([text characterAtIndex:index + 1]))
      ++index;
    ++result;
  }
  return result;
}
static BOOL utf16_offset(NSString *text, int64_t scalar, NSUInteger *output) {
  if (scalar < 0)
    return NO;
  NSUInteger index = 0;
  while (scalar && index < text.length) {
    unichar value = [text characterAtIndex:index++];
    if (CFStringIsSurrogateHighCharacter(value) && index < text.length &&
        CFStringIsSurrogateLowCharacter([text characterAtIndex:index]))
      ++index;
    --scalar;
  }
  if (scalar)
    return NO;
  *output = index;
  return YES;
}

enum { RZ_KEY_WINDOW, RZ_KEY_READ_ONLY, RZ_KEY_EDITABLE, RZ_KEY_FIND_BAR };
enum {
  RZ_KEY_NOTIFY,
  RZ_KEY_EDIT_BEFORE,
  RZ_KEY_EDIT_AFTER,
  RZ_KEY_MAKE_READ_ONLY,
  RZ_KEY_LEFT,
  RZ_KEY_DOWN_LINE,
  RZ_KEY_UP_LINE,
  RZ_KEY_RIGHT,
  RZ_KEY_LINE_START,
  RZ_KEY_LINE_END,
  RZ_KEY_PAGE_UP,
  RZ_KEY_PAGE_DOWN,
  RZ_KEY_SHOW_FIND,
  RZ_KEY_HIDE_FIND,
  RZ_KEY_FIND_NEXT,
  RZ_KEY_FIND_PREVIOUS
};
enum { RZ_KEY_BLOCK_CARET = 1, RZ_KEY_CONSUME_READ_ONLY = 2, RZ_KEY_ENABLE_FIND = 4 };
static const NSEventModifierFlags text_key_modifiers =
    NSEventModifierFlagShift | NSEventModifierFlagControl | NSEventModifierFlagOption |
    NSEventModifierFlagCommand;

static NSRange text_caret_character(NSTextView *editor, NSUInteger location) {
  NSString *value = editor.string;
  if (location >= value.length)
    return NSMakeRange(value.length, 0);
  NSRange range = [value rangeOfComposedCharacterSequenceAtIndex:location];
  if ([NSCharacterSet.newlineCharacterSet
          characterIsMember:[value characterAtIndex:range.location]])
    range.length = 0;
  return range;
}

static void text_caret(NSTextView *editor, NSUInteger location, BOOL block) {
  NSRange range = block ? text_caret_character(editor, location)
                        : NSMakeRange(MIN(location, editor.string.length), 0);
  editor.selectedRange = range;
  [editor scrollRangeToVisible:range];
}

static void text_editable(RZMacView *view, BOOL editable, BOOL append) {
  NSTextView *editor = (NSTextView *)view.view;
  NSUInteger location = editor.selectedRange.location;
  if (append)
    location = NSMaxRange(text_caret_character(editor, location));
  view.textEditable = editable;
  editor.editable = view.enabled && editable;
  text_caret(editor, location, !editable && (view.textKeyFlags & RZ_KEY_BLOCK_CARET));
}

static void text_key_perform(RZMacView *view, int64_t command) {
  NSTextView *editor = (NSTextView *)view.view;
  if (command == RZ_KEY_NOTIFY)
    return;
  if (command <= RZ_KEY_MAKE_READ_ONLY) {
    text_editable(view, command != RZ_KEY_MAKE_READ_ONLY, command == RZ_KEY_EDIT_AFTER);
    return;
  }
  if (command >= RZ_KEY_SHOW_FIND) {
    const NSTextFinderAction actions[] = {
        NSTextFinderActionShowFindInterface, NSTextFinderActionHideFindInterface,
        NSTextFinderActionNextMatch, NSTextFinderActionPreviousMatch};
    NSMenuItem *item = [NSMenuItem new];
    item.tag = actions[command - RZ_KEY_SHOW_FIND];
    [editor performTextFinderAction:item];
    if (command == RZ_KEY_HIDE_FIND)
      [editor.window makeFirstResponder:editor];
    return;
  }
  const SEL motions[] = {
    @selector(moveLeft:),
    @selector(moveDown:),
    @selector(moveUp:),
    @selector(moveRight:),
    @selector(moveToBeginningOfLine:),
    @selector(moveToEndOfLine:),
    @selector(pageUp:),
    @selector(pageDown:)
  };
  NSUInteger location = editor.selectedRange.location;
  BOOL readOnly = !editor.editable;
  if (readOnly && (command == RZ_KEY_DOWN_LINE || command == RZ_KEY_UP_LINE)) {
    // Plain up/down scrolls a read-only text view. Use the moving end of the selection.
    BOOL down = command == RZ_KEY_DOWN_LINE;
    BOOL updating = view.updating;
    view.updating = YES;
    @try {
      editor.selectedRange = NSMakeRange(location, 0);
      [editor doCommandBySelector:down ? @selector(moveDownAndModifySelection:)
                                       : @selector(moveUpAndModifySelection:)];
      NSRange selection = editor.selectedRange;
      location = down ? NSMaxRange(selection) : selection.location;
    } @finally {
      view.updating = updating;
    }
  } else {
    text_caret(editor, location, NO);
    [editor doCommandBySelector:motions[command - RZ_KEY_LEFT]];
    location = editor.selectedRange.location;
  }
  text_caret(editor, location, readOnly && (view.textKeyFlags & RZ_KEY_BLOCK_CARET));
}

// The window decides before AppKit dispatches to the editor, find bar, or IME.
// Applying the operation here keeps the following keystroke in the new state.
static BOOL route_text_key(RZMacWindow *window, NSEvent *event) {
  RZMacView *view = window.textKeyView;
  if (!view || view.closed || !view.enabled || !accepting(view) ||
      event.type != NSEventTypeKeyDown || event.window != window.window ||
      view.view.window != window.window || view.view.hiddenOrHasHiddenAncestor)
    return NO;
  NSTextView *editor = (NSTextView *)view.view;
  NSResponder *responder = window.window.firstResponder;
  if (editor.hasMarkedText ||
      ([responder isKindOfClass:NSTextView.class] && ((NSTextView *)responder).hasMarkedText))
    return NO;

  int64_t context = RZ_KEY_WINDOW;
  if ((view.textKeyFlags & RZ_KEY_ENABLE_FIND) && editor.enclosingScrollView.findBarVisible)
    context = RZ_KEY_FIND_BAR;
  else if (responder == editor)
    context = editor.editable ? RZ_KEY_EDITABLE : RZ_KEY_READ_ONLY;

  NSString *key = event.charactersIgnoringModifiers;
  NSEventModifierFlags modifiers = event.modifierFlags & text_key_modifiers;
  NSArray *match = nil;
  for (NSArray *binding in view.textKeys) {
    if (![binding[0] isEqualToString:key] || [binding[1] unsignedLongLongValue] != modifiers)
      continue;
    int64_t bindingContext = [binding[2] longLongValue];
    if (bindingContext == context) {
      match = binding;
      break;
    }
    if (bindingContext == RZ_KEY_WINDOW)
      match = binding;
  }
  if (!match)
    return context == RZ_KEY_READ_ONLY && (view.textKeyFlags & RZ_KEY_CONSUME_READ_ONLY) &&
           !(modifiers & ~NSEventModifierFlagShift) && event.keyCode != 48;

  text_key_perform(view, [match[3] longLongValue]);
  int64_t action = [match[4] longLongValue];
  if (action && !event.isARepeat) {
    struct MacEvent delivered = view_event(view, RZ_ACTION);
    delivered.action = action;
    [view.owner enqueue:delivered];
  }
  return YES;
}

static BOOL input_integer(id value, int64_t minimum, int64_t maximum);

int32_t rinzu_macos_text_view_keys(void *raw, const uint8_t *bytes, size_t length, int64_t flags) {
  @autoreleasepool {
    @try {
      RZMacView *view = (RZMacView *)lookup(raw, RZ_VIEW);
      if (!view)
        return missing();
      if (view.widgetKind != RZ_TEXT_VIEW || !bytes || length > 16384 || flags < 0 || flags > 7)
        return fail(RZ_ARGUMENT, @"invalid text key bindings");
      NSTextView *editor = (NSTextView *)view.view;
      RZMacWindow *window = view_window(view);
      if (!accepting(view) || editor.hasMarkedText)
        return fail(RZ_BUSY, @"TextView is closing or composing text");
      id value = [NSJSONSerialization JSONObjectWithData:[NSData dataWithBytes:bytes length:length]
                                                 options:0
                                                   error:NULL];
      if (![value isKindOfClass:NSArray.class] || [value count] > 128)
        return fail(RZ_ARGUMENT, @"expected up to 128 text key bindings");
      NSMutableSet *chords = [NSMutableSet set];
      for (id row in value) {
        if (![row isKindOfClass:NSArray.class] || [row count] != 5)
          return fail(RZ_ARGUMENT, @"invalid text key binding");
        NSArray *binding = row;
        NSString *key = binding[0];
        if (![key isKindOfClass:NSString.class] || key.length > 2 ||
            scalar_count(key, key.length) != 1 ||
            !input_integer(binding[1], 0, text_key_modifiers) ||
            ([binding[1] unsignedLongLongValue] & ~text_key_modifiers) ||
            !input_integer(binding[2], RZ_KEY_WINDOW, RZ_KEY_FIND_BAR) ||
            !input_integer(binding[3], RZ_KEY_NOTIFY, RZ_KEY_FIND_PREVIOUS) ||
            !input_integer(binding[4], 0, INT64_MAX) ||
            (([binding[2] longLongValue] == RZ_KEY_FIND_BAR ||
              [binding[3] longLongValue] >= RZ_KEY_SHOW_FIND) &&
             !(flags & RZ_KEY_ENABLE_FIND)))
          return fail(RZ_ARGUMENT, @"invalid text key binding value");
        NSArray *chord = @[ binding[0], binding[1], binding[2] ];
        if ([chords containsObject:chord])
          return fail(RZ_ARGUMENT, @"duplicate text key binding");
        [chords addObject:chord];
      }
      BOOL intercepts = [value count] || (flags & RZ_KEY_CONSUME_READ_ONLY);
      if (intercepts && (!window || editor.window != window.window))
        return fail(RZ_ARGUMENT, @"attach the TextView to a Window before binding keys");
      if (intercepts && window.textKeyView && window.textKeyView != view &&
          window.textKeyView.view.window == window.window)
        return fail(RZ_BUSY, @"Window already has a text key target");
      if ((flags & RZ_KEY_ENABLE_FIND) && !editor.enclosingScrollView)
        return fail(RZ_ARGUMENT, @"the find bar requires a ScrollView");
      if (!(flags & RZ_KEY_ENABLE_FIND) && editor.enclosingScrollView.findBarVisible)
        text_key_perform(view, RZ_KEY_HIDE_FIND);
      editor.usesFindBar = (flags & RZ_KEY_ENABLE_FIND) != 0;
      editor.incrementalSearchingEnabled = editor.usesFindBar;
      view.textKeys = value;
      view.textKeyFlags = (NSUInteger)flags;
      if (intercepts)
        window.textKeyView = view;
      else if (window.textKeyView == view)
        window.textKeyView = nil;
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}

int32_t rinzu_macos_text_view_editable(void *raw, _Bool editable) {
  @autoreleasepool {
    @try {
      RZMacView *view = (RZMacView *)lookup(raw, RZ_VIEW);
      if (!view)
        return missing();
      if (view.widgetKind != RZ_TEXT_VIEW)
        return fail(RZ_ARGUMENT, @"editability requires a TextView");
      if (!accepting(view) || ((NSTextView *)view.view).hasMarkedText)
        return fail(RZ_BUSY, @"TextView is closing or composing text");
      if (view.textEditable != editable)
        text_editable(view, editable, NO);
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}

int32_t rinzu_macos_text_view_is_editable(void *raw) {
  @autoreleasepool {
    RZMacView *view = (RZMacView *)lookup(raw, RZ_VIEW);
    if (!view)
      return missing();
    if (view.widgetKind != RZ_TEXT_VIEW)
      return fail(RZ_ARGUMENT, @"editability requires a TextView");
    return ((NSTextView *)view.view).editable;
  }
}

static NSString *widget_string(RZMacView *view) {
  switch (view.widgetKind) {
  case RZ_LABEL:
  case RZ_TEXT_FIELD:
    return ((NSTextField *)view.view).stringValue;
  case RZ_BUTTON:
  case RZ_CHECKBOX:
    return ((NSButton *)view.view).title;
  case RZ_TEXT_VIEW:
    return ((NSTextView *)view.view).string;
  default:
    return nil;
  }
}
static NSTextView *text_editor(RZMacView *view) {
  if (view.widgetKind == RZ_TEXT_VIEW)
    return (NSTextView *)view.view;
  if (view.widgetKind == RZ_TEXT_FIELD)
    return (NSTextView *)((NSTextField *)view.view).currentEditor;
  return nil;
}
static struct MacSelection widget_selection(RZMacView *view) {
  NSString *text = widget_string(view);
  NSTextView *editor = text_editor(view);
  NSRange range = editor ? editor.selectedRange : NSMakeRange(0, 0);
  if (range.location == NSNotFound || range.location > text.length)
    range = NSMakeRange(0, 0);
  range.length = MIN(range.length, text.length - range.location);
  return (struct MacSelection){(int64_t)scalar_count(text, range.location),
                               (int64_t)scalar_count(text, NSMaxRange(range))};
}
static void widget_text_event(RZMacView *view, int kind) {
  if (view.updating || !view.enabled || view.closed)
    return;
  NSString *text = widget_string(view);
  if ([text lengthOfBytesUsingEncoding:NSUTF8StringEncoding] > RZ_TEXT_LIMIT) {
    [view.owner enqueue:view_event(view, RZ_INPUT_LIMIT)];
    return;
  }
  NSData *bytes = [text dataUsingEncoding:NSUTF8StringEncoding];
  if (!bytes)
    _Exit(70);
  struct MacEvent event = view_event(view, kind);
  event.flags = (view.marking || text_editor(view).hasMarkedText) ? 1 : 0;
  struct MacSelection selection = widget_selection(view);
  event.selectionStart = selection.start;
  event.selectionEnd = selection.end;
  [view.owner enqueue:event text:bytes];
}
@interface RZMacTextView : NSTextView
@property(nonatomic, weak) RZMacView *control;
@end
@implementation RZMacTextView
- (void)setMarkedText:(id)value
        selectedRange:(NSRange)selection
     replacementRange:(NSRange)replacement {
  BOOL before = self.control.marking;
  self.control.marking = YES;
  @try {
    [super setMarkedText:value selectedRange:selection replacementRange:replacement];
  } @finally {
    self.control.marking = before;
  }
}
- (void)insertText:(id)value replacementRange:(NSRange)replacement {
  BOOL composing = self.hasMarkedText;
  [super insertText:value replacementRange:replacement];
  if (composing && !self.hasMarkedText)
    widget_text_event(self.control, RZ_TEXT_CHANGED);
}
- (void)unmarkText {
  BOOL composing = self.hasMarkedText;
  [super unmarkText];
  if (composing)
    widget_text_event(self.control, RZ_TEXT_CHANGED);
}
- (BOOL)shouldChangeTextInRange:(NSRange)range replacementString:(NSString *)replacement {
  if (!self.control.enabled)
    return NO;
  if (replacement && [[self.string stringByReplacingCharactersInRange:range withString:replacement]
                         lengthOfBytesUsingEncoding:NSUTF8StringEncoding] > RZ_TEXT_LIMIT) {
    [self.control.owner enqueue:view_event(self.control, RZ_INPUT_LIMIT)];
    return NO;
  }
  return [super shouldChangeTextInRange:range replacementString:replacement];
}
- (void)undo:(id)sender {
  (void)sender;
  if (self.isFieldEditor || self.allowsUndo) {
    [self.undoManager undo];
    return;
  }
  struct MacEvent event = view_event(self.control, RZ_ACTION);
  event.action = -1;
  [self.control.owner enqueue:event];
}
- (void)redo:(id)sender {
  (void)sender;
  if (self.isFieldEditor || self.allowsUndo) {
    [self.undoManager redo];
    return;
  }
  struct MacEvent event = view_event(self.control, RZ_ACTION);
  event.action = -2;
  [self.control.owner enqueue:event];
}
@end
@implementation RZMacView (Widgets)
- (void)scrolled:(NSNotification *)notification {
  (void)notification;
  if (self.closed)
    return;
  NSRect bounds = ((NSScrollView *)self.view).contentView.bounds;
  struct MacEvent event = view_event(self, RZ_SCROLL);
  event.x = bounds.origin.x;
  event.y = bounds.origin.y;
  event.width = bounds.size.width;
  event.height = bounds.size.height;
  event.deltaX = bounds.origin.x - self.scrollOrigin.x;
  event.deltaY = bounds.origin.y - self.scrollOrigin.y;
  event.flags = 2;
  self.scrollOrigin = bounds.origin;
  [self.owner enqueue:event];
}
- (void)activated:(id)sender {
  (void)sender;
  if (!self.enabled || self.closed)
    return;
  struct MacEvent event = view_event(self, RZ_ACTION);
  event.action = self.action;
  event.value = self.widgetKind == RZ_CHECKBOX
                    ? (((NSButton *)self.view).state == NSControlStateValueOn)
                    : 1.0;
  [self.owner enqueue:event];
}
- (void)textDidChange:(NSNotification *)notification {
  (void)notification;
  widget_text_event(self, RZ_TEXT_CHANGED);
}
- (void)textViewDidChangeSelection:(NSNotification *)notification {
  (void)notification;
  widget_text_event(self, RZ_SELECTION_CHANGED);
}
- (void)controlTextDidChange:(NSNotification *)notification {
  (void)notification;
  widget_text_event(self, RZ_TEXT_CHANGED);
}
- (BOOL)textView:(NSTextView *)view
    shouldChangeTextInRange:(NSRange)range
          replacementString:(NSString *)replacement {
  if (!self.enabled)
    return NO;
  if (replacement && [[[view string] stringByReplacingCharactersInRange:range
                                                             withString:replacement]
                         lengthOfBytesUsingEncoding:NSUTF8StringEncoding] > RZ_TEXT_LIMIT) {
    [self.owner enqueue:view_event(self, RZ_INPUT_LIMIT)];
    return NO;
  }
  return YES;
}
@end
static int64_t widget_create(void *raw, RZMacWindow *scope, int32_t kind, const uint8_t *bytes,
                             size_t length, const struct MacRect *rect, int64_t action) {
  @autoreleasepool {
    @try {
      RZMacSession *session = (RZMacSession *)lookup(raw, RZ_SESSION);
      if (!session)
        return missing();
      if (!accepting(session))
        return fail(RZ_BUSY, @"Session is closing");
      NSString *title = text(bytes, length);
      if (!title || length > RZ_TEXT_LIMIT || !rect_valid(rect) || kind < RZ_LABEL ||
          kind > RZ_SCROLL_VIEW || action < 0)
        return fail(RZ_ARGUMENT, @"invalid widget kind, text, frame or action");
      RZMacView *view = [RZMacView new];
      view.enabled = YES;
      view.widgetKind = kind;
      view.scopeWindow = scope;
      view.action = action;
      int64_t identity = publish(view, RZ_VIEW, session);
      switch (kind) {
      case RZ_LABEL:
        view.view = [NSTextField labelWithString:title];
        break;
      case RZ_BUTTON:
      case RZ_CHECKBOX: {
        NSButton *button = [NSButton buttonWithTitle:title
                                              target:view
                                              action:@selector(activated:)];
        if (kind == RZ_CHECKBOX)
          [button setButtonType:NSButtonTypeSwitch];
        view.view = button;
        break;
      }
      case RZ_TEXT_FIELD: {
        NSTextField *field = [NSTextField new];
        field.stringValue = title;
        field.delegate = view;
        field.target = view;
        field.action = @selector(activated:);
        RZMacTextView *editor = [[RZMacTextView alloc] initWithFrame:NSZeroRect];
        if (!editor)
          _Exit(70);
        editor.fieldEditor = YES;
        editor.control = view;
        view.fieldEditor = editor;
        view.view = field;
        break;
      }
      case RZ_TEXT_VIEW: {
        RZMacTextView *editor = [RZMacTextView new];
        view.textEditable = editor.editable;
        editor.control = view;
        editor.delegate = view;
        editor.richText = NO;
        editor.allowsUndo = NO;
        editor.font = [NSFont monospacedSystemFontOfSize:13 weight:NSFontWeightRegular];
        editor.automaticQuoteSubstitutionEnabled = NO;
        editor.automaticDashSubstitutionEnabled = NO;
        editor.automaticTextReplacementEnabled = NO;
        editor.verticallyResizable = NO;
        editor.horizontallyResizable = NO;
        editor.autoresizingMask = NSViewWidthSizable;
        editor.textContainer.widthTracksTextView = YES;
        editor.textContainer.containerSize = NSMakeSize(rect->width, CGFLOAT_MAX);
        view.updating = YES;
        editor.string = title;
        view.updating = NO;
        view.view = editor;
        break;
      }
      case RZ_SCROLL_VIEW: {
        NSScrollView *scroll = [NSScrollView new];
        scroll.hasVerticalScroller = YES;
        scroll.borderType = NSBezelBorder;
        view.view = scroll;
        scroll.contentView.postsBoundsChangedNotifications = YES;
        [[NSNotificationCenter defaultCenter] addObserver:view
                                                 selector:@selector(scrolled:)
                                                     name:NSViewBoundsDidChangeNotification
                                                   object:scroll.contentView];
        break;
      }
      default:
        _Exit(86);
      }
      if (!view.view)
        _Exit(70);
      view.view.frame = nsrect(rect);
      return identity;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
int64_t rinzu_macos_widget_create(void *raw, int32_t kind, const uint8_t *bytes, size_t length,
                                  const struct MacRect *rect, int64_t action) {
  return widget_create(raw, nil, kind, bytes, length, rect, action);
}
int64_t rinzu_macos_widget_scoped(void *raw, int32_t kind, const uint8_t *bytes, size_t length,
                                  const struct MacRect *rect, int64_t action) {
  @autoreleasepool {
    RZMacWindow *window = (RZMacWindow *)lookup(raw, RZ_WINDOW);
    if (window && !accepting(window))
      return fail(RZ_BUSY, @"Window scope is closing");
    return window
               ? widget_create(reference(window.owner), window, kind, bytes, length, rect, action)
               : missing();
  }
}
int32_t rinzu_macos_widget_set_text(void *raw, const uint8_t *bytes, size_t length) {
  @autoreleasepool {
    @try {
      RZMacView *view = (RZMacView *)lookup(raw, RZ_VIEW);
      if (!view)
        return missing();
      NSString *value = text(bytes, length), *previous = widget_string(view);
      if (!value || !previous || length > RZ_TEXT_LIMIT)
        return fail(RZ_ARGUMENT, @"widget does not accept this text");
      if ([previous isEqualToString:value])
        return 0;
      if (text_editor(view).hasMarkedText)
        return fail(RZ_BUSY, @"text composition is active; defer programmatic replacement");
      view.updating = YES;
      @try {
        if (view.widgetKind == RZ_TEXT_VIEW)
          ((NSTextView *)view.view).string = value;
        else if (view.widgetKind == RZ_BUTTON || view.widgetKind == RZ_CHECKBOX)
          ((NSButton *)view.view).title = value;
        else
          ((NSTextField *)view.view).stringValue = value;
      } @finally {
        view.updating = NO;
      }
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
int32_t rinzu_macos_widget_snapshot(void *raw, int64_t token) {
  @autoreleasepool {
    @try {
      RZMacView *view = (RZMacView *)lookup(raw, RZ_VIEW);
      if (!view)
        return missing();
      NSString *value = widget_string(view);
      if (!value || token <= 0 || token > next_waiter)
        return fail(RZ_ARGUMENT, @"widget has no text or invalid snapshot identity");
      if (view.snapshotToken)
        return fail(RZ_BUSY, @"widget already has a text reader");
      if ([value lengthOfBytesUsingEncoding:NSUTF8StringEncoding] > RZ_TEXT_LIMIT)
        return fail(RZ_ARGUMENT, @"widget text exceeds snapshot limit");
      view.snapshotToken = token;
      ++view.leases;
      view.snapshotData = [value dataUsingEncoding:NSUTF8StringEncoding];
      if (!view.snapshotData)
        _Exit(70);
      view->textSnapshot = (rinzu_native_byte_array_t){.data = (uint8_t *)view.snapshotData.bytes,
                                                       .length = view.snapshotData.length};
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
_Bool rinzu_macos_widget_snapshot_owned(void *raw, int64_t token) {
  @autoreleasepool {
    RZMacView *view = (RZMacView *)lookup(raw, RZ_VIEW);
    return view && token > 0 && view.snapshotToken == token;
  }
}
const rinzu_native_byte_array_t *rinzu_macos_widget_bytes(void *raw, int64_t token) {
  @autoreleasepool {
    RZMacView *view = (RZMacView *)lookup(raw, RZ_VIEW);
    return view && token > 0 && view.snapshotToken == token ? &view->textSnapshot : NULL;
  }
}
int32_t rinzu_macos_widget_snapshot_finish(void *raw, int64_t token) {
  @autoreleasepool {
    RZMacView *view = (RZMacView *)lookup(raw, RZ_VIEW);
    if (!view)
      return missing();
    if (token <= 0 || view.snapshotToken != token)
      return fail(RZ_BUSY, @"widget snapshot identity mismatch");
    view.snapshotData = nil;
    view.snapshotToken = 0;
    --view.leases;
    view->textSnapshot = (rinzu_native_byte_array_t){0};
    return 0;
  }
}
int32_t rinzu_macos_widget_state(void *raw, struct MacWidgetState *output) {
  @autoreleasepool {
    @try {
      RZMacView *view = (RZMacView *)lookup(raw, RZ_VIEW);
      if (!view)
        return missing();
      if (!output)
        return fail(RZ_ARGUMENT, @"missing widget state output");
      *output = (struct MacWidgetState){.enabled = view.enabled, .hidden = view.view.hidden};
      if (view.widgetKind == RZ_CHECKBOX)
        output->value = ((NSButton *)view.view).state == NSControlStateValueOn;
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
int32_t rinzu_macos_widget_value(void *raw, double value) {
  @autoreleasepool {
    @try {
      RZMacView *view = (RZMacView *)lookup(raw, RZ_VIEW);
      if (!view)
        return missing();
      if (view.widgetKind != RZ_CHECKBOX || (value != 0 && value != 1))
        return fail(RZ_ARGUMENT, @"widget does not accept this value");
      ((NSButton *)view.view).state = value ? NSControlStateValueOn : NSControlStateValueOff;
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
int32_t rinzu_macos_view_enabled(void *raw, _Bool enabled) {
  @autoreleasepool {
    @try {
      RZMacView *view = (RZMacView *)lookup(raw, RZ_VIEW);
      if (!view)
        return missing();
      view.enabled = enabled;
      if ([view.view isKindOfClass:[NSControl class]])
        ((NSControl *)view.view).enabled = enabled;
      if (view.dataController)
        view.dataController.table.enabled = enabled;
      if (view.widgetKind == RZ_TEXT_VIEW)
        ((NSTextView *)view.view).editable = enabled && view.textEditable;
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
int32_t rinzu_macos_view_hidden(void *raw, _Bool hidden) {
  @autoreleasepool {
    @try {
      RZMacView *view = (RZMacView *)lookup(raw, RZ_VIEW);
      if (!view)
        return missing();
      view.view.hidden = hidden;
      for (RZMacHandle *handle in handles.allValues)
        if (handle.kind == RZ_FRAME_CLOCK && handle.owner == view.owner)
          refresh_frame((RZMacFrameClock *)handle, YES);
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
int32_t rinzu_macos_view_focus(void *raw) {
  @autoreleasepool {
    @try {
      RZMacView *view = (RZMacView *)lookup(raw, RZ_VIEW);
      if (!view)
        return missing();
      NSView *target = view.dataController ? view.dataController.table : view.view;
      return [view.view.window makeFirstResponder:target]
                 ? 0
                 : fail(RZ_ARGUMENT, @"view cannot receive focus");
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
int32_t rinzu_macos_text_selection(void *raw, struct MacSelection *output) {
  @autoreleasepool {
    @try {
      RZMacView *view = (RZMacView *)lookup(raw, RZ_VIEW);
      if (!view)
        return missing();
      if (!output || (view.widgetKind != RZ_TEXT_VIEW && view.widgetKind != RZ_TEXT_FIELD))
        return fail(RZ_ARGUMENT, @"selection requires a text widget and output");
      *output = widget_selection(view);
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
int32_t rinzu_macos_text_select(void *raw, int64_t start, int64_t end) {
  @autoreleasepool {
    @try {
      RZMacView *view = (RZMacView *)lookup(raw, RZ_VIEW);
      if (!view)
        return missing();
      if (view.widgetKind != RZ_TEXT_VIEW && view.widgetKind != RZ_TEXT_FIELD)
        return fail(RZ_ARGUMENT, @"selection requires a text widget");
      NSString *value = widget_string(view);
      NSUInteger from, to;
      if (end < start || !utf16_offset(value, start, &from) || !utf16_offset(value, end, &to))
        return fail(RZ_ARGUMENT, @"invalid Unicode scalar selection");
      NSTextView *editor = text_editor(view);
      if (!editor)
        return fail(RZ_BUSY, @"TextField must have focus before selection");
      if (editor.hasMarkedText)
        return fail(RZ_BUSY, @"text composition is active");
      view.updating = YES;
      @try {
        editor.selectedRange = NSMakeRange(from, to - from);
      } @finally {
        view.updating = NO;
      }
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
int32_t rinzu_macos_scroll_content(void *raw, void *child_raw) {
  @autoreleasepool {
    @try {
      RZMacView *scroll = (RZMacView *)lookup(raw, RZ_VIEW);
      RZMacView *child = (RZMacView *)lookup(child_raw, RZ_VIEW);
      if (!scroll || !child)
        return missing();
      if (scroll.widgetKind != RZ_SCROLL_VIEW || scroll.owner != child.owner || child.rootWindow ||
          scroll == child || descendant(scroll, child))
        return fail(RZ_ARGUMENT, @"invalid ScrollView content");
      if (view_busy(scroll) || view_busy(child))
        return fail(RZ_BUSY, @"scroll content is leased");
      for (RZMacHandle *handle in handles.allValues)
        if (handle.kind == RZ_VIEW && ((RZMacView *)handle).parent == scroll)
          ((RZMacView *)handle).parent = nil;
      child.parent = scroll;
      if (scroll.scopeWindow)
        for (RZMacHandle *handle in handles.allValues)
          if (handle.kind == RZ_VIEW && descendant((RZMacView *)handle, child))
            ((RZMacView *)handle).scopeWindow = scroll.scopeWindow;
      NSScrollView *native = (NSScrollView *)scroll.view;
      native.documentView = child.view;
      if (child.widgetKind == RZ_TEXT_VIEW) {
        NSTextView *editor = (NSTextView *)child.view;
        editor.verticallyResizable = YES;
        editor.minSize = NSMakeSize(0, native.contentSize.height);
        editor.frame = NSMakeRect(0, 0, native.contentSize.width,
                                  MAX(editor.frame.size.height, native.contentSize.height));
        editor.textContainer.containerSize = NSMakeSize(native.contentSize.width, CGFLOAT_MAX);
        // Fit text that was loaded before vertical resizing was enabled.
        [editor sizeToFit];
      }
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}

int32_t rinzu_macos_view_autoresizing(void *raw, int64_t mask) {
  @autoreleasepool {
    @try {
      RZMacView *view = (RZMacView *)lookup(raw, RZ_VIEW);
      if (!view)
        return missing();
      if (mask < 0 || mask > 63)
        return fail(RZ_ARGUMENT, @"invalid autoresizing mask");
      view.view.autoresizingMask = (NSAutoresizingMaskOptions)mask;
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
static SEL standard_command(int32_t command) {
  switch (command) {
  case 1:
    return @selector(cut:);
  case 2:
    return @selector(copy:);
  case 3:
    return @selector(paste:);
  case 4:
    return @selector(selectAll:);
  case 5:
    return @selector(undo:);
  case 6:
    return @selector(redo:);
  case 7:
    return @selector(terminate:);
  default:
    return NULL;
  }
}
@implementation RZMacMenu
- (void)activated:(NSMenuItem *)sender {
  if (self.closed || !self.scopeWindow || !sender.enabled || !self.owner.running)
    return;
  RZMacWindow *target = self.scopeWindow;
  for (RZMacMenu *root = self; root; root = root.parent)
    if (root == self.owner.sharedMenu) {
      target = self.owner.activeWindow;
      break;
    }
  [self.owner enqueue:(struct MacEvent){
                          .kind = RZ_ACTION, .windowId = target.identity, .action = sender.tag}];
}
@end
int64_t rinzu_macos_menu_create(void *raw, const uint8_t *bytes, size_t length) {
  @autoreleasepool {
    @try {
      RZMacWindow *window = (RZMacWindow *)lookup(raw, RZ_WINDOW);
      if (!window)
        return missing();
      NSString *title = text(bytes, length);
      if (!accepting(window) || !title || length > RZ_TEXT_LIMIT)
        return fail(RZ_ARGUMENT, @"invalid menu title or closing Window");
      RZMacMenu *menu = [RZMacMenu new];
      // Publish the scope before allocating payload, also covering unreceived constructors.
      menu.scopeWindow = window;
      int64_t identity = publish(menu, RZ_MENU, window.owner);
      menu.menu = [[NSMenu alloc] initWithTitle:title];
      menu.menu.autoenablesItems = NO;
      if (!menu.menu)
        _Exit(70);
      return identity;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
void *rinzu_macos_menu(int64_t identity) {
  @autoreleasepool {
    return by_id(identity, RZ_MENU);
  }
}
int32_t rinzu_macos_menu_item(void *raw, const uint8_t *bytes, size_t length,
                              const uint8_t *keyBytes, size_t keyLength, int64_t modifiers,
                              int64_t action, int32_t standard) {
  @autoreleasepool {
    @try {
      RZMacMenu *menu = (RZMacMenu *)lookup(raw, RZ_MENU);
      if (!menu)
        return missing();
      NSString *title = text(bytes, length), *key = text(keyBytes, keyLength);
      int64_t supported = NSEventModifierFlagCommand | NSEventModifierFlagShift |
                          NSEventModifierFlagControl | NSEventModifierFlagOption;
      SEL selector = standard ? standard_command(standard) : @selector(activated:);
      if (!accepting(menu) || !title || length > RZ_TEXT_LIMIT || !key || key.length > 8 ||
          modifiers < 0 || (modifiers & ~supported) || !selector ||
          menu.menu.numberOfItems >= RZ_EVENT_LIMIT)
        return fail(RZ_ARGUMENT, @"invalid menu item, shortcut or item limit");
      if (!standard)
        for (NSMenuItem *item in menu.menu.itemArray)
          if (item.target == menu && item.tag == action)
            return fail(RZ_ARGUMENT, @"duplicate command identity in menu");
      NSMenuItem *item = [[NSMenuItem alloc] initWithTitle:title action:selector keyEquivalent:key];
      if (!item)
        _Exit(70);
      item.keyEquivalentModifierMask = (NSEventModifierFlags)modifiers;
      item.target = standard ? nil : menu;
      item.tag = action;
      [menu.menu addItem:item];
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
int32_t rinzu_macos_menu_submenu(void *raw, void *childRaw) {
  @autoreleasepool {
    @try {
      RZMacMenu *parent = (RZMacMenu *)lookup(raw, RZ_MENU);
      RZMacMenu *child = (RZMacMenu *)lookup(childRaw, RZ_MENU);
      if (!parent || !child)
        return missing();
      if (!accepting(parent) || parent.scopeWindow != child.scopeWindow || child.parent ||
          child.scopeWindow.menu == child || parent.menu.numberOfItems >= RZ_EVENT_LIMIT)
        return fail(RZ_ARGUMENT, @"submenu must be detached and belong to the same Window");
      for (RZMacMenu *cursor = parent; cursor; cursor = cursor.parent)
        if (cursor == child)
          return fail(RZ_ARGUMENT, @"cyclic submenu");
      NSMenuItem *item = [[NSMenuItem alloc] initWithTitle:child.menu.title
                                                    action:NULL
                                             keyEquivalent:@""];
      if (!item)
        _Exit(70);
      item.submenu = child.menu;
      [parent.menu addItem:item];
      child.parent = parent;
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
int32_t rinzu_macos_menu_separator(void *raw) {
  @autoreleasepool {
    @try {
      RZMacMenu *menu = (RZMacMenu *)lookup(raw, RZ_MENU);
      if (!menu)
        return missing();
      if (!accepting(menu) || menu.menu.numberOfItems >= RZ_EVENT_LIMIT)
        return fail(RZ_ARGUMENT, @"menu item limit or closing Window");
      [menu.menu addItem:[NSMenuItem separatorItem]];
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
int32_t rinzu_macos_menu_state(void *raw, int64_t action, _Bool enabled, _Bool checked) {
  @autoreleasepool {
    @try {
      RZMacMenu *menu = (RZMacMenu *)lookup(raw, RZ_MENU);
      if (!menu)
        return missing();
      for (NSMenuItem *item in menu.menu.itemArray) {
        if (item.target != menu || item.tag != action)
          continue;
        item.enabled = enabled;
        item.state = checked ? NSControlStateValueOn : NSControlStateValueOff;
        return 0;
      }
      return fail(RZ_ARGUMENT, @"command identity not in menu");
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
int32_t rinzu_macos_menu_destroy(void *raw) {
  @autoreleasepool {
    @try {
      RZMacMenu *menu = (RZMacMenu *)lookup(raw, RZ_MENU);
      if (!menu)
        return missing();
      close_menu(menu);
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
int32_t rinzu_macos_window_menu(void *raw, void *menuRaw) {
  @autoreleasepool {
    @try {
      RZMacWindow *window = (RZMacWindow *)lookup(raw, RZ_WINDOW);
      RZMacMenu *menu = (RZMacMenu *)lookup(menuRaw, RZ_MENU);
      if (!window || !menu)
        return missing();
      if (!accepting(window) || menu.scopeWindow != window || menu.parent)
        return fail(RZ_ARGUMENT, @"main menu must be a root of this Window");
      window.menu = menu;
      refresh_menu(window.owner);
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
int32_t rinzu_macos_window_command(void *raw, int32_t command) {
  @autoreleasepool {
    @try {
      RZMacWindow *window = (RZMacWindow *)lookup(raw, RZ_WINDOW);
      if (!window)
        return missing();
      SEL selector = standard_command(command);
      if (!selector)
        return fail(RZ_ARGUMENT, @"unknown standard command");
      if (command == 7) {
        [window.owner enqueue:(struct MacEvent){.kind = RZ_QUIT_REQUESTED}];
        return 0;
      }
      // Explicit targeting must not accidentally edit a different key Window.
      NSResponder *target = window.window.firstResponder;
      while (target && ![target respondsToSelector:selector])
        target = target.nextResponder;
      if (!target)
        return fail(RZ_ARGUMENT, @"Window responder does not handle this command");
      [NSApp sendAction:selector to:target from:nil];
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
int32_t rinzu_macos_view_file_drops(void *raw, int32_t enabled) {
  @autoreleasepool {
    @try {
      RZMacView *control = (RZMacView *)lookup(raw, RZ_VIEW);
      if (!control)
        return missing();
      if (![control.view isKindOfClass:RZMacNativeView.class] || !accepting(control))
        return fail(RZ_ARGUMENT, @"file drops require a live custom view");
      RZMacNativeView *view = (RZMacNativeView *)control.view;
      if (enabled)
        [view registerForDraggedTypes:@[ NSPasteboardTypeFileURL ]];
      else
        [view unregisterDraggedTypes];
      view.acceptsFileDrops = enabled != 0;
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}

// Each representation has a pair of big-endian byte counts, its UTF-8
// pasteboard type and its data. Validate all representations before clearing.
int32_t rinzu_macos_clipboard_items(void *raw, const uint8_t *bytes, size_t length) {
  @autoreleasepool {
    @try {
      RZMacSession *session = (RZMacSession *)lookup(raw, RZ_SESSION);
      if (!session)
        return missing();
      if (!accepting(session) || !bytes || !length || length > RZ_CLIPBOARD_LIMIT + 16 * 264)
        return fail(RZ_ARGUMENT, @"invalid pasteboard data");
      NSPasteboardItem *item = [NSPasteboardItem new];
      size_t i = 0, total = 0;
      while (i < length) {
        if (length - i < 8 || item.types.count >= 16)
          return fail(RZ_ARGUMENT, @"invalid pasteboard header");
        uint32_t sizes[2];
        memcpy(sizes, bytes + i, sizeof(sizes));
        i += sizeof(sizes);
        size_t n = CFSwapInt32BigToHost(sizes[0]), size = CFSwapInt32BigToHost(sizes[1]);
        if (!n || n > 256 || n > length - i || size > length - i - n ||
            size > RZ_CLIPBOARD_LIMIT - total)
          return fail(RZ_ARGUMENT, @"pasteboard bounds");
        NSString *type = text(bytes + i, n);
        i += n;
        if (!type.length || [item.types containsObject:type] ||
            ![item setData:[NSData dataWithBytes:bytes + i length:size] forType:type])
          return fail(RZ_ARGUMENT, @"invalid or duplicate pasteboard type");
        i += size;
        total += size;
      }
      NSPasteboard *pasteboard = session.pasteboard ?: [NSPasteboard generalPasteboard];
      [pasteboard clearContents];
      return [pasteboard writeObjects:@[ item ]] ? 0
                                                 : fail(RZ_EXCEPTION, @"pasteboard write failed");
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}

int32_t rinzu_macos_clipboard_write(void *raw, const uint8_t *bytes, size_t length) {
  @autoreleasepool {
    @try {
      RZMacSession *session = (RZMacSession *)lookup(raw, RZ_SESSION);
      if (!session)
        return missing();
      if (length > RZ_CLIPBOARD_LIMIT || !accepting(session))
        return fail(RZ_ARGUMENT, @"clipboard text exceeds 8 MiB or Session closing");
      NSString *value = text(bytes, length);
      if (!value)
        return fail(RZ_ARGUMENT, @"invalid clipboard text");
      NSPasteboard *pasteboard = session.pasteboard ?: [NSPasteboard generalPasteboard];
      [pasteboard clearContents];
      return [pasteboard setString:value forType:NSPasteboardTypeString]
                 ? 0
                 : fail(RZ_EXCEPTION, @"clipboard write failed");
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
static int32_t pasteboard_snapshot(void *raw, int64_t token, const uint8_t *type, size_t length,
                                   BOOL plain) {
  @autoreleasepool {
    @try {
      RZMacSession *session = (RZMacSession *)lookup(raw, RZ_SESSION);
      if (!session)
        return missing();
      if (token <= 0 || token > next_waiter)
        return fail(RZ_ARGUMENT, @"invalid clipboard snapshot identity");
      if (session.clipboardToken || !accepting(session))
        return fail(RZ_BUSY, @"clipboard reader active or Session closing");
      NSPasteboard *pasteboard = session.pasteboard ?: [NSPasteboard generalPasteboard];
      NSData *data = nil;
      if (plain) {
        NSString *value = [pasteboard stringForType:NSPasteboardTypeString] ?: @"";
        if (value.length > RZ_CLIPBOARD_LIMIT)
          return fail(RZ_ARGUMENT, @"clipboard text exceeds 8 MiB");
        data = [value dataUsingEncoding:NSUTF8StringEncoding];
      } else if (!length) {
        NSArray *types = pasteboard.types ?: @[];
        if (types.count > 256)
          return fail(RZ_ARGUMENT, @"too many pasteboard types");
        data = [NSJSONSerialization dataWithJSONObject:types options:0 error:NULL];
      } else {
        NSString *name = length <= 256 && type ? text(type, length) : nil;
        if (!name.length)
          return fail(RZ_ARGUMENT, @"invalid pasteboard type");
        data = [pasteboard dataForType:name] ?: [NSData data];
      }
      if (!data || data.length > RZ_CLIPBOARD_LIMIT)
        return fail(RZ_ARGUMENT, @"clipboard data exceeds 8 MiB");
      session.clipboardToken = token;
      session.clipboardData = data;
      session->clipboardSnapshot = (rinzu_native_byte_array_t){
          .data = (uint8_t *)session.clipboardData.bytes, .length = session.clipboardData.length};
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
int32_t rinzu_macos_clipboard_snapshot(void *raw, int64_t token) {
  return pasteboard_snapshot(raw, token, NULL, 0, YES);
}
int32_t rinzu_macos_clipboard_data(void *raw, int64_t token, const uint8_t *type, size_t length) {
  return pasteboard_snapshot(raw, token, type, length, NO);
}
_Bool rinzu_macos_clipboard_owned(void *raw, int64_t token) {
  @autoreleasepool {
    RZMacSession *session = (RZMacSession *)lookup(raw, RZ_SESSION);
    return session && token > 0 && session.clipboardToken == token;
  }
}
const rinzu_native_byte_array_t *rinzu_macos_clipboard_bytes(void *raw, int64_t token) {
  @autoreleasepool {
    RZMacSession *session = (RZMacSession *)lookup(raw, RZ_SESSION);
    return session && token > 0 && session.clipboardToken == token ? &session->clipboardSnapshot
                                                                   : NULL;
  }
}
int32_t rinzu_macos_clipboard_finish(void *raw, int64_t token) {
  @autoreleasepool {
    RZMacSession *session = (RZMacSession *)lookup(raw, RZ_SESSION);
    if (!session)
      return missing();
    if (token <= 0 || session.clipboardToken != token)
      return fail(RZ_BUSY, @"clipboard reader does not own snapshot");
    session.clipboardToken = 0;
    session.clipboardData = nil;
    session->clipboardSnapshot = (rinzu_native_byte_array_t){0};
    return 0;
  }
}

static RZMacWindow *scoped_window(RZMacSession *session, int64_t token) {
  for (RZMacHandle *handle in handles.allValues)
    if (handle.kind == RZ_WINDOW && handle.owner == session &&
        ((RZMacWindow *)handle).scopeToken == token)
      return (RZMacWindow *)handle;
  return nil;
}
static BOOL command_uses_window(RZMacCommand *command, RZMacWindow *window) {
  if (!window || !command.state)
    return NO;
  for (RZMacHandle *pin in command.pins)
    if (pin.kind == RZ_VIEW && ((RZMacView *)pin).scopeWindow == window)
      return YES;
  return NO;
}
static RZMacCommand *window_pending_command(void *raw, int64_t token) {
  RZMacSession *session = (RZMacSession *)lookup(raw, RZ_SESSION);
  if (!session)
    return nil;
  RZMacWindow *window = scoped_window(session, token);
  for (RZMacHandle *handle in handles.allValues)
    if (handle.kind == RZ_COMMAND && handle.owner == session &&
        command_uses_window((RZMacCommand *)handle, window))
      return (RZMacCommand *)handle;
  return nil;
}
int32_t rinzu_macos_window_scope_prepare(void *raw, int64_t token) {
  @autoreleasepool {
    RZMacSession *session = (RZMacSession *)lookup(raw, RZ_SESSION);
    if (!session)
      return missing();
    if (token <= 0 || token > next_waiter)
      return fail(RZ_ARGUMENT, @"invalid Window scope identity");
    RZMacWindow *window = scoped_window(session, token);
    if (!window)
      return 0;
    if (window.sheet) {
      window.sheetsStopping = YES;
      cancel_sheet(window.sheet);
      return fail(RZ_BUSY, @"join sheet result before closing Window scope");
    }
    for (RZMacHandle *handle in handles.allValues) {
      if (handle.kind == RZ_VIEW && ((RZMacView *)handle).scopeWindow == window &&
          ((RZMacView *)handle).snapshotToken)
        return fail(RZ_BUSY, @"join text readers before closing Window scope");
      if (handle.kind == RZ_COMMAND && command_uses_window((RZMacCommand *)handle, window) &&
          ((RZMacCommand *)handle).waiterToken)
        return fail(RZ_BUSY, @"join GPU waiters before closing Window scope");
    }
    window.closing = YES;
    return 0;
  }
}
_Bool rinzu_macos_window_scope_has_command(void *raw, int64_t token) {
  @autoreleasepool {
    return window_pending_command(raw, token) != nil;
  }
}
void *rinzu_macos_window_scope_command(void *raw, int64_t token) {
  @autoreleasepool {
    return reference(window_pending_command(raw, token));
  }
}

// Sheets have a separate, Window-owned receipt. They never consume nextEvent
// and their completion blocks retain only native state. A slot survives physical
// dismissal until the Source waiter copies its result and acknowledges it.
static RZMacSheet *owned_sheet(void *raw, int64_t token) {
  RZMacWindow *window = (RZMacWindow *)lookup(raw, RZ_WINDOW);
  return window && token > 0 && window.sheet.token == token ? window.sheet : nil;
}
static void cancel_sheet(RZMacSheet *sheet) {
  if (!sheet || sheet.finished || sheet.dismissIssued)
    return;
  BOOL first = !sheet.cancelRequested;
  sheet.cancelRequested = YES;
  NSWindow *parent = sheet.window.sheetParent;
  if (parent) {
    sheet.dismissIssued = YES;
    @try {
      [parent endSheet:sheet.window returnCode:NSModalResponseCancel];
      // A Source cancellation may run inside a CFRunLoop observer with no
      // further input/timer. Let NSApplication finish the dismissal even when
      // nextEvent would otherwise remain asleep after the observer returns.
      wake_application();
    } @catch (NSException *exception) {
      sheet.dismissIssued = NO;
      @throw exception;
    }
  } else if (first) {
    wake_application();
  }
}
static void drain_sheets(RZMacSession *session) {
  for (RZMacHandle *handle in handles.allValues)
    if (handle.kind == RZ_WINDOW && handle.owner == session)
      cancel_sheet(((RZMacWindow *)handle).sheet);
  while (true) {
    BOOL pending = NO;
    for (RZMacHandle *handle in handles.allValues)
      if (handle.kind == RZ_WINDOW && handle.owner == session && ((RZMacWindow *)handle).sheet &&
          !((RZMacWindow *)handle).sheet.finished)
        pending = YES;
    if (!pending)
      return;
    // Native-only cleanup of already admitted sheets, not a synchronous modal
    // wrapper around a managed callback. Their completion blocks publish done.
    CFRunLoopRunInMode(kCFRunLoopDefaultMode, 0.01, true);
  }
}
static void finish_sheet(RZMacSheet *sheet, int32_t result, NSString *path) {
  if (sheet.finished)
    return;
  if (sheet.cancelRequested) {
    result = 0;
    path = nil;
  }
  if (path) {
    sheet.path = [path dataUsingEncoding:NSUTF8StringEncoding];
    if (!sheet.path)
      _Exit(70);
    if (sheet.path.length > RZ_TEXT_LIMIT) {
      sheet.path = nil;
      result = RZ_ARGUMENT;
      sheet.failure = @"selected path exceeds snapshot limit";
    }
  }
  sheet->snapshot =
      (rinzu_native_byte_array_t){.data = (uint8_t *)sheet.path.bytes, .length = sheet.path.length};
  sheet.result = result;
  sheet.finished = YES;
  // AppKit has completed its dismissal. Drop our panel/alert references before
  // physical publication, which permits the consumer to release this slot.
  sheet.window = nil;
  sheet.payload = nil;
  stop_after_sheets(sheet.parent.owner);
  rinzu_native_completion_v2_publish(&sheet->completion);
}
static BOOL window_composing(RZMacWindow *window) {
  for (RZMacHandle *handle in handles.allValues)
    if (handle.kind == RZ_VIEW && ((RZMacView *)handle).scopeWindow == window &&
        text_editor((RZMacView *)handle).hasMarkedText)
      return YES;
  return NO;
}
static int32_t sheet_admission(RZMacWindow *window, int64_t token) {
  if (!window)
    return missing();
  if (token <= 0 || token > next_waiter)
    return fail(RZ_ARGUMENT, @"invalid sheet identity");
  if (!accepting(window) || window.sheetsStopping || window.sheet || !window.owner.running ||
      window.owner.stopping || window.window.attachedSheet)
    return fail(RZ_BUSY, @"Window has a sheet, is stopping, or has no running application");
  if (window_composing(window))
    return fail(RZ_BUSY, @"finish text composition before presenting a sheet");
  return 0;
}
static RZMacSheet *new_sheet(RZMacWindow *window, int64_t token, NSWindow *native, id payload) {
  RZMacSheet *sheet = [RZMacSheet new];
  if (!sheet || !native || !payload)
    _Exit(70);
  rinzu_native_completion_v2_init(&sheet->completion);
  sheet.token = token;
  sheet.parent = window;
  sheet.window = native;
  sheet.payload = payload;
  window.sheet = sheet;
  return sheet;
}
static int32_t sheet_exception(RZMacWindow *window, NSException *exception) {
  int32_t result = caught(exception);
  RZMacSheet *sheet = window.sheet;
  if (sheet && !sheet.finished) {
    sheet.failure = exception.reason ?: exception.name;
    if (sheet.window.sheetParent)
      cancel_sheet(sheet);
    else
      finish_sheet(sheet, result, nil);
  }
  return result;
}
int32_t rinzu_macos_sheet_ready(void *raw) {
  @autoreleasepool {
    RZMacWindow *window = (RZMacWindow *)lookup(raw, RZ_WINDOW);
    if (!window)
      return missing();
    if (!accepting(window) || window.sheetsStopping || window.owner.stopping ||
        (window.owner.hasRun && !window.owner.running))
      return fail(RZ_BUSY, @"Window or application is stopping");
    return window.owner.running ? 1 : 0;
  }
}
static NSArray<NSString *> *sheet_strings(const uint8_t *bytes, size_t length, NSUInteger max_count,
                                          NSUInteger max_string) {
  if (!bytes || !length || length > RZ_TEXT_LIMIT)
    return nil;
  id value = [NSJSONSerialization JSONObjectWithData:[NSData dataWithBytes:bytes length:length]
                                             options:0
                                               error:NULL];
  if (![value isKindOfClass:NSArray.class] || [value count] > max_count)
    return nil;
  for (id item in value) {
    NSString *string = [item isKindOfClass:NSString.class] ? item : nil;
    if (!string.length || [string lengthOfBytesUsingEncoding:NSUTF8StringEncoding] > max_string ||
        [string rangeOfString:@"\0"].location != NSNotFound)
      return nil;
  }
  return value;
}

static NSString *panel_selection(NSSavePanel *panel, BOOL list_result) {
  if (!list_result)
    return panel.URL.isFileURL ? panel.URL.path : nil;
  NSArray<NSURL *> *urls = ((NSOpenPanel *)panel).URLs;
  if (!urls.count || urls.count > 1024)
    return nil;
  NSMutableArray<NSString *> *paths = [NSMutableArray arrayWithCapacity:urls.count];
  for (NSURL *url in urls) {
    if (!url.isFileURL || !url.path)
      return nil;
    [paths addObject:url.path];
  }
  NSData *data = [NSJSONSerialization dataWithJSONObject:paths options:0 error:NULL];
  return data ? [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding] : nil;
}

enum { RZ_PANEL_FILES = 1, RZ_PANEL_DIRECTORIES = 2, RZ_PANEL_MULTIPLE = 4, RZ_PANEL_CREATE = 8 };

static int32_t panel_begin(void *raw, int64_t token, int32_t save, const uint8_t *title,
                           size_t title_length, const uint8_t *directory, size_t directory_length,
                           const uint8_t *name, size_t name_length, const uint8_t *types,
                           size_t types_length, int64_t flags, BOOL list_result) {
  @autoreleasepool {
    RZMacWindow *window = (RZMacWindow *)lookup(raw, RZ_WINDOW);
    int32_t admission = sheet_admission(window, token);
    if (admission)
      return admission;
    @try {
      if (title_length > 4096 || directory_length > RZ_TEXT_LIMIT || name_length > 4096)
        return fail(RZ_ARGUMENT, @"panel text exceeds its limit");
      NSString *heading = text(title, title_length);
      NSString *folder = text(directory, directory_length);
      NSString *filename = text(name, name_length);
      if (!heading || !folder || !filename || (save != 0 && save != 1) || flags < 0 || flags > 15 ||
          (!save && !(flags & (RZ_PANEL_FILES | RZ_PANEL_DIRECTORIES))) ||
          (folder.length && !folder.isAbsolutePath) ||
          [folder rangeOfString:@"\0"].location != NSNotFound ||
          [filename rangeOfString:@"\0"].location != NSNotFound ||
          [filename rangeOfString:@"/"].location != NSNotFound || [filename isEqualToString:@"."] ||
          [filename isEqualToString:@".."])
        return fail(RZ_ARGUMENT, @"invalid panel text, absolute directory or suggested filename");
      NSMutableArray<UTType *> *allowed_types = [NSMutableArray new];
      if (types_length) {
        NSArray<NSString *> *identifiers = sheet_strings(types, types_length, 32, 255);
        if (!identifiers)
          return fail(RZ_ARGUMENT, @"invalid allowed content types");
        for (NSString *identifier in identifiers) {
          UTType *type = [UTType typeWithIdentifier:identifier];
          if (!type)
            return fail(RZ_ARGUMENT, @"invalid content type identifier");
          [allowed_types addObject:type];
        }
      }
      NSSavePanel *panel = save ? [NSSavePanel savePanel] : [NSOpenPanel openPanel];
      panel.title = heading;
      panel.canCreateDirectories = (flags & RZ_PANEL_CREATE) != 0;
      if (types_length)
        panel.allowedContentTypes = allowed_types;
      if (!save) {
        NSOpenPanel *open = (NSOpenPanel *)panel;
        open.canChooseFiles = (flags & RZ_PANEL_FILES) != 0;
        open.canChooseDirectories = (flags & RZ_PANEL_DIRECTORIES) != 0;
        open.allowsMultipleSelection = (flags & RZ_PANEL_MULTIPLE) != 0;
      }
      if (folder.length)
        panel.directoryURL = [NSURL fileURLWithPath:folder isDirectory:YES];
      if (filename.length)
        panel.nameFieldStringValue = filename;
      RZMacSheet *sheet = new_sheet(window, token, panel, panel);
      [panel beginSheetModalForWindow:window.window
                    completionHandler:^(NSModalResponse response) {
                      @try {
                        if (response == NSModalResponseOK) {
                          NSString *selection = panel_selection(sheet.payload, list_result);
                          if (!selection)
                            sheet.failure = @"panel returned no selection or too many paths";
                          finish_sheet(sheet, selection ? 1 : RZ_ARGUMENT, selection);
                        } else {
                          finish_sheet(sheet, 0, nil);
                        }
                      } @catch (NSException *exception) {
                        sheet.failure = exception.reason ?: exception.name;
                        finish_sheet(sheet, caught(exception), nil);
                      }
                    }];
      return 0;
    } @catch (NSException *exception) {
      return sheet_exception(window, exception);
    }
  }
}
int32_t rinzu_macos_panel_begin(void *raw, int64_t token, int32_t save, const uint8_t *title,
                                size_t title_length, const uint8_t *directory,
                                size_t directory_length, const uint8_t *name, size_t name_length) {
  return panel_begin(raw, token, save, title, title_length, directory, directory_length, name,
                     name_length, NULL, 0, save ? RZ_PANEL_CREATE : RZ_PANEL_FILES, NO);
}
int32_t rinzu_macos_panel_configured(void *raw, int64_t token, _Bool save, const uint8_t *title,
                                     size_t title_length, const uint8_t *directory,
                                     size_t directory_length, const uint8_t *name,
                                     size_t name_length, const uint8_t *types, size_t types_length,
                                     int64_t flags) {
  return panel_begin(raw, token, save, title, title_length, directory, directory_length, name,
                     name_length, types, types_length, flags, !save);
}

static void begin_alert(RZMacWindow *window, int64_t token, NSString *title, NSString *message,
                        NSArray<NSString *> *titles, NSAlertStyle style, int64_t default_button,
                        int64_t cancel_button) {
  NSAlert *alert = [NSAlert new];
  if (!alert)
    _Exit(70);
  alert.messageText = title;
  alert.informativeText = message;
  alert.alertStyle = style;
  for (NSString *label in titles)
    [alert addButtonWithTitle:label];
  if (default_button >= 0) {
    for (NSUInteger index = 0; index < alert.buttons.count; ++index) {
      NSButton *button = alert.buttons[index];
      int64_t number = (int64_t)index + 1;
      button.keyEquivalent = number == default_button  ? @"\r"
                             : number == cancel_button ? @"\e"
                                                       : @"";
    }
    alert.window.defaultButtonCell =
        default_button ? (NSButtonCell *)alert.buttons[(NSUInteger)default_button - 1].cell : nil;
  } else if (alert.buttons.count > 1) {
    alert.buttons.lastObject.keyEquivalent = @"\e";
  }
  RZMacSheet *sheet = new_sheet(window, token, alert.window, alert);
  [alert beginSheetModalForWindow:window.window
                completionHandler:^(NSModalResponse response) {
                  @try {
                    NSAlert *finished = sheet.payload;
                    int32_t button = (int32_t)(response - NSAlertFirstButtonReturn + 1);
                    finish_sheet(
                        sheet,
                        button >= 1 && button <= (int32_t)finished.buttons.count ? button : 0, nil);
                  } @catch (NSException *exception) {
                    sheet.failure = exception.reason ?: exception.name;
                    finish_sheet(sheet, caught(exception), nil);
                  }
                }];
}
int32_t rinzu_macos_alert_begin(void *raw, int64_t token, const uint8_t *title, size_t title_length,
                                const uint8_t *message, size_t message_length, const uint8_t *first,
                                size_t first_length, const uint8_t *second, size_t second_length,
                                const uint8_t *third, size_t third_length) {
  @autoreleasepool {
    RZMacWindow *window = (RZMacWindow *)lookup(raw, RZ_WINDOW);
    int32_t admission = sheet_admission(window, token);
    if (admission)
      return admission;
    @try {
      if (title_length > 4096 || message_length > 65536 || first_length > 4096 ||
          second_length > 4096 || third_length > 4096)
        return fail(RZ_ARGUMENT, @"alert text exceeds its limit");
      NSString *heading = text(title, title_length), *body = text(message, message_length);
      NSString *one = text(first, first_length), *two = text(second, second_length);
      NSString *three = text(third, third_length);
      if (!heading || !body || !one.length || !two || !three || title_length > 4096 ||
          message_length > 65536 || first_length > 4096 || second_length > 4096 ||
          third_length > 4096 || (!two.length && three.length))
        return fail(RZ_ARGUMENT, @"alert requires one to three bounded button titles");
      NSMutableArray<NSString *> *titles = [NSMutableArray arrayWithObject:one];
      if (two.length)
        [titles addObject:two];
      if (three.length)
        [titles addObject:three];
      begin_alert(window, token, heading, body, titles, NSAlertStyleWarning, -1, 0);
      return 0;
    } @catch (NSException *exception) {
      return sheet_exception(window, exception);
    }
  }
}
int32_t rinzu_macos_alert_configured(void *raw, int64_t token, const uint8_t *title,
                                     size_t title_length, const uint8_t *message,
                                     size_t message_length, const uint8_t *buttons,
                                     size_t buttons_length, int64_t style, int64_t default_button,
                                     int64_t cancel_button) {
  @autoreleasepool {
    RZMacWindow *window = (RZMacWindow *)lookup(raw, RZ_WINDOW);
    int32_t admission = sheet_admission(window, token);
    if (admission)
      return admission;
    @try {
      NSString *heading = title_length <= 4096 ? text(title, title_length) : nil;
      NSString *body = message_length <= 65536 ? text(message, message_length) : nil;
      NSArray<NSString *> *labels = sheet_strings(buttons, buttons_length, 16, 4096);
      if (!heading || !body || !labels.count || style < (int64_t)NSAlertStyleWarning ||
          style > (int64_t)NSAlertStyleCritical || default_button < 0 || cancel_button < 0 ||
          (uint64_t)default_button > labels.count || (uint64_t)cancel_button > labels.count ||
          (default_button > 0 && default_button == cancel_button))
        return fail(RZ_ARGUMENT, @"invalid alert text, style or button role");
      begin_alert(window, token, heading, body, labels, (NSAlertStyle)style, default_button,
                  cancel_button);
      return 0;
    } @catch (NSException *exception) {
      return sheet_exception(window, exception);
    }
  }
}
_Bool rinzu_macos_sheet_owned(void *raw, int64_t token) {
  @autoreleasepool {
    return owned_sheet(raw, token) != nil;
  }
}
void *rinzu_macos_sheet_completion(void *raw, int64_t token) {
  @autoreleasepool {
    RZMacSheet *sheet = owned_sheet(raw, token);
    return sheet ? &sheet->completion.base : NULL;
  }
}
int32_t rinzu_macos_sheet_result(void *raw, int64_t token) {
  @autoreleasepool {
    RZMacSheet *sheet = owned_sheet(raw, token);
    if (!sheet || !sheet.finished)
      return fail(RZ_BUSY, @"sheet result requires ownership and physical completion");
    return sheet.result < 0 ? fail(sheet.result, sheet.failure) : sheet.result;
  }
}
const rinzu_native_byte_array_t *rinzu_macos_sheet_bytes(void *raw, int64_t token) {
  @autoreleasepool {
    RZMacSheet *sheet = owned_sheet(raw, token);
    return sheet && sheet.finished ? &sheet->snapshot : NULL;
  }
}
int32_t rinzu_macos_sheet_cancel(void *raw, int64_t token) {
  @autoreleasepool {
    @try {
      RZMacSheet *sheet = owned_sheet(raw, token);
      if (!sheet)
        return fail(RZ_BUSY, @"sheet cancellation requires ownership");
      cancel_sheet(sheet);
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
int32_t rinzu_macos_sheet_finish(void *raw, int64_t token) {
  @autoreleasepool {
    RZMacSheet *sheet = owned_sheet(raw, token);
    if (!sheet || !rinzu_native_completion_is_done(&sheet->completion.base))
      return fail(RZ_BUSY, @"sheet acknowledgement requires ownership and physical completion");
    sheet.parent.sheet = nil;
    return 0;
  }
}
int32_t rinzu_macos_sheet_dismiss(void *raw) {
  @autoreleasepool {
    RZMacWindow *window = (RZMacWindow *)lookup(raw, RZ_WINDOW);
    return window ? (window.sheet ? rinzu_macos_sheet_cancel(raw, window.sheet.token) : 0)
                  : missing();
  }
}
int32_t rinzu_macos_sheet_stop(void *raw) {
  @autoreleasepool {
    RZMacWindow *window = (RZMacWindow *)lookup(raw, RZ_WINDOW);
    if (!window)
      return missing();
    window.sheetsStopping = YES;
    return rinzu_macos_sheet_dismiss(raw);
  }
}
int32_t rinzu_macos_window_state(void *raw) {
  @autoreleasepool {
    RZMacWindow *window = (RZMacWindow *)lookup(raw, RZ_WINDOW);
    return window ? window_flags(window) : missing();
  }
}
int32_t rinzu_macos_window_visibility(void *raw, int32_t operation) {
  @autoreleasepool {
    @try {
      RZMacWindow *window = (RZMacWindow *)lookup(raw, RZ_WINDOW);
      if (!window)
        return missing();
      if (!accepting(window))
        return fail(RZ_BUSY, @"Window is closing");
      switch (operation) {
      case 1:
        [window.window orderOut:nil];
        break;
      case 2:
        [window.window miniaturize:nil];
        break;
      case 3:
        [window.window deminiaturize:nil];
        if (window.activateOnShow)
          [window.window makeKeyAndOrderFront:nil];
        else
          [window.window orderFront:nil];
        break;
      default:
        return fail(RZ_ARGUMENT, @"invalid Window visibility operation");
      }
      window_state(window);
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
int32_t rinzu_macos_text_composing(void *raw) {
  @autoreleasepool {
    RZMacView *view = (RZMacView *)lookup(raw, RZ_VIEW);
    if (!view)
      return missing();
    if (view.widgetKind != RZ_TEXT_VIEW && view.widgetKind != RZ_TEXT_FIELD)
      return fail(RZ_ARGUMENT, @"composition requires a text widget");
    return text_editor(view).hasMarkedText ? 1 : 0;
  }
}
int32_t rinzu_macos_text_view_options(void *raw, const uint8_t *font, size_t length, double size,
                                      int64_t flags) {
  @autoreleasepool {
    @try {
      RZMacView *view = (RZMacView *)lookup(raw, RZ_VIEW);
      if (!view)
        return missing();
      NSString *name = length <= 4096 ? text(font, length) : nil;
      if (view.widgetKind != RZ_TEXT_VIEW || !name || !isfinite(size) || size < 1 || size > 512 ||
          flags < 0 || flags > 31)
        return fail(RZ_ARGUMENT, @"invalid TextView font, size or editing options");
      NSTextView *editor = (NSTextView *)view.view;
      if (!accepting(view) || editor.hasMarkedText)
        return fail(RZ_BUSY, @"TextView is closing or composing text");
      NSFont *face;
      if (name.length)
        face = [NSFont fontWithName:name size:size];
      else if (flags & 1)
        face = [NSFont monospacedSystemFontOfSize:size weight:NSFontWeightRegular];
      else
        face = [NSFont systemFontOfSize:size];
      if (!face)
        return fail(RZ_ARGUMENT, @"TextView font was not found");
      editor.font = face;
      editor.allowsUndo = (flags & 2) != 0;
      editor.automaticQuoteSubstitutionEnabled = (flags & 4) != 0;
      editor.automaticDashSubstitutionEnabled = (flags & 8) != 0;
      editor.automaticTextReplacementEnabled = (flags & 16) != 0;
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
int32_t rinzu_macos_scroll_to(void *raw, double x, double y) {
  @autoreleasepool {
    @try {
      RZMacView *view = (RZMacView *)lookup(raw, RZ_VIEW);
      if (!view)
        return missing();
      if (view.widgetKind != RZ_SCROLL_VIEW || !isfinite(x) || !isfinite(y))
        return fail(RZ_ARGUMENT, @"scroll requires a ScrollView and finite coordinates");
      NSScrollView *scroll = (NSScrollView *)view.view;
      NSClipView *clip = scroll.contentView;
      NSRect proposed = clip.bounds;
      proposed.origin = NSMakePoint(x, y);
      [clip scrollToPoint:[clip constrainBoundsRect:proposed].origin];
      [scroll reflectScrolledClipView:clip];
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
int32_t rinzu_macos_scroll_rect(void *raw, struct MacRect *output) {
  @autoreleasepool {
    RZMacView *view = (RZMacView *)lookup(raw, RZ_VIEW);
    if (!view)
      return missing();
    if (view.widgetKind != RZ_SCROLL_VIEW || !output)
      return fail(RZ_ARGUMENT, @"visible rect requires a ScrollView and output");
    NSRect bounds = ((NSScrollView *)view.view).contentView.bounds;
    *output =
        (struct MacRect){bounds.origin.x, bounds.origin.y, bounds.size.width, bounds.size.height};
    return 0;
  }
}

// Single-level one/four-byte unorm textures. Shared storage is coherent on the
// macOS arm64 devices supported by this SDK; CPU access still requires no leases.
static BOOL texture_size(int64_t width, int64_t height) {
  return width > 0 && height > 0 && width <= 8192 && height <= 8192 &&
         (uint64_t)width * (uint64_t)height <= RZ_BUFFER_LIMIT / 4;
}
static RZMacTexture *new_texture(RZMacDevice *device, int64_t width, int64_t height, int64_t format,
                                 int64_t usage) {
  if (width < 1 || height < 1 || width > 8192 || height > 8192 || format < 1 || format > 6 ||
      (uint64_t)width * (uint64_t)height > RZ_BUFFER_LIMIT / pixel_bytes(format) || usage < 1 ||
      usage > 7 || ((format == 2 || format == 5 || format == 6) && (usage & 4)) ||
      (format == 4 && (usage & 2))) {
    fail(RZ_ARGUMENT, @"invalid texture dimensions (1..8192), format or usage");
    return nil;
  }
  MTLTextureDescriptor *descriptor =
      [MTLTextureDescriptor texture2DDescriptorWithPixelFormat:pixel_format(format)
                                                         width:(NSUInteger)width
                                                        height:(NSUInteger)height
                                                     mipmapped:NO];
  descriptor.storageMode = MTLStorageModeShared;
  if (format == 4)
    descriptor.swizzle = MTLTextureSwizzleChannelsMake(MTLTextureSwizzleRed, MTLTextureSwizzleRed,
                                                       MTLTextureSwizzleRed, MTLTextureSwizzleRed);
  descriptor.usage = (usage & 1 ? MTLTextureUsageShaderRead : 0) |
                     (usage & 2 ? MTLTextureUsageRenderTarget : 0) |
                     (usage & 4 ? MTLTextureUsageShaderWrite : 0);
  RZMacTexture *texture = [RZMacTexture new];
  texture.texture = [device.device newTextureWithDescriptor:descriptor];
  if (!texture.texture)
    _Exit(70);
  texture.device = device;
  texture.format = format;
  texture.usage = usage;
  return texture;
}
int64_t rinzu_macos_texture_create(void *raw, int64_t width, int64_t height, int64_t format,
                                   int64_t usage) {
  @autoreleasepool {
    @try {
      RZMacDevice *device = (RZMacDevice *)lookup(raw, RZ_DEVICE);
      if (!device)
        return missing();
      if (!accepting(device))
        return fail(RZ_BUSY, @"Session is closing");
      RZMacTexture *texture = new_texture(device, width, height, format, usage);
      return texture ? publish(texture, RZ_TEXTURE, device.owner) : RZ_ARGUMENT;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
void *rinzu_macos_texture(int64_t identity) {
  @autoreleasepool {
    return by_id(identity, RZ_TEXTURE);
  }
}
int64_t rinzu_macos_texture_id(void *raw) {
  @autoreleasepool {
    RZMacTexture *texture = (RZMacTexture *)lookup(raw, RZ_TEXTURE);
    return texture ? texture.identity : missing();
  }
}
int32_t rinzu_macos_rotation2d(double radians, struct MacTransform2D *output) {
  @autoreleasepool {
    if (!isfinite(radians) || !output)
      return fail(RZ_ARGUMENT, @"invalid rotation or output");
    double c = cos(radians), s = sin(radians);
    *output = (struct MacTransform2D){c, s, -s, c, 0, 0};
    return 0;
  }
}
int32_t rinzu_macos_surface_device(void *raw, void *device_raw) {
  @autoreleasepool {
    @try {
      RZMacView *view = (RZMacView *)lookup(raw, RZ_VIEW);
      RZMacDevice *device = (RZMacDevice *)lookup(device_raw, RZ_DEVICE);
      if (!view || !device)
        return missing();
      if (!view.device || view.owner != device.owner)
        return fail(RZ_ARGUMENT, @"surface Device must belong to the same Session");
      if (!accepting(view) || !accepting(device) || view.leases)
        return fail(RZ_BUSY, @"surface is closing or leased");
      if (device.removed)
        return fail(RZ_GPU, @"Device removal was requested");
      CAMetalLayer *layer = view.metalLayer;
      layer.device = device.device;
      view.device = device;
      resized(view);
      if (view.clock)
        refresh_frame(view.clock, YES);
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
_Bool rinzu_macos_device_available(void *raw) {
  @autoreleasepool {
    RZMacDevice *device = (RZMacDevice *)lookup(raw, RZ_DEVICE);
    return device && !device.removed;
  }
}
int32_t rinzu_macos_surface_format(void *raw, int64_t format) {
  @autoreleasepool {
    @try {
      RZMacView *view = (RZMacView *)lookup(raw, RZ_VIEW);
      if (!view)
        return missing();
      if (!view.device || (format != 2 && format != 6))
        return fail(RZ_ARGUMENT, @"surface format must be BGRA8 or BGRA8 sRGB");
      if (!accepting(view) || view.leases)
        return fail(RZ_BUSY, @"surface is closing or leased");
      CAMetalLayer *layer = view.metalLayer;
      CGColorSpaceRef space = CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
      layer.pixelFormat = pixel_format(format);
      layer.colorspace = format == 6 ? space : NULL;
      CGColorSpaceRelease(space);
      if (view.clock)
        refresh_frame(view.clock, YES);
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
int32_t rinzu_macos_surface_opaque(void *raw, _Bool opaque) {
  @autoreleasepool {
    @try {
      RZMacView *view = (RZMacView *)lookup(raw, RZ_VIEW);
      if (!view)
        return missing();
      if (!view.device)
        return fail(RZ_ARGUMENT, @"opacity requires a Metal surface");
      if (!accepting(view))
        return fail(RZ_BUSY, @"surface is closing");
      view.metalLayer.opaque = opaque;
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
int32_t rinzu_macos_surface_stretching(void *raw, _Bool enabled) {
  @autoreleasepool {
    @try {
      RZMacView *view = (RZMacView *)lookup(raw, RZ_VIEW);
      if (!view)
        return missing();
      CAMetalLayer *layer = view.metalLayer;
      if (!layer)
        return fail(RZ_ARGUMENT, @"stretching requires a Metal surface");
      if (!accepting(view))
        return fail(RZ_BUSY, @"surface is closing");
      CALayerContentsGravity gravity = enabled ? kCAGravityResize : kCAGravityTopLeft;
      if ([layer.contentsGravity isEqualToString:gravity])
        return 0;
      // Bounds can change before the next drawable is presented. This policy
      // affects the current contents only, leaving drawable sizing and timing alone.
      [CATransaction begin];
      @try {
        [CATransaction setDisableActions:YES];
        if (!enabled)
          view.savedSurfaceClipping = layer.masksToBounds;
        layer.contentsGravity = gravity;
        layer.masksToBounds = enabled ? view.savedSurfaceClipping : YES;
      } @finally {
        [CATransaction commit];
      }
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}

int64_t rinzu_macos_surface_pixel_format(void *raw) {
  @autoreleasepool {
    RZMacView *view = (RZMacView *)lookup(raw, RZ_VIEW);
    if (!view)
      return missing();
    if (!view.device)
      return fail(RZ_ARGUMENT, @"pixel format requires a Metal surface");
    return view.metalLayer.pixelFormat == MTLPixelFormatBGRA8Unorm_sRGB ? 6 : 2;
  }
}
int32_t rinzu_macos_surface_size(void *raw, struct MacRect *output) {
  @autoreleasepool {
    RZMacView *view = (RZMacView *)lookup(raw, RZ_VIEW);
    if (!view)
      return missing();
    if (!view.device || !output)
      return fail(RZ_ARGUMENT, @"drawable size requires a Metal surface and output");
    CGSize size = view.metalLayer.drawableSize;
    *output = (struct MacRect){0, 0, size.width, size.height};
    return 0;
  }
}
int32_t rinzu_macos_texture_info(void *raw, struct MacTextureInfo *output) {
  @autoreleasepool {
    RZMacTexture *texture = (RZMacTexture *)lookup(raw, RZ_TEXTURE);
    if (!texture)
      return missing();
    if (!output)
      return fail(RZ_ARGUMENT, @"missing texture info output");
    *output = (struct MacTextureInfo){
        (int64_t)texture.texture.width, (int64_t)texture.texture.height, texture.format,
        texture.usage,
        (int64_t)(texture.texture.width * texture.texture.height * pixel_bytes(texture.format))};
    return 0;
  }
}
int32_t rinzu_macos_texture_alpha_mode(void *raw) {
  @autoreleasepool {
    RZMacTexture *texture = (RZMacTexture *)lookup(raw, RZ_TEXTURE);
    return texture ? texture.alphaMode : missing();
  }
}
int32_t rinzu_macos_texture_set_alpha_mode(void *raw, int64_t mode) {
  @autoreleasepool {
    RZMacTexture *texture = (RZMacTexture *)lookup(raw, RZ_TEXTURE);
    if (!texture)
      return missing();
    if (mode < RZ_ALPHA_DEFAULT || mode > RZ_ALPHA_STRAIGHT ||
        (texture.format == 4 && mode == RZ_ALPHA_STRAIGHT))
      return fail(RZ_ARGUMENT, @"invalid alpha mode for texture");
    if (texture.leases)
      return fail(RZ_BUSY, @"texture is leased by a command");
    texture.alphaMode = (int)mode;
    return 0;
  }
}
int32_t rinzu_macos_command_target_alpha_mode(void *raw, int64_t mode) {
  @autoreleasepool {
    RZMacCommand *command = (RZMacCommand *)lookup(raw, RZ_COMMAND);
    if (!command)
      return missing();
    if (command.state != 1 || !command.target)
      return fail(RZ_BUSY, @"alpha mode requires a recording texture pass");
    if (mode < RZ_ALPHA_PREMULTIPLIED || mode > RZ_ALPHA_STRAIGHT)
      return fail(RZ_ARGUMENT, @"invalid output alpha mode");
    command.targetAlphaMode = (int)mode;
    return 0;
  }
}
static BOOL texture_region(RZMacTexture *texture, const struct MacScissor *region) {
  return region && region->width > 0 && region->height > 0 &&
         range_valid(texture.texture.width, region->x, (uint64_t)region->width) &&
         range_valid(texture.texture.height, region->y, (uint64_t)region->height);
}
static MTLRegion metal_region(const struct MacScissor *region) {
  return MTLRegionMake2D((NSUInteger)region->x, (NSUInteger)region->y, (NSUInteger)region->width,
                         (NSUInteger)region->height);
}
int32_t rinzu_macos_texture_write(void *raw, const struct MacScissor *region, int64_t row_bytes,
                                  const uint8_t *bytes, size_t length) {
  @autoreleasepool {
    @try {
      RZMacTexture *texture = (RZMacTexture *)lookup(raw, RZ_TEXTURE);
      if (!texture)
        return missing();
      if (texture.leases)
        return fail(RZ_BUSY, @"texture is leased by a command");
      int64_t bpp = pixel_bytes(texture.format);
      if (!texture_region(texture, region) || row_bytes < region->width * bpp ||
          row_bytes > RZ_BUFFER_LIMIT || row_bytes % bpp || !bytes ||
          (uint64_t)row_bytes * (uint64_t)(region->height - 1) + (uint64_t)region->width * bpp >
              length)
        return fail(RZ_ARGUMENT, @"invalid texture region, row stride or upload bytes");
      [texture.texture replaceRegion:metal_region(region)
                         mipmapLevel:0
                           withBytes:bytes
                         bytesPerRow:(NSUInteger)row_bytes];
      texture.readback = nil;
      texture->snapshot = (rinzu_native_byte_array_t){0};
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
int32_t rinzu_macos_texture_read(void *raw, const struct MacScissor *region) {
  @autoreleasepool {
    @try {
      RZMacTexture *texture = (RZMacTexture *)lookup(raw, RZ_TEXTURE);
      if (!texture)
        return missing();
      if (texture.leases)
        return fail(RZ_BUSY, @"texture is leased by a command");
      if (!texture_region(texture, region))
        return fail(RZ_ARGUMENT, @"invalid texture read region");
      NSUInteger stride = (NSUInteger)region->width * pixel_bytes(texture.format);
      NSMutableData *bytes = [NSMutableData dataWithLength:stride * (NSUInteger)region->height];
      if (!bytes)
        _Exit(70);
      [texture.texture getBytes:bytes.mutableBytes
                    bytesPerRow:stride
                     fromRegion:metal_region(region)
                    mipmapLevel:0];
      texture.readback = bytes;
      texture->snapshot = (rinzu_native_byte_array_t){(uint8_t *)bytes.bytes, bytes.length};
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
int32_t rinzu_macos_texture_read_channel(void *raw, const struct MacScissor *region,
                                         int64_t channel) {
  @autoreleasepool {
    @try {
      RZMacTexture *texture = (RZMacTexture *)lookup(raw, RZ_TEXTURE);
      if (!texture)
        return missing();
      int64_t bpp = pixel_bytes(texture.format);
      if (channel < 0 || channel >= bpp)
        return fail(RZ_ARGUMENT, @"invalid stored texture channel");
      int32_t status = rinzu_macos_texture_read(raw, region);
      if (status || bpp == 1)
        return status;
      NSMutableData *bytes =
          [NSMutableData dataWithLength:(NSUInteger)(region->width * region->height)];
      if (!bytes)
        _Exit(70);
      const uint8_t *source = texture.readback.bytes;
      uint8_t *destination = bytes.mutableBytes;
      for (NSUInteger i = 0; i < bytes.length; ++i)
        destination[i] = source[i * bpp + channel];
      texture.readback = bytes;
      texture->snapshot = (rinzu_native_byte_array_t){(uint8_t *)bytes.bytes, bytes.length};
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
const rinzu_native_byte_array_t *rinzu_macos_texture_bytes(void *raw) {
  @autoreleasepool {
    RZMacTexture *texture = (RZMacTexture *)lookup(raw, RZ_TEXTURE);
    return texture && !texture.leases ? &texture->snapshot : NULL;
  }
}
int32_t rinzu_macos_texture_destroy(void *raw) {
  @autoreleasepool {
    @try {
      RZMacTexture *texture = (RZMacTexture *)lookup(raw, RZ_TEXTURE);
      if (!texture)
        return missing();
      if (texture.leases)
        return fail(RZ_BUSY, @"texture is leased by a command");
      texture.texture = nil;
      texture.device = nil;
      texture.readback = nil;
      texture->snapshot = (rinzu_native_byte_array_t){0};
      retire(texture);
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
// Decode frame zero only, normalize EXIF orientation and color to premultiplied
// sRGB RGBA8. Inspect dimensions before requesting decompression.
static NSData *decode_image(const uint8_t *bytes, size_t length, size_t *width, size_t *height) {
  if (!bytes || !length || length > 67108864)
    return nil;
  CGImageSourceRef source = NULL;
  CGImageRef image = NULL;
  CGColorSpaceRef color = NULL;
  CGContextRef context = NULL;
  @try {
    NSData *encoded = [NSData dataWithBytesNoCopy:(void *)bytes length:length freeWhenDone:NO];
    source = CGImageSourceCreateWithData((__bridge CFDataRef)encoded,
                                         (__bridge CFDictionaryRef)
                                             @{(id)kCGImageSourceShouldCache : @NO});
    if (!source || !CGImageSourceGetCount(source) ||
        CGImageSourceGetStatusAtIndex(source, 0) != kCGImageStatusComplete)
      return nil;
    NSDictionary *properties =
        CFBridgingRelease(CGImageSourceCopyPropertiesAtIndex(source, 0, NULL));
    int64_t w = [properties[(id)kCGImagePropertyPixelWidth] longLongValue];
    int64_t h = [properties[(id)kCGImagePropertyPixelHeight] longLongValue];
    if (!texture_size(w, h))
      return nil;
    NSDictionary *options = @{
      (id)kCGImageSourceCreateThumbnailFromImageAlways : @YES,
      (id)kCGImageSourceCreateThumbnailWithTransform : @YES,
      (id)kCGImageSourceThumbnailMaxPixelSize : @(MAX(w, h)),
      (id)kCGImageSourceShouldCacheImmediately : @YES
    };
    image = CGImageSourceCreateThumbnailAtIndex(source, 0, (__bridge CFDictionaryRef)options);
    if (!image)
      return nil;
    *width = CGImageGetWidth(image);
    *height = CGImageGetHeight(image);
    if (!texture_size((int64_t)*width, (int64_t)*height))
      return nil;
    NSMutableData *pixels = [NSMutableData dataWithLength:*width * *height * 4];
    if (!pixels)
      _Exit(70);
    color = CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
    context = CGBitmapContextCreate(pixels.mutableBytes, *width, *height, 8, *width * 4, color,
                                    kCGImageAlphaPremultipliedLast | kCGBitmapByteOrder32Big);
    if (!context)
      return nil;
    CGContextSetBlendMode(context, kCGBlendModeCopy);
    CGContextDrawImage(context, CGRectMake(0, 0, *width, *height), image);
    return pixels;
  } @finally {
    if (context)
      CGContextRelease(context);
    if (color)
      CGColorSpaceRelease(color);
    if (image)
      CGImageRelease(image);
    if (source)
      CFRelease(source);
  }
}
int64_t rinzu_macos_texture_image(void *raw, const uint8_t *bytes, size_t length) {
  @autoreleasepool {
    @try {
      RZMacDevice *device = (RZMacDevice *)lookup(raw, RZ_DEVICE);
      if (!device)
        return missing();
      if (!accepting(device))
        return fail(RZ_BUSY, @"Session is closing");
      size_t width = 0, height = 0;
      NSData *pixels = decode_image(bytes, length, &width, &height);
      if (!pixels)
        return fail(RZ_ARGUMENT,
                    @"invalid, incomplete or oversized image (encoded <=64 MiB, sides <=8192)");
      RZMacTexture *texture = new_texture(device, (int64_t)width, (int64_t)height, 1, 1);
      if (!texture)
        return RZ_ARGUMENT;
      [texture.texture replaceRegion:MTLRegionMake2D(0, 0, width, height)
                         mipmapLevel:0
                           withBytes:pixels.bytes
                         bytesPerRow:width * 4];
      return publish(texture, RZ_TEXTURE, device.owner);
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
int64_t rinzu_macos_sampler_create(void *raw, int64_t filter, int64_t address) {
  @autoreleasepool {
    @try {
      RZMacDevice *device = (RZMacDevice *)lookup(raw, RZ_DEVICE);
      if (!device)
        return missing();
      if (!accepting(device))
        return fail(RZ_BUSY, @"Session is closing");
      if (filter < 0 || filter > 1 || address < 0 || address > 2)
        return fail(RZ_ARGUMENT, @"invalid sampler filter or address mode");
      MTLSamplerDescriptor *descriptor = [MTLSamplerDescriptor new];
      descriptor.minFilter = descriptor.magFilter =
          filter ? MTLSamplerMinMagFilterLinear : MTLSamplerMinMagFilterNearest;
      descriptor.sAddressMode = descriptor.tAddressMode =
          address == 0   ? MTLSamplerAddressModeClampToEdge
          : address == 1 ? MTLSamplerAddressModeRepeat
                         : MTLSamplerAddressModeMirrorRepeat;
      RZMacSampler *sampler = [RZMacSampler new];
      sampler.device = device;
      sampler.sampler = [device.device newSamplerStateWithDescriptor:descriptor];
      if (!sampler.sampler)
        _Exit(70);
      return publish(sampler, RZ_SAMPLER, device.owner);
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
void *rinzu_macos_sampler(int64_t identity) {
  @autoreleasepool {
    return by_id(identity, RZ_SAMPLER);
  }
}
int32_t rinzu_macos_sampler_destroy(void *raw) {
  @autoreleasepool {
    @try {
      RZMacSampler *sampler = (RZMacSampler *)lookup(raw, RZ_SAMPLER);
      if (!sampler)
        return missing();
      if (sampler.leases)
        return fail(RZ_BUSY, @"sampler is leased by a command");
      sampler.sampler = nil;
      sampler.device = nil;
      retire(sampler);
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
int32_t rinzu_macos_command_render_texture(void *raw, void *texture_raw,
                                           const struct MacColor *clear) {
  @autoreleasepool {
    @try {
      RZMacCommand *command = (RZMacCommand *)lookup(raw, RZ_COMMAND);
      RZMacTexture *texture = (RZMacTexture *)lookup(texture_raw, RZ_TEXTURE);
      if (!command || !texture)
        return missing();
      if (command.device != texture.device || !(texture.usage & 2) || !clear ||
          !isfinite(clear->red) || !isfinite(clear->green) || !isfinite(clear->blue) ||
          !isfinite(clear->alpha))
        return fail(RZ_ARGUMENT, @"invalid render target, Device or clear color");
      if (texture.leases)
        return fail(RZ_BUSY, @"render target is leased by a command");
      int32_t status = begin_command(command);
      if (status)
        return status;
      MTLRenderPassDescriptor *pass = [MTLRenderPassDescriptor renderPassDescriptor];
      pass.colorAttachments[0].texture = texture.texture;
      pass.colorAttachments[0].loadAction = MTLLoadActionClear;
      pass.colorAttachments[0].storeAction = MTLStoreActionStore;
      pass.colorAttachments[0].clearColor =
          MTLClearColorMake(clear->red, clear->green, clear->blue, clear->alpha);
      command.render = [command.command renderCommandEncoderWithDescriptor:pass];
      if (!command.render)
        _Exit(70);
      command.target = texture;
      command.targetWidth = texture.texture.width;
      command.targetHeight = texture.texture.height;
      command.targetFormat = texture.format;
      pin(command, texture);
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
int32_t rinzu_macos_command_viewport(void *raw, const struct MacRect *rect) {
  @autoreleasepool {
    @try {
      RZMacCommand *command = (RZMacCommand *)lookup(raw, RZ_COMMAND);
      if (!command)
        return missing();
      if (command.state != 1 || !command.render)
        return fail(RZ_BUSY, @"command is not encoding a render pass");
      if (!rect || !isfinite(rect->x) || !isfinite(rect->y) || !isfinite(rect->width) ||
          !isfinite(rect->height) || rect->x < 0 || rect->y < 0 || rect->width <= 0 ||
          rect->height <= 0 || rect->x + rect->width > command.targetWidth ||
          rect->y + rect->height > command.targetHeight)
        return fail(RZ_ARGUMENT, @"viewport must be finite, positive and inside the target");
      [command.render setViewport:(MTLViewport){rect->x, rect->y, rect->width, rect->height, 0, 1}];
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
int32_t rinzu_macos_command_scissor(void *raw, const struct MacScissor *rect) {
  @autoreleasepool {
    @try {
      RZMacCommand *command = (RZMacCommand *)lookup(raw, RZ_COMMAND);
      if (!command)
        return missing();
      if (command.state != 1 || !command.render)
        return fail(RZ_BUSY, @"command is not encoding a render pass");
      if (!rect || rect->width <= 0 || rect->height <= 0 ||
          !range_valid(command.targetWidth, rect->x, (uint64_t)rect->width) ||
          !range_valid(command.targetHeight, rect->y, (uint64_t)rect->height))
        return fail(RZ_ARGUMENT, @"scissor must be positive and inside the target");
      [command.render
          setScissorRect:(MTLScissorRect){(NSUInteger)rect->x, (NSUInteger)rect->y,
                                          (NSUInteger)rect->width, (NSUInteger)rect->height}];
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
int32_t rinzu_macos_command_texture(void *raw, void *texture_raw, int64_t index, int32_t stage) {
  @autoreleasepool {
    @try {
      RZMacCommand *command = (RZMacCommand *)lookup(raw, RZ_COMMAND);
      RZMacTexture *texture = (RZMacTexture *)lookup(texture_raw, RZ_TEXTURE);
      if (!command || !texture)
        return missing();
      if (command.state != 1)
        return fail(RZ_BUSY, @"command is not recording");
      if (texture.device != command.device || index < 0 || index > 15 || stage < 0 || stage > 2 ||
          (stage == 0 ? !(texture.usage & 5) : !(texture.usage & 1)) ||
          (stage == 0 ? !command.compute : !command.render) || command.target == texture)
        return fail(RZ_ARGUMENT,
                    @"invalid texture Device, usage, stage, binding or render feedback");
      if (texture.leases && ![command.pins containsObject:texture])
        return fail(RZ_BUSY, @"texture is leased by another command");
      if (stage == 0)
        [command.compute setTexture:texture.texture atIndex:(NSUInteger)index];
      else if (stage == 1)
        [command.render setVertexTexture:texture.texture atIndex:(NSUInteger)index];
      else
        [command.render setFragmentTexture:texture.texture atIndex:(NSUInteger)index];
      pin(command, texture);
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
int32_t rinzu_macos_command_sampler(void *raw, void *sampler_raw, int64_t index, int32_t stage) {
  @autoreleasepool {
    @try {
      RZMacCommand *command = (RZMacCommand *)lookup(raw, RZ_COMMAND);
      RZMacSampler *sampler = (RZMacSampler *)lookup(sampler_raw, RZ_SAMPLER);
      if (!command || !sampler)
        return missing();
      if (command.state != 1)
        return fail(RZ_BUSY, @"command is not recording");
      if (sampler.device != command.device || index < 0 || index > 15 || stage < 0 || stage > 2 ||
          (stage == 0 ? !command.compute : !command.render))
        return fail(RZ_ARGUMENT, @"invalid sampler Device, stage or binding");
      if (stage == 0)
        [command.compute setSamplerState:sampler.sampler atIndex:(NSUInteger)index];
      else if (stage == 1)
        [command.render setVertexSamplerState:sampler.sampler atIndex:(NSUInteger)index];
      else
        [command.render setFragmentSamplerState:sampler.sampler atIndex:(NSUInteger)index];
      pin(command, sampler);
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
int32_t rinzu_macos_buffer_writable(void *raw) {
  @autoreleasepool {
    RZMacBuffer *buffer = (RZMacBuffer *)lookup(raw, RZ_BUFFER);
    if (!buffer)
      return missing();
    return buffer.leases ? fail(RZ_BUSY, @"buffer is leased by a command") : 0;
  }
}
static BOOL vertex_pack(const struct MacVertex2D *vertex, float *packed) {
  const double values[8] = {vertex->x,   vertex->y,     vertex->u,    vertex->v,
                            vertex->red, vertex->green, vertex->blue, vertex->alpha};
  for (unsigned i = 0; i < 8; ++i) {
    packed[i] = (float)values[i];
    if (!isfinite(values[i]) || !isfinite(packed[i]))
      return NO;
  }
  return YES;
}
int32_t rinzu_macos_buffer_vertex2d(void *raw, int64_t index, const struct MacVertex2D *vertex) {
  @autoreleasepool {
    @try {
      RZMacBuffer *buffer = (RZMacBuffer *)lookup(raw, RZ_BUFFER);
      if (!buffer)
        return missing();
      if (buffer.leases)
        return fail(RZ_BUSY, @"buffer is leased by a command");
      float packed[8];
      if (!vertex || index < 0 || (uint64_t)index >= buffer.length / sizeof(packed) ||
          !vertex_pack(vertex, packed))
        return fail(RZ_ARGUMENT, @"invalid 2D vertex or vertex buffer index");
      memcpy((uint8_t *)buffer.buffer.contents + (size_t)index * sizeof(packed), packed,
             sizeof(packed));
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
int32_t rinzu_macos_buffer_quad2d(void *raw, int64_t index, const struct MacQuad2D *quad) {
  @autoreleasepool {
    @try {
      RZMacBuffer *buffer = (RZMacBuffer *)lookup(raw, RZ_BUFFER);
      if (!buffer)
        return missing();
      if (buffer.leases)
        return fail(RZ_BUSY, @"buffer is leased by a command");
      float packed[6][8];
      if (!quad || index < 0 || (uint64_t)index >= buffer.length / sizeof(packed) ||
          !isfinite(quad->width) || !isfinite(quad->height) || quad->width <= 0 ||
          quad->height <= 0)
        return fail(RZ_ARGUMENT, @"invalid quad or quad buffer index");
      const unsigned corners[6][2] = {{0, 0}, {0, 1}, {1, 0}, {1, 0}, {0, 1}, {1, 1}};
      for (unsigned i = 0; i < 6; ++i) {
        double x = quad->x + corners[i][0] * quad->width;
        double y = quad->y + corners[i][1] * quad->height;
        struct MacVertex2D vertex = {quad->a * x + quad->c * y + quad->tx,
                                     quad->b * x + quad->d * y + quad->ty,
                                     quad->u + corners[i][0] * quad->uvWidth,
                                     quad->v + corners[i][1] * quad->uvHeight,
                                     quad->red,
                                     quad->green,
                                     quad->blue,
                                     quad->alpha};
        if (!vertex_pack(&vertex, packed[i]))
          return fail(RZ_ARGUMENT, @"quad coordinates, tint or transform are not finite float32");
      }
      memcpy((uint8_t *)buffer.buffer.contents + (size_t)index * sizeof(packed), packed,
             sizeof(packed));
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}

// Generic CoreText value snapshots. No client layout, grid or cache policy lives here.
static int64_t font_traits_value(CTFontRef font) {
  CTFontSymbolicTraits traits = CTFontGetSymbolicTraits(font);
  return ((traits & kCTFontBoldTrait) ? 1 : 0) | ((traits & kCTFontItalicTrait) ? 2 : 0) |
         ((traits & kCTFontMonoSpaceTrait) ? 4 : 0) | ((traits & kCTFontColorGlyphsTrait) ? 8 : 0);
}
static NSDictionary *text_matrix_value(CGAffineTransform matrix) {
  return @{
    @"a" : @(matrix.a),
    @"b" : @(matrix.b),
    @"c" : @(matrix.c),
    @"d" : @(matrix.d),
    @"tx" : @(matrix.tx),
    @"ty" : @(matrix.ty)
  };
}
static NSDictionary *font_value(CTFontRef font) {
  NSString *name = CFBridgingRelease(CTFontCopyPostScriptName(font));
  NSString *family = CFBridgingRelease(CTFontCopyFamilyName(font));
  NSArray *axes = CFBridgingRelease(CTFontCopyVariationAxes(font));
  NSDictionary *variation = CFBridgingRelease(CTFontCopyVariation(font));
  if (!name.length || [name lengthOfBytesUsingEncoding:NSUTF8StringEncoding] > 256 || !family ||
      [family lengthOfBytesUsingEncoding:NSUTF8StringEncoding] > 1024 || axes.count > 64)
    return nil;
  NSMutableArray *values = [NSMutableArray new];
  for (NSDictionary *axis in axes) {
    NSNumber *identifier = axis[(__bridge id)kCTFontVariationAxisIdentifierKey];
    NSNumber *minimum = axis[(__bridge id)kCTFontVariationAxisMinimumValueKey];
    NSNumber *maximum = axis[(__bridge id)kCTFontVariationAxisMaximumValueKey];
    NSNumber *initial = axis[(__bridge id)kCTFontVariationAxisDefaultValueKey];
    NSString *label = axis[(__bridge id)kCTFontVariationAxisNameKey] ?: @"";
    if (!identifier || !minimum || !maximum || !initial ||
        [label lengthOfBytesUsingEncoding:NSUTF8StringEncoding] > 1024)
      return nil;
    [values addObject:@{
      @"identifier" : @((uint32_t)identifier.longLongValue),
      @"minimum" : minimum,
      @"maximum" : maximum,
      @"initial" : initial,
      @"value" : variation[identifier] ?: initial,
      @"name" : label
    }];
  }
  return @{
    @"version" : @1,
    @"postscriptName" : name,
    @"family" : family,
    @"size" : @(CTFontGetSize(font)),
    @"traits" : @(font_traits_value(font)),
    @"matrix" : text_matrix_value(CTFontGetMatrix(font)),
    @"axes" : values
  };
}
static NSData *text_json(id value, NSJSONWritingOptions options) {
  if (!value || ![NSJSONSerialization isValidJSONObject:value])
    return nil;
  NSData *data = [NSJSONSerialization dataWithJSONObject:value options:options error:NULL];
  return data.length <= 16777216 ? data : nil;
}
int32_t rinzu_macos_font_catalog(void *raw) {
  @autoreleasepool {
    @try {
      RZMacSession *session = (RZMacSession *)lookup(raw, RZ_SESSION);
      if (!session)
        return missing();
      if (!accepting(session))
        return fail(RZ_BUSY, @"Session is closing");
      if (session.fontCatalogValid)
        return 0;
      CTFontCollectionRef collection = CTFontCollectionCreateFromAvailableFonts(
          (__bridge CFDictionaryRef)
              @{(__bridge id)kCTFontCollectionRemoveDuplicatesOption : @YES});
      if (!collection)
        _Exit(70);
      NSArray *descriptors =
          CFBridgingRelease(CTFontCollectionCreateMatchingFontDescriptors(collection));
      CFRelease(collection);
      if (descriptors.count > 16384)
        return fail(RZ_ARGUMENT, @"font catalog exceeds 16384 faces");
      NSMutableArray *faces = [NSMutableArray new];
      for (id item in descriptors) {
        CTFontDescriptorRef descriptor = (__bridge CTFontDescriptorRef)item;
        NSString *name =
            CFBridgingRelease(CTFontDescriptorCopyAttribute(descriptor, kCTFontNameAttribute));
        NSString *family = CFBridgingRelease(
            CTFontDescriptorCopyAttribute(descriptor, kCTFontFamilyNameAttribute));
        NSDictionary *traits =
            CFBridgingRelease(CTFontDescriptorCopyAttribute(descriptor, kCTFontTraitsAttribute));
        CTFontSymbolicTraits bits = [traits[(__bridge id)kCTFontSymbolicTrait] unsignedIntValue];
        if (!name.length || [name lengthOfBytesUsingEncoding:NSUTF8StringEncoding] > 256 ||
            !family || [family lengthOfBytesUsingEncoding:NSUTF8StringEncoding] > 1024)
          return fail(RZ_ARGUMENT, @"invalid font descriptor");
        int flags = ((bits & kCTFontBoldTrait) ? 1 : 0) | ((bits & kCTFontItalicTrait) ? 2 : 0) |
                    ((bits & kCTFontMonoSpaceTrait) ? 4 : 0) |
                    ((bits & kCTFontColorGlyphsTrait) ? 8 : 0);
        [faces addObject:@{@"postscriptName" : name, @"family" : family, @"traits" : @(flags)}];
      }
      NSData *data = text_json(@{@"version" : @1, @"faces" : faces}, NSJSONWritingSortedKeys);
      if (!data)
        return fail(RZ_ARGUMENT, @"font catalog snapshot exceeds bounds");
      session.fontCatalogData = data;
      session->fontCatalogSnapshot =
          (rinzu_native_byte_array_t){(uint8_t *)data.bytes, data.length};
      session.fontCatalogValid = session.observingEnvironment;
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
const rinzu_native_byte_array_t *rinzu_macos_font_catalog_bytes(void *raw) {
  @autoreleasepool {
    RZMacSession *session = (RZMacSession *)lookup(raw, RZ_SESSION);
    return session ? &session->fontCatalogSnapshot : NULL;
  }
}
int32_t rinzu_macos_font_info_snapshot(void *raw) {
  @autoreleasepool {
    @try {
      RZMacFont *font = (RZMacFont *)lookup(raw, RZ_FONT);
      if (!font)
        return missing();
      if (!font.infoData) {
        font.infoData = text_json(font_value(font->font), NSJSONWritingSortedKeys);
        if (!font.infoData)
          return fail(RZ_ARGUMENT, @"invalid font metadata");
        font->infoSnapshot =
            (rinzu_native_byte_array_t){(uint8_t *)font.infoData.bytes, font.infoData.length};
      }
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
const rinzu_native_byte_array_t *rinzu_macos_font_info_bytes(void *raw) {
  @autoreleasepool {
    RZMacFont *font = (RZMacFont *)lookup(raw, RZ_FONT);
    return font ? &font->infoSnapshot : NULL;
  }
}
static int64_t publish_derived_font(RZMacFont *source, CTFontRef native) {
  if (!native)
    return fail(RZ_ARGUMENT, @"font cannot resolve the requested traits or variation");
  RZMacFont *font = [RZMacFont new];
  font->font = native;
  return publish(font, RZ_FONT, source.owner);
}
int64_t rinzu_macos_font_traits(void *raw, int64_t traits) {
  @autoreleasepool {
    @try {
      RZMacFont *font = (RZMacFont *)lookup(raw, RZ_FONT);
      if (!font)
        return missing();
      if (!accepting(font))
        return fail(RZ_BUSY, @"Session is closing");
      if (traits < 0 || traits > 3)
        return fail(RZ_ARGUMENT, @"unknown font style traits");
      CTFontSymbolicTraits desired =
          ((traits & 1) ? kCTFontBoldTrait : 0) | ((traits & 2) ? kCTFontItalicTrait : 0);
      CTFontRef result = CTFontCreateCopyWithSymbolicTraits(font->font, 0, NULL, desired,
                                                            kCTFontBoldTrait | kCTFontItalicTrait);
      if (result && (font_traits_value(result) & 3) != traits) {
        CFRelease(result);
        result = NULL;
      }
      return publish_derived_font(font, result);
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
int64_t rinzu_macos_font_variation(void *raw, int64_t identifier, double value) {
  @autoreleasepool {
    @try {
      RZMacFont *font = (RZMacFont *)lookup(raw, RZ_FONT);
      if (!font)
        return missing();
      if (!accepting(font))
        return fail(RZ_BUSY, @"Session is closing");
      if (identifier < 0 || identifier > UINT32_MAX || !isfinite(value))
        return fail(RZ_ARGUMENT, @"invalid variation identifier or value");
      NSArray *axes = CFBridgingRelease(CTFontCopyVariationAxes(font->font));
      NSNumber *key = nil;
      for (NSDictionary *axis in axes) {
        NSNumber *candidate = axis[(__bridge id)kCTFontVariationAxisIdentifierKey];
        if ((uint32_t)candidate.longLongValue == identifier &&
            value >= [axis[(__bridge id)kCTFontVariationAxisMinimumValueKey] doubleValue] &&
            value <= [axis[(__bridge id)kCTFontVariationAxisMaximumValueKey] doubleValue]) {
          key = candidate;
          break;
        }
      }
      if (!key)
        return fail(RZ_ARGUMENT, @"unknown variation axis or value outside its range");
      NSDictionary *prior = CFBridgingRelease(CTFontCopyVariation(font->font));
      NSMutableDictionary *values = prior ? [prior mutableCopy] : [NSMutableDictionary new];
      values[key] = @(value);
      CTFontDescriptorRef descriptor = CTFontDescriptorCreateWithAttributes(
          (__bridge CFDictionaryRef) @{(__bridge id)kCTFontVariationAttribute : values});
      CTFontRef result = CTFontCreateCopyWithAttributes(font->font, 0, NULL, descriptor);
      CFRelease(descriptor);
      return publish_derived_font(font, result);
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
struct RZShapeGlyph {
  int64_t run, index, start, end, identity;
  double x, y, advanceX, advanceY;
};
static void draw_shape_range(CGContextRef context, CTRunRef run, const struct RZShapeGlyph *source,
                             size_t count, double anchor) {
  NSMutableData *glyphBytes = [NSMutableData dataWithLength:count * sizeof(CGGlyph)];
  NSMutableData *pointBytes = [NSMutableData dataWithLength:count * sizeof(CGPoint)];
  if (!glyphBytes || !pointBytes)
    _Exit(70);
  CGGlyph *glyphs = glyphBytes.mutableBytes;
  CGPoint *points = pointBytes.mutableBytes;
  for (size_t i = 0; i < count; i++) {
    glyphs[i] = (CGGlyph)source[i].identity;
    points[i] = CGPointMake(source[i].x - anchor, source[i].y);
  }
  CTFontRef face = (CTFontRef)CFDictionaryGetValue(CTRunGetAttributes(run), kCTFontAttributeName);
  CGAffineTransform matrix = CTRunGetTextMatrix(run);
  CTFontRef adjusted = NULL;
  if (!CGAffineTransformEqualToTransform(matrix, CTFontGetMatrix(face))) {
    adjusted = CTFontCreateCopyWithAttributes(face, 0, &matrix, NULL);
    if (!adjusted)
      _Exit(70);
  }
  CGContextSaveGState(context);
  CGContextSetTextPosition(context, 0, 0);
  CGContextSetTextMatrix(context, CGAffineTransformIdentity);
  CTFontDrawGlyphs(adjusted ?: face, glyphs, points, count, context);
  CGContextRestoreGState(context);
  if (adjusted)
    CFRelease(adjusted);
}
static int compare_text_index(const void *a, const void *b) {
  CFIndex x = *(const CFIndex *)a, y = *(const CFIndex *)b;
  return (x > y) - (x < y);
}
static BOOL text_boundary(NSString *text, CFIndex index) {
  if (index < 0 || index > (CFIndex)text.length)
    return NO;
  return index == 0 || index == (CFIndex)text.length ||
         !CFStringIsSurrogateLowCharacter([text characterAtIndex:(NSUInteger)index]);
}
int64_t rinzu_macos_text_shape(void *raw, const uint8_t *bytes, size_t length, _Bool ligatures) {
  @autoreleasepool {
    @try {
      RZMacFont *font = (RZMacFont *)lookup(raw, RZ_FONT);
      if (!font)
        return missing();
      if (!accepting(font))
        return fail(RZ_BUSY, @"Session is closing");
      NSString *plain = length <= 65536 ? text(bytes, length) : nil;
      if (!plain)
        return fail(RZ_ARGUMENT, @"invalid shaping UTF-8 (<=64 KiB)");
      RZMacText *layout = [RZMacText new];
      layout.font = font;
      layout.bytes = (int64_t)length;
      layout.attributed = [[NSAttributedString alloc]
          initWithString:plain
              attributes:@{
                (__bridge id)kCTFontAttributeName : (__bridge id)font->font,
                (__bridge id)kCTLigatureAttributeName : @(ligatures ? 1 : 0),
                (__bridge id)
                kCTForegroundColorAttributeName : (__bridge id)NSColor.whiteColor.CGColor
              }];
      layout->line =
          CTLineCreateWithAttributedString((__bridge CFAttributedStringRef)layout.attributed);
      if (!layout->line)
        _Exit(70);
      CGFloat ascent = 0, descent = 0, leading = 0;
      double advance = CTLineGetTypographicBounds(layout->line, &ascent, &descent, &leading);
      if (!isfinite(advance) || advance < 0 || advance > 8192)
        return fail(RZ_ARGUMENT, @"shaped advance exceeds 8192 points");
      if (ascent + descent + leading <= 0) {
        ascent = CTFontGetAscent(font->font);
        descent = CTFontGetDescent(font->font);
        leading = CTFontGetLeading(font->font);
      }
      CGRect ink = CTLineGetImageBounds(layout->line, NULL);
      double left = -2, top = -2, right = ceil(advance) + 2,
             bottom = ceil(ascent + descent + leading) + 2;
      if (!CGRectIsNull(ink) && !CGRectIsEmpty(ink)) {
        left = MIN(left, floor(CGRectGetMinX(ink)) - 2);
        top = MIN(top, floor(ascent - CGRectGetMaxY(ink)) - 2);
        right = MAX(right, ceil(CGRectGetMaxX(ink)) + 2);
        bottom = MAX(bottom, ceil(ascent - CGRectGetMinY(ink)) + 2);
      }
      layout->metrics = (struct MacTextMetrics){advance,
                                                ascent + descent + leading,
                                                ascent,
                                                ascent,
                                                descent,
                                                leading,
                                                left,
                                                top,
                                                right - left,
                                                bottom - top,
                                                1};
      NSArray *runs = (__bridge NSArray *)CTLineGetGlyphRuns(layout->line);
      if (runs.count > 4096)
        return fail(RZ_ARGUMENT, @"shape exceeds 4096 runs");
      CFIndex glyphCount = CTLineGetGlyphCount(layout->line);
      if (glyphCount < 0 || glyphCount > 65536)
        return fail(RZ_ARGUMENT, @"shape exceeds 65536 glyphs");
      NSMutableData *records =
          [NSMutableData dataWithCapacity:(NSUInteger)glyphCount * sizeof(struct RZShapeGlyph)];
      NSMutableArray *runValues = [NSMutableArray arrayWithCapacity:runs.count];
      int64_t total = 0;
      for (NSUInteger r = 0; r < runs.count; ++r) {
        CTRunRef run = (__bridge CTRunRef)runs[r];
        CFIndex count = CTRunGetGlyphCount(run);
        CFRange range = CTRunGetStringRange(run);
        if (count < 0 || count > 65536 - total || range.length < 0 ||
            !text_boundary(plain, range.location) ||
            !text_boundary(plain, range.location + range.length))
          return fail(RZ_ARGUMENT, @"invalid CoreText run range or glyph count");
        NSMutableData *g = [NSMutableData dataWithLength:(NSUInteger)count * sizeof(CGGlyph)];
        NSMutableData *p = [NSMutableData dataWithLength:(NSUInteger)count * sizeof(CGPoint)];
        NSMutableData *a = [NSMutableData dataWithLength:(NSUInteger)count * sizeof(CGSize)];
        NSMutableData *s = [NSMutableData dataWithLength:((NSUInteger)count + 1) * sizeof(CFIndex)];
        if (!g || !p || !a || !s)
          _Exit(70);
        if (count) {
          CTRunGetGlyphs(run, CFRangeMake(0, 0), g.mutableBytes);
          CTRunGetPositions(run, CFRangeMake(0, 0), p.mutableBytes);
          CTRunGetAdvances(run, CFRangeMake(0, 0), a.mutableBytes);
          CTRunGetStringIndices(run, CFRangeMake(0, 0), s.mutableBytes);
        }
        CFIndex *indices = s.mutableBytes;
        CFIndex runEnd = range.location + range.length;
        indices[count] = runEnd;
        CFIndex sortedThrough = 1;
        while (sortedThrough < count && indices[sortedThrough - 1] <= indices[sortedThrough])
          ++sortedThrough;
        BOOL ordered = sortedThrough >= count;
        NS_VALID_UNTIL_END_OF_SCOPE NSMutableData *sorted = nil;
        if (!ordered) {
          sorted = [s mutableCopy];
          qsort(sorted.mutableBytes, (size_t)count + 1, sizeof(CFIndex), compare_text_index);
        }
        const CFIndex *cuts = sorted.bytes;
        NSMutableArray *glyphs = [NSMutableArray arrayWithCapacity:(NSUInteger)count];
        CFIndex next = 0;
        for (CFIndex i = 0; i < count; ++i) {
          CFIndex start = indices[i], end;
          if (ordered) {
            if (next <= i) {
              next = i + 1;
              while (next < count && indices[next] == start)
                ++next;
            }
            end = indices[next];
          } else {
            CFIndex low = 0, high = count + 1;
            while (low < high) {
              CFIndex middle = low + (high - low) / 2;
              if (cuts[middle] <= start)
                low = middle + 1;
              else
                high = middle;
            }
            end = low <= count ? cuts[low] : start;
          }
          if (start < range.location || start >= runEnd || end <= start || end > runEnd ||
              !text_boundary(plain, start) || !text_boundary(plain, end))
            return fail(RZ_ARGUMENT, @"invalid CoreText cluster boundary");
          CGPoint point = ((CGPoint *)p.bytes)[i];
          CGSize delta = ((CGSize *)a.bytes)[i];
          struct RZShapeGlyph value = {
              (int64_t)r, i,       start,       end,         ((CGGlyph *)g.bytes)[i],
              point.x,    point.y, delta.width, delta.height};
          [records appendBytes:&value length:sizeof(value)];
          [glyphs addObject:@{
            @"identity" : @(value.identity),
            @"start" : @(value.start),
            @"end" : @(value.end),
            @"x" : @(value.x),
            @"y" : @(value.y),
            @"advanceX" : @(value.advanceX),
            @"advanceY" : @(value.advanceY)
          }];
        }
        CTFontRef face =
            (CTFontRef)CFDictionaryGetValue(CTRunGetAttributes(run), kCTFontAttributeName);
        NSDictionary *info = face ? font_value(face) : nil;
        if (!info)
          return fail(RZ_ARGUMENT, @"invalid CoreText run face");
        [runValues addObject:@{
          @"start" : @(range.location),
          @"end" : @(range.location + range.length),
          @"rtl" : @((BOOL)((CTRunGetStatus(run) & kCTRunStatusRightToLeft) != 0)),
          @"isFallback" : @((BOOL)!CFEqual(face, font->font)),
          @"font" : info,
          @"matrix" : text_matrix_value(CTRunGetTextMatrix(run)),
          @"glyphs" : glyphs
        }];
        total += count;
      }
      // Preserve array order. Sorting every glyph's object keys adds work to shaping.
      NSData *data = text_json(
          @{
            @"version" : @1,
            @"utf16Length" : @(plain.length),
            @"advance" : @(advance),
            @"runs" : runValues
          },
          0);
      if (!data)
        return fail(RZ_ARGUMENT, @"shape snapshot exceeds 16 MiB or has non-finite geometry");
      layout.shapeData = data;
      layout.glyphData = records;
      layout->shapeSnapshot = (rinzu_native_byte_array_t){(uint8_t *)data.bytes, data.length};
      return publish(layout, RZ_TEXT, font.owner);
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
int32_t rinzu_macos_text_shape_snapshot(void *raw) {
  @autoreleasepool {
    RZMacText *layout = (RZMacText *)lookup(raw, RZ_TEXT);
    if (!layout)
      return missing();
    return layout->line && !layout.fragment
               ? 0
               : fail(RZ_ARGUMENT, @"shaping requires an original single-line shape");
  }
}
const rinzu_native_byte_array_t *rinzu_macos_text_shape_bytes(void *raw) {
  @autoreleasepool {
    RZMacText *layout = (RZMacText *)lookup(raw, RZ_TEXT);
    return layout ? &layout->shapeSnapshot : NULL;
  }
}
int64_t rinzu_macos_text_fragment(void *raw, int64_t start, int64_t end) {
  @autoreleasepool {
    @try {
      RZMacText *source = (RZMacText *)lookup(raw, RZ_TEXT);
      if (!source)
        return missing();
      NSString *plain = source.attributed.string;
      if (!accepting(source))
        return fail(RZ_BUSY, @"Session is closing");
      if (!source->line || source.fragment || start < 0 || end <= start ||
          end > (int64_t)plain.length || !text_boundary(plain, start) || !text_boundary(plain, end))
        return fail(RZ_ARGUMENT, @"invalid shaped fragment range");
      const struct RZShapeGlyph *glyphs = source.glyphData.bytes;
      size_t count = source.glyphData.length / sizeof(*glyphs);
      BOOL selected = NO;
      double anchor = 0;
      CGRect ink = CGRectNull;
      NSArray *runs = (__bridge NSArray *)CTLineGetGlyphRuns(source->line);
      for (size_t i = 0; i < count; ++i) {
        const struct RZShapeGlyph *g = glyphs + i;
        if ((g->start < start && start < g->end) || (g->start < end && end < g->end))
          return fail(RZ_ARGUMENT, @"fragment boundary splits a shaping cluster");
        if (g->start >= start && g->start < end) {
          if (!selected) {
            selected = YES;
            anchor = g->x;
          }
          CGRect bounds = CTRunGetImageBounds((__bridge CTRunRef)runs[(NSUInteger)g->run], NULL,
                                              CFRangeMake(g->index, 1));
          if (!CGRectIsNull(bounds) && !CGRectIsEmpty(bounds))
            ink = CGRectUnion(ink, bounds);
        }
      }
      RZMacText *layout = [RZMacText new];
      layout.font = source.font;
      layout.attributed = source.attributed;
      layout->line = (CTLineRef)CFRetain(source->line);
      layout.glyphData = source.glyphData;
      layout.fragment = YES;
      layout.rangeStart = start;
      layout.rangeEnd = end;
      layout.anchorX = anchor;
      double left = 0, top = 0, width = 1, height = 1, inkWidth = 0, inkHeight = 0;
      if (!CGRectIsNull(ink) && !CGRectIsEmpty(ink)) {
        left = floor(CGRectGetMinX(ink) - anchor) - 2;
        top = -ceil(CGRectGetMaxY(ink)) - 2;
        width = ceil(CGRectGetMaxX(ink) - anchor) + 2 - left;
        height = -floor(CGRectGetMinY(ink)) + 2 - top;
        inkWidth = ink.size.width;
        inkHeight = ink.size.height;
      }
      layout->metrics = (struct MacTextMetrics){inkWidth,
                                                inkHeight,
                                                0,
                                                source->metrics.ascent,
                                                source->metrics.descent,
                                                source->metrics.leading,
                                                left,
                                                top,
                                                width,
                                                height,
                                                1};
      return publish(layout, RZ_TEXT, source.owner);
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}

// Immutable CoreText layouts belong to the Session. Raster textures are
// independent snapshots, so GPU leases never retain a mutable text engine.
int64_t rinzu_macos_font_create(void *raw, const uint8_t *bytes, size_t length, double size,
                                _Bool bold) {
  @autoreleasepool {
    @try {
      RZMacSession *session = (RZMacSession *)lookup(raw, RZ_SESSION);
      if (!session)
        return missing();
      if (!accepting(session))
        return fail(RZ_BUSY, @"Session is closing");
      NSString *name = length <= 256 ? text(bytes, length) : nil;
      if (!name || !isfinite(size) || size < 1 || size > 512)
        return fail(RZ_ARGUMENT, @"invalid font name or point size (1..512)");
      NSFont *native =
          length
              ? [NSFont fontWithName:name size:size]
              : [NSFont systemFontOfSize:size weight:bold ? NSFontWeightBold : NSFontWeightRegular];
      if (!native)
        return fail(RZ_ARGUMENT, @"font was not found");
      if (length && bold)
        native = [[NSFontManager sharedFontManager] convertFont:native toHaveTrait:NSBoldFontMask];
      RZMacFont *font = [RZMacFont new];
      font->font = CTFontCreateWithName((__bridge CFStringRef)native.fontName, size, NULL);
      if (!font->font)
        _Exit(70);
      return publish(font, RZ_FONT, session);
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
void *rinzu_macos_font(int64_t identity) {
  @autoreleasepool {
    return by_id(identity, RZ_FONT);
  }
}
int32_t rinzu_macos_font_metrics(void *raw, struct MacFontMetrics *output) {
  @autoreleasepool {
    RZMacFont *font = (RZMacFont *)lookup(raw, RZ_FONT);
    if (!font)
      return missing();
    if (!output)
      return fail(RZ_ARGUMENT, @"missing font metrics output");
    *output = (struct MacFontMetrics){CTFontGetAscent(font->font),
                                      CTFontGetDescent(font->font),
                                      CTFontGetLeading(font->font),
                                      CTFontGetUnderlinePosition(font->font),
                                      CTFontGetUnderlineThickness(font->font),
                                      CTFontGetUnitsPerEm(font->font)};
    return 0;
  }
}
int32_t rinzu_macos_font_destroy(void *raw) {
  @autoreleasepool {
    @try {
      RZMacFont *font = (RZMacFont *)lookup(raw, RZ_FONT);
      if (!font)
        return missing();
      for (RZMacHandle *handle in handles.allValues)
        if (handle.kind == RZ_TEXT && ((RZMacText *)handle).font == font)
          return fail(RZ_BUSY, @"Font still owns text layouts");
      CFRelease(font->font);
      font->font = NULL;
      font.infoData = nil;
      font->infoSnapshot = (rinzu_native_byte_array_t){0};
      retire(font);
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
int64_t rinzu_macos_text_layout(void *raw, const uint8_t *bytes, size_t length, double width,
                                int64_t alignment) {
  @autoreleasepool {
    CTParagraphStyleRef paragraph = NULL;
    CTFramesetterRef setter = NULL;
    CGPathRef path = NULL;
    @try {
      RZMacFont *font = (RZMacFont *)lookup(raw, RZ_FONT);
      if (!font)
        return missing();
      if (!accepting(font))
        return fail(RZ_BUSY, @"Session is closing");
      NSString *plain = length <= 65536 ? text(bytes, length) : nil;
      if (!plain || !isfinite(width) || width < 0 || width > 8192 || alignment < 0 || alignment > 2)
        return fail(RZ_ARGUMENT, @"invalid text (<=64 KiB), wrap width (0..8192) or alignment");
      // A zero-width final character keeps an empty/trailing line measurable.
      NSString *content = !plain.length || [plain hasSuffix:@"\n"]
                              ? [plain stringByAppendingString:@"\u200b"]
                              : plain;
      CTTextAlignment align = alignment == 0   ? kCTTextAlignmentLeft
                              : alignment == 1 ? kCTTextAlignmentCenter
                                               : kCTTextAlignmentRight;
      CTLineBreakMode wrap = kCTLineBreakByWordWrapping;
      CTParagraphStyleSetting settings[] = {
          {kCTParagraphStyleSpecifierAlignment, sizeof(align), &align},
          {kCTParagraphStyleSpecifierLineBreakMode, sizeof(wrap), &wrap}};
      paragraph = CTParagraphStyleCreate(settings, 2);
      RZMacText *layout = [RZMacText new];
      layout.font = font;
      layout.bytes = (int64_t)length;
      layout.attributed = [[NSAttributedString alloc]
          initWithString:content
              attributes:@{
                (id)kCTFontAttributeName : (__bridge id)font->font,
                (id)kCTParagraphStyleAttributeName : (__bridge id)paragraph,
                (id)kCTForegroundColorAttributeName : (__bridge id)NSColor.whiteColor.CGColor
              }];
      setter = CTFramesetterCreateWithAttributedString(
          (__bridge CFAttributedStringRef)layout.attributed);
      if (!paragraph || !setter)
        _Exit(70);
      CFRange fitted = {0};
      CGSize suggested = CTFramesetterSuggestFrameSizeWithConstraints(
          setter, CFRangeMake(0, 0), NULL, CGSizeMake(width > 0 ? width : CGFLOAT_MAX, 8192),
          &fitted);
      if ((NSUInteger)fitted.length != layout.attributed.length || !isfinite(suggested.width) ||
          !isfinite(suggested.height) || suggested.height > 8192 || suggested.width > 8192)
        return fail(RZ_ARGUMENT, @"text exceeds the bounded layout area");
      double column = width > 0 ? width : MAX(1.0, ceil(suggested.width));
      layout.frameHeight = 8192;
      path = CGPathCreateWithRect(CGRectMake(0, 0, column, layout.frameHeight), NULL);
      layout->frame = CTFramesetterCreateFrame(setter, CFRangeMake(0, 0), path, NULL);
      if (!path || !layout->frame)
        _Exit(70);
      CFArrayRef lines = CTFrameGetLines(layout->frame);
      CFIndex count = CFArrayGetCount(lines);
      CFRange visible = CTFrameGetVisibleStringRange(layout->frame);
      if (count < 1 || count > 1024 || (NSUInteger)visible.length != layout.attributed.length)
        return fail(RZ_ARGUMENT, @"text exceeds 1024 lines or the layout bounds");
      CGPoint origins[1024];
      CTFrameGetLineOrigins(layout->frame, CFRangeMake(0, count), origins);
      CGFloat ascent = 0, descent = 0, leading = 0, lastDescent = 0;
      double measured = 0;
      CGRect ink = CGRectNull;
      for (CFIndex i = 0; i < count; ++i) {
        CGFloat a = 0, d = 0, l = 0;
        double advance = CTLineGetTypographicBounds(CFArrayGetValueAtIndex(lines, i), &a, &d, &l);
        measured = MAX(measured, advance);
        CGRect bounds = CTLineGetImageBounds(CFArrayGetValueAtIndex(lines, i), NULL);
        if (!CGRectIsNull(bounds) && !CGRectIsEmpty(bounds))
          ink = CGRectUnion(ink, CGRectOffset(bounds, origins[i].x, origins[i].y));
        if (!i) {
          ascent = a;
          descent = d;
          leading = l;
        }
        if (i == count - 1)
          lastDescent = d;
      }
      double height = ceil(layout.frameHeight - origins[count - 1].y + lastDescent);
      if (!isfinite(height) || height <= 0 || height > 8192)
        return fail(RZ_ARGUMENT, @"text height exceeds layout bounds");
      double logicalWidth = width > 0 ? column : ceil(measured);
      double left = -2, top = -2, right = logicalWidth + 2, bottom = height + 2;
      if (!CGRectIsNull(ink)) {
        left = MIN(left, floor(CGRectGetMinX(ink)) - 2);
        top = MIN(top, floor(layout.frameHeight - CGRectGetMaxY(ink)) - 2);
        right = MAX(right, ceil(CGRectGetMaxX(ink)) + 2);
        bottom = MAX(bottom, ceil(layout.frameHeight - CGRectGetMinY(ink)) + 2);
      }
      layout->metrics =
          (struct MacTextMetrics){logicalWidth, height,        layout.frameHeight - origins[0].y,
                                  ascent,       descent,       leading,
                                  left,         top,           right - left,
                                  bottom - top, (int64_t)count};
      return publish(layout, RZ_TEXT, font.owner);
    } @catch (NSException *exception) {
      return caught(exception);
    } @finally {
      if (path)
        CGPathRelease(path);
      if (setter)
        CFRelease(setter);
      if (paragraph)
        CFRelease(paragraph);
    }
  }
}
void *rinzu_macos_text(int64_t identity) {
  @autoreleasepool {
    return by_id(identity, RZ_TEXT);
  }
}
int32_t rinzu_macos_text_metrics(void *raw, struct MacTextMetrics *output) {
  @autoreleasepool {
    RZMacText *layout = (RZMacText *)lookup(raw, RZ_TEXT);
    if (!layout)
      return missing();
    if (!output)
      return fail(RZ_ARGUMENT, @"missing text metrics output");
    *output = layout->metrics;
    return 0;
  }
}
int64_t rinzu_macos_text_texture(void *device_raw, void *text_raw, double scale) {
  @autoreleasepool {
    CGColorSpaceRef color = NULL;
    CGContextRef context = NULL;
    @try {
      RZMacDevice *device = (RZMacDevice *)lookup(device_raw, RZ_DEVICE);
      RZMacText *layout = (RZMacText *)lookup(text_raw, RZ_TEXT);
      if (!device || !layout)
        return missing();
      if (!accepting(device))
        return fail(RZ_BUSY, @"Session is closing");
      if (device.owner != layout.owner || !isfinite(scale) || scale < 0.25 || scale > 4)
        return fail(RZ_ARGUMENT, @"invalid text Device or raster scale (0.25..4)");
      double w = ceil(layout->metrics.rasterWidth * scale),
             h = ceil(layout->metrics.rasterHeight * scale);
      if (!isfinite(w) || !isfinite(h) || w < 1 || h < 1 || w > 8192 || h > 8192 ||
          !texture_size((int64_t)w, (int64_t)h))
        return fail(RZ_ARGUMENT, @"text raster exceeds the Texture size limit");
      NSUInteger width = (NSUInteger)w, height = (NSUInteger)h;
      NSMutableData *pixels = [NSMutableData dataWithLength:width * height * 4];
      if (!pixels)
        _Exit(70);
      color = CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
      context = CGBitmapContextCreate(pixels.mutableBytes, width, height, 8, width * 4, color,
                                      kCGImageAlphaPremultipliedLast | kCGBitmapByteOrder32Big);
      if (!context)
        _Exit(70);
      CGContextSetShouldAntialias(context, true);
      CGContextSetShouldSmoothFonts(context, false);
      CGContextSetTextMatrix(context, CGAffineTransformIdentity);
      CGContextTranslateCTM(context, -layout->metrics.left * scale,
                            height + layout->metrics.top * scale);
      CGContextScaleCTM(context, scale, scale);
      if (layout->line) {
        CGContextTranslateCTM(context, 0, layout.fragment ? 0 : -layout->metrics.baseline);
        if (!layout.fragment) {
          CTLineDraw(layout->line, context);
        } else {
          CGContextSetRGBFillColor(context, 1, 1, 1, 1);
          NSArray *runs = (__bridge NSArray *)CTLineGetGlyphRuns(layout->line);
          const struct RZShapeGlyph *glyphs = layout.glyphData.bytes;
          size_t count = layout.glyphData.length / sizeof(*glyphs);
          size_t first = 0;
          while (first < count) {
            const struct RZShapeGlyph *g = glyphs + first;
            if (g->start < layout.rangeStart || g->start >= layout.rangeEnd) {
              first++;
              continue;
            }
            size_t end = first + 1;
            while (end < count && glyphs[end].run == g->run &&
                   glyphs[end].start >= layout.rangeStart && glyphs[end].start < layout.rangeEnd)
              end++;
            draw_shape_range(context, (__bridge CTRunRef)runs[(NSUInteger)g->run], g, end - first,
                             layout.anchorX);
            first = end;
          }
        }
      } else {
        CGContextTranslateCTM(context, 0, -layout.frameHeight);
        CTFrameDraw(layout->frame, context);
      }
      RZMacTexture *texture = new_texture(device, (int64_t)width, (int64_t)height, 1, 1);
      if (!texture)
        return RZ_ARGUMENT;
      [texture.texture replaceRegion:MTLRegionMake2D(0, 0, width, height)
                         mipmapLevel:0
                           withBytes:pixels.bytes
                         bytesPerRow:width * 4];
      return publish(texture, RZ_TEXTURE, device.owner);
    } @catch (NSException *exception) {
      return caught(exception);
    } @finally {
      if (context)
        CGContextRelease(context);
      if (color)
        CGColorSpaceRelease(color);
    }
  }
}
int32_t rinzu_macos_text_destroy(void *raw) {
  @autoreleasepool {
    @try {
      RZMacText *layout = (RZMacText *)lookup(raw, RZ_TEXT);
      if (!layout)
        return missing();
      if (layout->frame)
        CFRelease(layout->frame);
      layout->frame = NULL;
      if (layout->line)
        CFRelease(layout->line);
      layout->line = NULL;
      layout.shapeData = nil;
      layout.glyphData = nil;
      layout->shapeSnapshot = (rinzu_native_byte_array_t){0};
      layout.attributed = nil;
      layout.font = nil;
      retire(layout);
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}

// A deadline scheduler, not a display-link callback. It holds native state only.
// One-shot timers exist only for an admitted reader with visible dirty/animated work.
static BOOL frame_visible(RZMacFrameClock *clock) {
  RZMacView *view = clock.view;
  NSWindow *window = view.view.window;
  CGSize pixels = view.metalLayer.drawableSize;
  return clock && !clock.stopped && view && !view.closed && clock.owner.running && window &&
         window.visible && selected_tab(window) && !window.miniaturized &&
         !view.view.hiddenOrHasHiddenAncestor &&
         (window.occlusionState & NSWindowOcclusionStateVisible) &&
         view.view.bounds.size.width > 0 && view.view.bounds.size.height > 0 && pixels.width > 0 &&
         pixels.height > 0;
}
static void publish_frame(RZMacFrameClock *current) {
  if (!current || current.closed)
    return;
  @try {
    if (!current.token || rinzu_native_completion_is_done(&current->completion.base) ||
        !frame_visible(current) || current.view.scopeWindow.previewingLiveResize ||
        (!current.dirty && !current.animating))
      return;
    CGSize size = current.view.metalLayer.drawableSize;
    if (size.width <= 0 || size.height <= 0)
      return;
    double stamp = CACurrentMediaTime();
    if (current.ticks == INT64_MAX)
      _Exit(70);
    current->info = (struct MacFrameInfo){
        ++current.ticks,         (int64_t)size.width,
        (int64_t)size.height,    current.view.view.window.backingScaleFactor,
        stamp - current.started, current.lastTick > 0 ? stamp - current.lastTick : 0};
    current.lastTick = stamp;
    current.dirty = NO;
    current.available = YES;
    rinzu_native_completion_v2_publish(&current->completion);
  } @catch (NSException *exception) {
    current.failure = caught(exception);
    stop_frame(current);
  }
}
static void arm_frame(RZMacFrameClock *clock) {
  if (!clock || clock.stopped || !clock.token || clock.timer ||
      rinzu_native_completion_is_done(&clock->completion.base) ||
      (!clock.dirty && !clock.animating) || !frame_visible(clock) ||
      clock.view.scopeWindow.previewingLiveResize)
    return;
  double now = CACurrentMediaTime();
  double deadline = MAX(now, clock.lastTick + MAX(clock.interval, clock.retryDelay));
  BOOL display = NO;
  if (@available(macOS 14.0, *)) {
    if (clock.displayLink && !clock.displayLink.paused)
      return;
    display = clock.displayPaced;
    if (display && deadline <= now + clock.interval + 0.0001) {
      if (!clock.displayLink) {
        clock.displayLink = [clock.view.view displayLinkWithTarget:clock
                                                          selector:@selector(displayFrame:)];
        if (!clock.displayLink)
          _Exit(70);
        int64_t maximum = MIN((int64_t)llround(1.0 / clock.interval),
                              MAX(1, clock.view.view.window.screen.maximumFramesPerSecond));
        clock.displayLink.preferredFrameRateRange =
            CAFrameRateRangeMake((float)maximum, (float)maximum, (float)maximum);
        clock->timing.source = 1;
        clock->timing.maximumFPS = maximum;
        [clock.displayLink addToRunLoop:NSRunLoop.mainRunLoop forMode:NSRunLoopCommonModes];
      }
      clock->timing.source = 1;
      int64_t screenRate = MIN((int64_t)llround(1.0 / clock.interval),
                               MAX(1, clock.view.view.window.screen.maximumFramesPerSecond));
      clock->timing.maximumFPS = screenRate;
      clock.displayLink.preferredFrameRateRange =
          CAFrameRateRangeMake((float)screenRate, (float)screenRate, (float)screenRate);
      clock.displayLink.paused = NO;
      return;
    }
  }
  clock->timing.source = 0;
  if (!display) {
    clock->timing.maximumFPS = (int64_t)llround(1.0 / clock.interval);
    clock->timing.period = clock.interval;
  }
  __weak RZMacFrameClock *weak = clock;
  NSTimer *timer = [NSTimer timerWithTimeInterval:MAX(0.0001, deadline - now)
                                          repeats:NO
                                            block:^(NSTimer *tick) {
                                              (void)tick;
                                              @autoreleasepool {
                                                __attribute__((objc_precise_lifetime))
                                                RZMacFrameClock *current = weak;
                                                if (!current || current.closed)
                                                  return;
                                                current.timer = nil;
                                                if (display)
                                                  arm_frame(current);
                                                else
                                                  publish_frame(current);
                                              }
                                            }];
  if (!timer)
    _Exit(70);
  timer.tolerance = MIN(clock.interval / 8, 0.002);
  clock.timer = timer;
  [NSRunLoop.mainRunLoop addTimer:timer forMode:NSRunLoopCommonModes];
}
static void pause_frame_sources(RZMacFrameClock *clock) {
  [clock.timer invalidate];
  clock.timer = nil;
  if (@available(macOS 14.0, *))
    clock.displayLink.paused = YES;
}
static void refresh_frame(RZMacFrameClock *clock, BOOL dirty) {
  if (!clock || clock.stopped)
    return;
  if (dirty) {
    if (clock.requests == INT64_MAX || clock.coalesced == INT64_MAX)
      _Exit(70);
    ++clock.requests;
    if (clock.dirty)
      ++clock.coalesced;
    clock.dirty = YES;
  }
  BOOL visible = frame_visible(clock);
  if (visible && !clock.wasVisible) {
    clock.dirty = YES;
    clock.retryDelay = 0;
  }
  clock.wasVisible = visible;
  if (!visible)
    pause_frame_sources(clock);
  else
    arm_frame(clock);
}
static void stop_frame(RZMacFrameClock *clock) {
  if (!clock)
    return;
  [clock.timer invalidate];
  clock.timer = nil;
  if (@available(macOS 14.0, *)) {
    [clock.displayLink invalidate];
    clock.displayLink = nil;
  }
  clock.stopped = YES;
  clock.available = NO;
  if (clock.token && !rinzu_native_completion_is_done(&clock->completion.base))
    rinzu_native_completion_v2_publish(&clock->completion);
}
static void stop_frames(RZMacSession *session, RZMacWindow *window) {
  for (RZMacHandle *handle in handles.allValues)
    if (handle.kind == RZ_FRAME_CLOCK && handle.owner == session) {
      RZMacFrameClock *clock = (RZMacFrameClock *)handle;
      if (!window || clock.view.rootWindow == window || clock.view.scopeWindow == window)
        stop_frame(clock);
    }
}
int64_t rinzu_macos_surface_scoped(void *device_raw, void *window_raw, const struct MacRect *rect) {
  @autoreleasepool {
    @try {
      RZMacDevice *device = (RZMacDevice *)lookup(device_raw, RZ_DEVICE);
      RZMacWindow *window = (RZMacWindow *)lookup(window_raw, RZ_WINDOW);
      if (!device || !window)
        return missing();
      if (device.owner != window.owner)
        return fail(RZ_ARGUMENT, @"surface belongs to another Session");
      if (!accepting(window))
        return fail(RZ_BUSY, @"Window is closing");
      int64_t id = create_view(device.owner, rect, device);
      if (id > 0)
        ((RZMacView *)lookup((void *)(uintptr_t)id, RZ_VIEW)).scopeWindow = window;
      return id;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
int64_t rinzu_macos_frame_create(void *raw, int64_t fps) {
  @autoreleasepool {
    @try {
      RZMacView *view = (RZMacView *)lookup(raw, RZ_VIEW);
      if (!view)
        return missing();
      if (!view.device || fps < 1 || fps > 240)
        return fail(RZ_ARGUMENT, @"FrameClock requires a Metal surface and fps 1..240");
      if (!accepting(view) || view.clock)
        return fail(RZ_BUSY, @"surface is closing or already owns a FrameClock");
      NSUInteger count = 0;
      for (RZMacHandle *handle in handles.allValues)
        count += handle.kind == RZ_FRAME_CLOCK && handle.owner == view.owner;
      if (count >= 256)
        return fail(RZ_BUSY, @"Session FrameClock limit is 256");
      RZMacFrameClock *clock = [RZMacFrameClock new];
      clock.view = view;
      clock.interval = 1.0 / (double)fps;
      clock.started = CACurrentMediaTime();
      clock.dirty = YES;
      clock.requests = 1;
      rinzu_native_completion_v2_init(&clock->completion);
      int64_t id = publish(clock, RZ_FRAME_CLOCK, view.owner);
      view.clock = clock;
      return id;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
int64_t rinzu_macos_frame_create_display(void *raw, int64_t maximum_fps) {
  int64_t identity = rinzu_macos_frame_create(raw, maximum_fps);
  if (identity > 0) {
    RZMacFrameClock *clock = (RZMacFrameClock *)lookup((void *)(uintptr_t)identity, RZ_FRAME_CLOCK);
    clock.displayPaced = YES;
  }
  return identity;
}
int32_t rinzu_macos_frame_timing(void *raw, struct MacFrameTiming *output) {
  @autoreleasepool {
    RZMacFrameClock *clock = (RZMacFrameClock *)lookup(raw, RZ_FRAME_CLOCK);
    if (!clock)
      return missing();
    if (!output)
      return fail(RZ_ARGUMENT, @"missing frame timing output");
    *output = clock->timing;
    return 0;
  }
}
void *rinzu_macos_frame(int64_t identity) {
  @autoreleasepool {
    return by_id(identity, RZ_FRAME_CLOCK);
  }
}
int32_t rinzu_macos_frame_state(void *raw) {
  @autoreleasepool {
    RZMacFrameClock *clock = (RZMacFrameClock *)lookup(raw, RZ_FRAME_CLOCK);
    if (!clock)
      return missing();
    return clock.stopped || (!clock.owner.running && clock.owner.hasRun) ? 2
           : clock.owner.running                                         ? 1
                                                                         : 0;
  }
}
int32_t rinzu_macos_frame_request(void *raw) {
  @autoreleasepool {
    @try {
      RZMacFrameClock *clock = (RZMacFrameClock *)lookup(raw, RZ_FRAME_CLOCK);
      if (!clock)
        return missing();
      if (clock.stopped)
        return fail(RZ_BUSY, @"FrameClock is stopped");
      refresh_frame(clock, YES);
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
int32_t rinzu_macos_frame_animating(void *raw, _Bool enabled) {
  @autoreleasepool {
    @try {
      RZMacFrameClock *clock = (RZMacFrameClock *)lookup(raw, RZ_FRAME_CLOCK);
      if (!clock)
        return missing();
      if (clock.stopped)
        return fail(RZ_BUSY, @"FrameClock is stopped");
      clock.animating = enabled;
      if (!enabled && !clock.dirty)
        pause_frame_sources(clock);
      arm_frame(clock);
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
int32_t rinzu_macos_frame_retry(void *raw) {
  @autoreleasepool {
    RZMacFrameClock *clock = (RZMacFrameClock *)lookup(raw, RZ_FRAME_CLOCK);
    if (!clock)
      return missing();
    if (clock.stopped)
      return fail(RZ_BUSY, @"FrameClock is stopped");
    if (clock.retries == INT64_MAX)
      _Exit(70);
    ++clock.retries;
    clock.retryDelay = MIN(0.25, MAX(clock.interval, clock.retryDelay * 2));
    refresh_frame(clock, YES);
    return 0;
  }
}
int32_t rinzu_macos_frame_presented(void *raw) {
  @autoreleasepool {
    RZMacFrameClock *clock = (RZMacFrameClock *)lookup(raw, RZ_FRAME_CLOCK);
    if (!clock)
      return missing();
    clock.retryDelay = 0;
    return 0;
  }
}
int32_t rinzu_macos_frame_statistics(void *raw, struct MacFrameStatistics *output) {
  @autoreleasepool {
    RZMacFrameClock *clock = (RZMacFrameClock *)lookup(raw, RZ_FRAME_CLOCK);
    if (!clock)
      return missing();
    if (!output)
      return fail(RZ_ARGUMENT, @"missing FrameClock statistics output");
    *output = (struct MacFrameStatistics){
        clock.requests,
        clock.coalesced,
        clock.ticks,
        clock.retries,
        clock.token && !rinzu_native_completion_is_done(&clock->completion.base),
        frame_visible(clock),
        clock.animating,
        clock.stopped};
    return 0;
  }
}
int32_t rinzu_macos_frame_wait_begin(void *raw, int64_t token) {
  @autoreleasepool {
    @try {
      RZMacFrameClock *clock = (RZMacFrameClock *)lookup(raw, RZ_FRAME_CLOCK);
      if (!clock)
        return missing();
      if (clock.token || token <= 0 || token > next_waiter ||
          (!clock.owner.running && !clock.stopped))
        return fail(RZ_BUSY, @"FrameClock requires a running Session and a unique reader");
      clock.token = token;
      clock.available = NO;
      rinzu_native_completion_v2_init(&clock->completion);
      if (clock.stopped)
        rinzu_native_completion_v2_publish(&clock->completion);
      else
        arm_frame(clock);
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
_Bool rinzu_macos_frame_wait_owned(void *raw, int64_t token) {
  @autoreleasepool {
    RZMacFrameClock *clock = (RZMacFrameClock *)lookup(raw, RZ_FRAME_CLOCK);
    return clock && token > 0 && clock.token == token;
  }
}
void *rinzu_macos_frame_completion(void *raw, int64_t token) {
  @autoreleasepool {
    RZMacFrameClock *clock = (RZMacFrameClock *)lookup(raw, RZ_FRAME_CLOCK);
    return clock && token > 0 && clock.token == token ? &clock->completion : NULL;
  }
}
int32_t rinzu_macos_frame_take(void *raw, int64_t token, struct MacFrameInfo *output) {
  @autoreleasepool {
    RZMacFrameClock *clock = (RZMacFrameClock *)lookup(raw, RZ_FRAME_CLOCK);
    if (!clock)
      return missing();
    if (token <= 0 || clock.token != token ||
        !rinzu_native_completion_is_done(&clock->completion.base))
      return fail(RZ_BUSY, @"FrameClock result is not physically published");
    if (!output)
      return fail(RZ_ARGUMENT, @"missing frame output");
    *output = clock->info;
    return clock.failure ? clock.failure : clock.available ? 1 : 0;
  }
}
int32_t rinzu_macos_frame_cancel(void *raw, int64_t token) {
  @autoreleasepool {
    RZMacFrameClock *clock = (RZMacFrameClock *)lookup(raw, RZ_FRAME_CLOCK);
    if (!clock)
      return missing();
    if (token <= 0 || clock.token != token)
      return fail(RZ_BUSY, @"FrameClock reader token mismatch");
    pause_frame_sources(clock);
    if (!rinzu_native_completion_is_done(&clock->completion.base)) {
      clock.available = NO;
      rinzu_native_completion_v2_publish(&clock->completion);
    }
    return 0;
  }
}
int32_t rinzu_macos_frame_finish(void *raw, int64_t token) {
  @autoreleasepool {
    RZMacFrameClock *clock = (RZMacFrameClock *)lookup(raw, RZ_FRAME_CLOCK);
    if (!clock)
      return missing();
    if (token <= 0 || clock.token != token ||
        !rinzu_native_completion_is_done(&clock->completion.base))
      return fail(RZ_BUSY, @"FrameClock finish requires physical publication");
    clock.token = 0;
    return 0;
  }
}
int32_t rinzu_macos_frame_stop(void *raw) {
  @autoreleasepool {
    RZMacFrameClock *clock = (RZMacFrameClock *)lookup(raw, RZ_FRAME_CLOCK);
    if (!clock)
      return missing();
    stop_frame(clock);
    return 0;
  }
}
int32_t rinzu_macos_frame_stop_window(void *raw) {
  @autoreleasepool {
    RZMacWindow *window = (RZMacWindow *)lookup(raw, RZ_WINDOW);
    if (!window)
      return missing();
    stop_frames(window.owner, window);
    return 0;
  }
}
int32_t rinzu_macos_frame_destroy(void *raw) {
  @autoreleasepool {
    RZMacFrameClock *clock = (RZMacFrameClock *)lookup(raw, RZ_FRAME_CLOCK);
    if (!clock)
      return missing();
    if (clock.token)
      return fail(RZ_BUSY, @"join FrameClock reader before destroy");
    stop_frame(clock);
    clock.view.clock = nil;
    clock.view = nil;
    retire(clock);
    return 0;
  }
}

int32_t rinzu_macos_window_minimum_size(void *raw, double width, double height) {
  @autoreleasepool {
    @try {
      RZMacWindow *window = (RZMacWindow *)lookup(raw, RZ_WINDOW);
      if (!window)
        return missing();
      if (!isfinite(width) || !isfinite(height) || width <= 0 || height <= 0 || width > 32768 ||
          height > 32768)
        return fail(RZ_ARGUMENT, @"invalid minimum content size");
      window.window.contentMinSize = NSMakeSize(width, height);
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}

// Native models contain copies only. AppKit never calls a Source datasource.
@implementation RZMacDataNode
@end
@implementation RZMacDataModel
- (instancetype)init {
  if ((self = [super init])) {
    _rows = [NSMutableArray new];
    _roots = [NSMutableArray new];
    _byId = [NSMutableDictionary new];
  }
  return self;
}
@end
@interface RZMacDataTable : NSTableView
@property(nonatomic, weak) RZMacDataController *control;
@end
@interface RZMacDataTree : NSOutlineView
@property(nonatomic, weak) RZMacDataController *control;
@end
static BOOL data_key(RZMacDataController *data, NSEvent *event) {
  if (!data.view.enabled || !accepting(data.view))
    return YES;
  if ((event.keyCode == 36 || event.keyCode == 76) &&
      !(event.modifierFlags & (NSEventModifierFlagCommand | NSEventModifierFlagControl))) {
    [data emit:2 row:data.table.selectedRow];
    return YES;
  }
  return NO;
}
@implementation RZMacDataTable
- (void)keyDown:(NSEvent *)event {
  if (!data_key(self.control, event))
    [super keyDown:event];
}
@end
@implementation RZMacDataTree
- (void)keyDown:(NSEvent *)event {
  if (!data_key(self.control, event))
    [super keyDown:event];
}
@end
@implementation RZMacDataController
- (RZMacDataNode *)nodeAtRow:(NSInteger)row {
  if (row < 0 ||
      (self.tree ? row >= self.table.numberOfRows : (uint64_t)row >= self.model.roots.count))
    return nil;
  return self.tree ? [(NSOutlineView *)self.table itemAtRow:row]
                   : self.model.roots[(NSUInteger)row];
}
- (NSInteger)rowForNode:(RZMacDataNode *)node {
  if (!node)
    return -1;
  if (self.tree)
    return [(NSOutlineView *)self.table rowForItem:node];
  return node.flatRow;
}
- (int64_t)selectedId {
  return [self nodeAtRow:self.table.selectedRow].identity;
}
- (NSArray<NSNumber *> *)selectedIds {
  NSIndexSet *selected = self.table.selectedRowIndexes;
  NSMutableArray<NSNumber *> *ids = [NSMutableArray arrayWithCapacity:selected.count];
  [selected enumerateIndexesUsingBlock:^(NSUInteger index, BOOL *stop) {
    (void)stop;
    RZMacDataNode *node = [self nodeAtRow:(NSInteger)index];
    if (node)
      [ids addObject:@(node.identity)];
  }];
  return ids;
}
- (NSInteger)numberOfRowsInTableView:(NSTableView *)table {
  (void)table;
  return (NSInteger)self.model.roots.count;
}
- (NSInteger)outlineView:(NSOutlineView *)outline numberOfChildrenOfItem:(id)item {
  (void)outline;
  return (NSInteger)(item ? ((RZMacDataNode *)item).children.count : self.model.roots.count);
}
- (id)outlineView:(NSOutlineView *)outline child:(NSInteger)index ofItem:(id)item {
  (void)outline;
  return item ? ((RZMacDataNode *)item).children[(NSUInteger)index]
              : self.model.roots[(NSUInteger)index];
}
- (BOOL)outlineView:(NSOutlineView *)outline isItemExpandable:(id)item {
  (void)outline;
  return ((RZMacDataNode *)item).children.count > 0;
}
- (NSView *)cell:(NSTableColumn *)column node:(RZMacDataNode *)node {
  if (!node || !column || column.identifier.integerValue < 0 ||
      (uint64_t)column.identifier.integerValue >= node.cells.count)
    return nil;
  NSTableCellView *cell = [self.table makeViewWithIdentifier:column.identifier owner:nil];
  if (!cell) {
    CGFloat height = self.table.rowHeight;
    cell = [[NSTableCellView alloc] initWithFrame:NSMakeRect(0, 0, column.width, height)];
    cell.identifier = column.identifier;
    NSTextField *label = [NSTextField labelWithString:@""];
    label.frame =
        NSMakeRect(4, MAX(0, (height - 18) / 2), MAX(0, column.width - 8), MIN(height, 18));
    label.autoresizingMask = NSViewWidthSizable | NSViewMinYMargin | NSViewMaxYMargin;
    label.lineBreakMode = NSLineBreakByTruncatingTail;
    cell.textField = label;
    [cell addSubview:label];
    [self.cells addObject:cell];
  }
  NSString *value = node.cells[(NSUInteger)column.identifier.integerValue];
  cell.textField.stringValue = value;
  cell.textField.toolTip = value;
  return cell;
}
- (NSView *)tableView:(NSTableView *)table
    viewForTableColumn:(NSTableColumn *)column
                   row:(NSInteger)row {
  (void)table;
  return [self cell:column node:[self nodeAtRow:row]];
}
- (NSView *)outlineView:(NSOutlineView *)outline
     viewForTableColumn:(NSTableColumn *)column
                   item:(id)item {
  (void)outline;
  return [self cell:column node:item];
}
- (BOOL)tableView:(NSTableView *)table shouldSelectRow:(NSInteger)row {
  (void)table;
  (void)row;
  return self.view.enabled && accepting(self.view);
}
- (BOOL)outlineView:(NSOutlineView *)outline shouldSelectItem:(id)item {
  (void)outline;
  (void)item;
  return self.view.enabled && accepting(self.view);
}
- (BOOL)outlineView:(NSOutlineView *)outline shouldExpandItem:(id)item {
  (void)outline;
  (void)item;
  return self.updating || (self.view.enabled && accepting(self.view));
}
- (BOOL)outlineView:(NSOutlineView *)outline shouldCollapseItem:(id)item {
  (void)outline;
  (void)item;
  return self.updating || (self.view.enabled && accepting(self.view));
}
- (void)emit:(int64_t)kind row:(NSInteger)row {
  if (self.updating || !self.view || self.view.closed || !self.view.enabled ||
      !accepting(self.view))
    return;
  RZMacDataNode *node = [self nodeAtRow:row];
  if (kind == 2 && !node)
    return;
  struct MacEvent event = view_event(self.view, RZ_DATA);
  event.action = self.view.action;
  event.flags = kind;
  event.selectionStart = node.identity;
  event.selectionEnd = row;
  event.value = (double)self.revision;
  [self.view.owner enqueue:event
                      text:[node.cells.firstObject dataUsingEncoding:NSUTF8StringEncoding]];
}
- (void)tableViewSelectionDidChange:(NSNotification *)notification {
  (void)notification;
  [self emit:1 row:self.table.selectedRow];
}
- (void)outlineViewSelectionDidChange:(NSNotification *)notification {
  (void)notification;
  [self emit:1 row:self.table.selectedRow];
}
- (void)activated:(id)sender {
  (void)sender;
  [self emit:2 row:self.table.clickedRow];
}
- (void)outlineViewItemDidExpand:(NSNotification *)notification {
  RZMacDataNode *node = notification.userInfo[@"NSObject"];
  [self.expanded addObject:@(node.identity)];
  if (!self.updating && self.view.enabled && accepting(self.view)) {
    struct MacEvent event = view_event(self.view, RZ_DATA);
    event.action = self.view.action;
    event.flags = 3;
    event.selectionStart = node.identity;
    event.selectionEnd = [self rowForNode:node];
    event.value = (double)self.revision;
    [self.view.owner enqueue:event
                        text:[node.cells.firstObject dataUsingEncoding:NSUTF8StringEncoding]];
  }
}
- (void)outlineViewItemDidCollapse:(NSNotification *)notification {
  RZMacDataNode *node = notification.userInfo[@"NSObject"];
  [self.expanded removeObject:@(node.identity)];
  if (!self.updating && self.view.enabled && accepting(self.view)) {
    struct MacEvent event = view_event(self.view, RZ_DATA);
    event.action = self.view.action;
    event.flags = 4;
    event.selectionStart = node.identity;
    event.selectionEnd = [self rowForNode:node];
    event.value = (double)self.revision;
    [self.view.owner enqueue:event
                        text:[node.cells.firstObject dataUsingEncoding:NSUTF8StringEncoding]];
  }
}
- (void)sortModel {
  if (self.sortColumn < 0)
    return;
  NSUInteger column = (NSUInteger)self.sortColumn;
  BOOL ascending = self.ascending;
  NSComparator compare = ^NSComparisonResult(RZMacDataNode *a, RZMacDataNode *b) {
    NSComparisonResult result = [a.cells[column] compare:b.cells[column]
                                                 options:NSCaseInsensitiveSearch | NSNumericSearch];
    if (result == NSOrderedSame)
      result = a.identity < b.identity   ? NSOrderedAscending
               : a.identity > b.identity ? NSOrderedDescending
                                         : NSOrderedSame;
    return ascending ? result : -result;
  };
  [self.model.roots sortUsingComparator:compare];
  if (self.tree)
    for (RZMacDataNode *node in self.model.rows)
      [node.children sortUsingComparator:compare];
}
- (void)reloadKeeping:(NSArray<NSNumber *> *)identities {
  if (!self.tree) {
    NSInteger row = 0;
    for (RZMacDataNode *node in self.model.roots)
      node.flatRow = row++;
  }
  [self.table reloadData];
  if (self.tree) {
    // Parent-before-child insertion order restores only reachable expanded items.
    for (RZMacDataNode *node in self.model.rows)
      if ([self.expanded containsObject:@(node.identity)] &&
          (!node.parent || [(NSOutlineView *)self.table isItemExpanded:node.parent]))
        [(NSOutlineView *)self.table expandItem:node];
    [self.expanded intersectSet:[NSSet setWithArray:self.model.byId.allKeys]];
  }
  NSMutableIndexSet *rows = [NSMutableIndexSet indexSet];
  for (NSNumber *identity in identities) {
    NSInteger row = [self rowForNode:self.model.byId[identity]];
    if (row >= 0)
      [rows addIndex:(NSUInteger)row];
  }
  if (rows.count)
    [self.table selectRowIndexes:rows byExtendingSelection:NO];
  else
    [self.table deselectAll:nil];
}
- (void)tableView:(NSTableView *)table sortDescriptorsDidChange:(NSArray<NSSortDescriptor *> *)old {
  (void)old;
  if (self.updating || !self.view.enabled || !accepting(self.view) || !table.sortDescriptors.count)
    return;
  NSSortDescriptor *sort = table.sortDescriptors.firstObject;
  NSInteger column = sort.key.integerValue;
  if (column < 0 || column >= (NSInteger)table.tableColumns.count)
    return;
  if (!self.applicationSort) {
    NSArray<NSNumber *> *selected = self.selectedIds;
    self.sortColumn = column;
    self.ascending = sort.ascending;
    self.updating = YES;
    @try {
      [self sortModel];
      [self reloadKeeping:selected];
    } @finally {
      self.updating = NO;
    }
  }
  struct MacEvent event = view_event(self.view, RZ_DATA);
  event.action = self.view.action;
  event.flags = 5;
  event.selectionStart = column;
  event.selectionEnd = -1;
  event.modifiers = sort.ascending;
  event.value = (double)self.revision;
  [self.view.owner enqueue:event];
}
- (void)outlineView:(NSOutlineView *)outline
    sortDescriptorsDidChange:(NSArray<NSSortDescriptor *> *)old {
  [self tableView:outline sortDescriptorsDidChange:old];
}
@end

static RZMacDataController *data_control(void *raw) {
  return ((RZMacView *)lookup(raw, RZ_VIEW)).dataController;
}
static BOOL input_integer(id value, int64_t minimum, int64_t maximum);
int64_t rinzu_macos_data_configured(void *raw, int64_t kind, int64_t columns,
                                    const struct MacRect *rect, int64_t action, double row_height,
                                    _Bool multiple, _Bool alternating, _Bool application_sort) {
  @autoreleasepool {
    @try {
      RZMacWindow *window = (RZMacWindow *)lookup(raw, RZ_WINDOW);
      if (!window)
        return missing();
      if (!accepting(window))
        return fail(RZ_BUSY, @"Window is closing");
      if (kind < 1 || kind > 3 || columns < 1 || columns > 32 || (kind == 1 && columns != 1) ||
          !rect_valid(rect) || action < 0 || !isfinite(row_height) || row_height < 12 ||
          row_height > 256)
        return fail(RZ_ARGUMENT, @"invalid data view kind, columns, frame or action");
      RZMacView *view = [RZMacView new];
      view.enabled = YES;
      view.widgetKind = 7;
      view.action = action;
      view.scopeWindow = window;
      NSScrollView *scroll = [[NSScrollView alloc] initWithFrame:nsrect(rect)];
      scroll.hasVerticalScroller = YES;
      scroll.hasHorizontalScroller = YES;
      scroll.borderType = NSBezelBorder;
      RZMacDataController *data = [RZMacDataController new];
      data.tree = kind == 3;
      data.model = [RZMacDataModel new];
      data.view = view;
      data.expanded = [NSMutableSet new];
      data.cells = [NSHashTable weakObjectsHashTable];
      data.sortColumn = -1;
      data.applicationSort = application_sort;
      NSTableView *table;
      if (data.tree) {
        RZMacDataTree *tree = [[RZMacDataTree alloc] initWithFrame:scroll.bounds];
        tree.control = data;
        tree.indentationPerLevel = 14;
        tree.autoresizesOutlineColumn = NO;
        table = tree;
      } else {
        RZMacDataTable *flat = [[RZMacDataTable alloc] initWithFrame:scroll.bounds];
        flat.control = data;
        table = flat;
      }
      data.table = table;
      table.rowHeight = row_height;
      table.usesAutomaticRowHeights = NO;
      table.allowsMultipleSelection = multiple;
      table.allowsEmptySelection = YES;
      table.allowsColumnReordering = NO;
      table.usesAlternatingRowBackgroundColors = alternating;
      table.columnAutoresizingStyle = NSTableViewLastColumnOnlyAutoresizingStyle;
      table.autoresizingMask = NSViewWidthSizable;
      for (int64_t i = 0; i < columns; ++i) {
        NSTableColumn *column = [[NSTableColumn alloc]
            initWithIdentifier:[NSString stringWithFormat:@"%lld", (long long)i]];
        column.title = @"";
        column.width = 160;
        column.minWidth = 16;
        column.maxWidth = 4096;
        [table addTableColumn:column];
      }
      if (data.tree)
        ((NSOutlineView *)table).outlineTableColumn = table.tableColumns.firstObject;
      if (kind == 1)
        table.headerView = nil;
      table.delegate = data;
      table.dataSource = data;
      table.target = data;
      table.doubleAction = @selector(activated:);
      scroll.documentView = table;
      view.view = scroll;
      view.dataController = data;
      return publish(view, RZ_VIEW, window.owner);
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
int64_t rinzu_macos_data_create(void *raw, int64_t kind, int64_t columns,
                                const struct MacRect *rect, int64_t action) {
  return rinzu_macos_data_configured(raw, kind, columns, rect, action, 24, NO, YES, NO);
}
int32_t rinzu_macos_data_column(void *raw, int64_t index, const uint8_t *bytes, size_t length,
                                double width, _Bool sortable) {
  @autoreleasepool {
    @try {
      RZMacDataController *data = data_control(raw);
      if (!data)
        return missing();
      NSString *title = length <= 4096 ? text(bytes, length) : nil;
      if (!title || index < 0 || (uint64_t)index >= data.table.tableColumns.count ||
          !isfinite(width) || width < 16 || width > 4096)
        return fail(RZ_ARGUMENT, @"invalid data column");
      if (data.model.rows.count || data.token)
        return fail(RZ_BUSY, @"configure columns before loading rows");
      NSTableColumn *column = data.table.tableColumns[(NSUInteger)index];
      data.columnBytes +=
          (int64_t)length - (int64_t)[column.title lengthOfBytesUsingEncoding:NSUTF8StringEncoding];
      column.title = title;
      column.width = width;
      column.sortDescriptorPrototype =
          sortable ? [NSSortDescriptor sortDescriptorWithKey:column.identifier ascending:YES] : nil;
      if ((NSUInteger)index + 1 == data.table.tableColumns.count)
        [data.table sizeLastColumnToFit];
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
int32_t rinzu_macos_data_begin(void *raw, int64_t token) {
  @autoreleasepool {
    @try {
      RZMacDataController *data = data_control(raw);
      if (!data)
        return missing();
      if (!accepting(data.view) || data.token)
        return fail(RZ_BUSY, @"data view is closing or already updating");
      if (token <= 0 || token > next_waiter)
        return fail(RZ_ARGUMENT, @"invalid data update token");
      data.pending = [RZMacDataModel new];
      data.token = token;
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
_Bool rinzu_macos_data_owned(void *raw, int64_t token) {
  @autoreleasepool {
    RZMacDataController *data = data_control(raw);
    return data && token > 0 && data.token == token;
  }
}
int32_t rinzu_macos_data_append(void *raw, int64_t token, int64_t identity, int64_t parent,
                                const uint8_t *bytes, size_t length) {
  @autoreleasepool {
    @try {
      RZMacDataController *data = data_control(raw);
      if (!data)
        return missing();
      if (token <= 0 || data.token != token)
        return fail(RZ_BUSY, @"data update token mismatch");
      RZMacDataModel *model = data.pending;
      RZMacDataNode *ancestor = parent ? model.byId[@(parent)] : nil;
      if (identity <= 0 || model.byId[@(identity)] || parent < 0 ||
          (parent && (!data.tree || !ancestor)) || (ancestor && ancestor.depth >= 63) ||
          model.rows.count >= 100000 || length > 1048576 || (length && !bytes))
        return fail(RZ_ARGUMENT, @"invalid row ID, parent, depth or row limit");
      NSMutableArray<NSString *> *cells = [NSMutableArray new];
      size_t offset = 0;
      int64_t payload = 0;
      for (NSUInteger i = 0; i < data.table.tableColumns.count; ++i) {
        size_t size = 0, digits = 0;
        while (offset < length && bytes[offset] >= '0' && bytes[offset] <= '9') {
          if (++digits > 6)
            return fail(RZ_ARGUMENT, @"invalid cell length");
          size = size * 10 + (size_t)(bytes[offset++] - '0');
        }
        if (!digits || offset >= length || bytes[offset++] != ':' || size > 65536 ||
            size > length - offset)
          return fail(RZ_ARGUMENT, @"invalid cell payload");
        NSString *cell = text(bytes + offset, size);
        if (!cell)
          return fail(RZ_ARGUMENT, @"invalid UTF8 data cell");
        [cells addObject:cell];
        offset += size;
        payload += (int64_t)size;
      }
      if (offset != length || model.bytes + payload > 16777216)
        return fail(RZ_ARGUMENT, @"column count or 16 MiB data limit exceeded");
      RZMacDataNode *node = [RZMacDataNode new];
      node.identity = identity;
      node.cells = cells;
      node.parent = ancestor;
      node.depth = ancestor ? ancestor.depth + 1 : 0;
      node.children = [NSMutableArray new];
      [model.rows addObject:node];
      model.byId[@(identity)] = node;
      if (ancestor)
        [ancestor.children addObject:node];
      else
        [model.roots addObject:node];
      model.bytes += payload;
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
int32_t rinzu_macos_data_commit(void *raw, int64_t token) {
  @autoreleasepool {
    @try {
      RZMacDataController *data = data_control(raw);
      if (!data)
        return missing();
      if (token <= 0 || data.token != token)
        return fail(RZ_BUSY, @"data update token mismatch");
      if (!accepting(data.view) || data.revision >= INT64_C(9007199254740991))
        return fail(RZ_BUSY, @"data view is closing or revision exhausted");
      NSArray<NSNumber *> *selected = data.selectedIds;
      data.updating = YES;
      @try {
        data.model = data.pending;
        data.pending = nil;
        data.token = 0;
        ++data.revision;
        if (!data.applicationSort)
          [data sortModel];
        [data reloadKeeping:selected];
      } @finally {
        data.updating = NO;
      }
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
int32_t rinzu_macos_data_cancel(void *raw, int64_t token) {
  @autoreleasepool {
    RZMacDataController *data = data_control(raw);
    if (!data)
      return missing();
    if (token <= 0 || data.token != token)
      return fail(RZ_BUSY, @"data update token mismatch");
    data.pending = nil;
    data.token = 0;
    return 0;
  }
}
static void data_reveal(RZMacDataController *data, RZMacDataNode *node) {
  if (!data.tree || !node.parent)
    return;
  data_reveal(data, node.parent);
  [(NSOutlineView *)data.table expandItem:node.parent];
}
int32_t rinzu_macos_data_select(void *raw, int64_t identity, _Bool reveal) {
  @autoreleasepool {
    @try {
      RZMacDataController *data = data_control(raw);
      if (!data)
        return missing();
      RZMacDataNode *node = data.model.byId[@(identity)];
      if (identity && !node)
        return fail(RZ_ARGUMENT, @"row ID not found");
      data.updating = YES;
      @try {
        if (reveal)
          data_reveal(data, node);
        NSInteger row = [data rowForNode:node];
        if (identity && row < 0)
          return fail(RZ_ARGUMENT, @"row is collapsed; reveal it first");
        if (row < 0)
          [data.table deselectAll:nil];
        else {
          [data.table selectRowIndexes:[NSIndexSet indexSetWithIndex:(NSUInteger)row]
                  byExtendingSelection:NO];
          if (reveal)
            [data.table scrollRowToVisible:row];
        }
      } @finally {
        data.updating = NO;
      }
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
int32_t rinzu_macos_data_select_ids(void *raw, const uint8_t *ids, size_t length, _Bool reveal) {
  @autoreleasepool {
    @try {
      RZMacDataController *data = data_control(raw);
      if (!data)
        return missing();
      if (!ids || !length || length > RZ_EVENT_BYTES_LIMIT)
        return fail(RZ_ARGUMENT, @"invalid selection payload");
      id value = [NSJSONSerialization JSONObjectWithData:[NSData dataWithBytes:ids length:length]
                                                 options:0
                                                   error:NULL];
      if (![value isKindOfClass:NSArray.class] || [value count] > 100000 ||
          ([value count] > 1 && !data.table.allowsMultipleSelection))
        return fail(RZ_ARGUMENT, @"invalid or unsupported selection size");
      NSMutableArray<RZMacDataNode *> *nodes = [NSMutableArray arrayWithCapacity:[value count]];
      for (id identity in value) {
        RZMacDataNode *node =
            input_integer(identity, 1, INT64_MAX) ? data.model.byId[identity] : nil;
        if (!node || (!reveal && [data rowForNode:node] < 0))
          return fail(RZ_ARGUMENT, @"selected row is missing or collapsed");
        [nodes addObject:node];
      }
      data.updating = YES;
      @try {
        NSMutableIndexSet *rows = [NSMutableIndexSet indexSet];
        for (RZMacDataNode *node in nodes) {
          if (reveal)
            data_reveal(data, node);
          NSInteger row = [data rowForNode:node];
          if (row < 0)
            return fail(RZ_ARGUMENT, @"could not reveal selected row");
          [rows addIndex:(NSUInteger)row];
        }
        if (rows.count) {
          [data.table selectRowIndexes:rows byExtendingSelection:NO];
          if (reveal)
            [data.table scrollRowToVisible:(NSInteger)rows.firstIndex];
        } else {
          [data.table deselectAll:nil];
        }
      } @finally {
        data.updating = NO;
      }
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
int32_t rinzu_macos_data_scroll(void *raw, int64_t identity) {
  @autoreleasepool {
    @try {
      RZMacDataController *data = data_control(raw);
      if (!data)
        return missing();
      RZMacDataNode *node = data.model.byId[@(identity)];
      if (!node)
        return fail(RZ_ARGUMENT, @"row ID not found");
      data.updating = YES;
      @try {
        data_reveal(data, node);
        [data.table scrollRowToVisible:[data rowForNode:node]];
      } @finally {
        data.updating = NO;
      }
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
int32_t rinzu_macos_data_expand(void *raw, int64_t identity, _Bool expanded) {
  @autoreleasepool {
    @try {
      RZMacDataController *data = data_control(raw);
      if (!data)
        return missing();
      RZMacDataNode *node = data.model.byId[@(identity)];
      if (!data.tree || !node)
        return fail(RZ_ARGUMENT, @"tree row ID not found");
      data.updating = YES;
      @try {
        if (expanded) {
          data_reveal(data, node);
          [(NSOutlineView *)data.table expandItem:node];
        } else
          [(NSOutlineView *)data.table collapseItem:node];
      } @finally {
        data.updating = NO;
      }
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
int32_t rinzu_macos_data_expanded(void *raw, int64_t identity) {
  @autoreleasepool {
    RZMacDataController *data = data_control(raw);
    if (!data)
      return missing();
    RZMacDataNode *node = data.model.byId[@(identity)];
    if (!data.tree || !node)
      return fail(RZ_ARGUMENT, @"tree row ID not found");
    return [(NSOutlineView *)data.table isItemExpanded:node];
  }
}
int32_t rinzu_macos_data_sort(void *raw, int64_t column, _Bool ascending) {
  @autoreleasepool {
    @try {
      RZMacDataController *data = data_control(raw);
      if (!data)
        return missing();
      if (column < 0 || (uint64_t)column >= data.table.tableColumns.count)
        return fail(RZ_ARGUMENT, @"sort column not found");
      NSArray<NSNumber *> *selected = data.selectedIds;
      data.updating = YES;
      @try {
        data.sortColumn = (NSInteger)column;
        data.ascending = ascending;
        data.table.sortDescriptors = @[ [NSSortDescriptor
            sortDescriptorWithKey:[NSString stringWithFormat:@"%lld", (long long)column]
                        ascending:ascending] ];
        [data sortModel];
        [data reloadKeeping:selected];
      } @finally {
        data.updating = NO;
      }
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
int32_t rinzu_macos_data_state(void *raw, struct MacDataState *output) {
  @autoreleasepool {
    @try {
      RZMacDataController *data = data_control(raw);
      if (!data)
        return missing();
      if (!output)
        return fail(RZ_ARGUMENT, @"missing data state output");
      NSRange range = [data.table rowsInRect:data.table.visibleRect];
      *output = (struct MacDataState){(int64_t)data.model.rows.count,
                                      data.table.numberOfRows,
                                      (int64_t)data.cells.allObjects.count,
                                      data.model.bytes,
                                      data.revision,
                                      data.selectedId,
                                      data.table.selectedRow,
                                      range.length ? (int64_t)range.location : -1,
                                      range.length ? (int64_t)NSMaxRange(range) - 1 : -1,
                                      (int64_t)data.pending.rows.count};
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
static int32_t data_snapshot(RZMacView *view, int64_t token, NSData *bytes) {
  if (token <= 0 || token > next_waiter || !bytes || bytes.length > RZ_EVENT_BYTES_LIMIT)
    return fail(RZ_ARGUMENT, @"invalid data snapshot or token");
  if (view.snapshotToken)
    return fail(RZ_BUSY, @"data view has an active snapshot reader");
  view.snapshotData = bytes;
  view.snapshotToken = token;
  ++view.leases;
  view->textSnapshot =
      (rinzu_native_byte_array_t){.data = (uint8_t *)bytes.bytes, .length = bytes.length};
  return 0;
}
int32_t rinzu_macos_data_selected_ids(void *raw, int64_t token) {
  @autoreleasepool {
    @try {
      RZMacDataController *data = data_control(raw);
      if (!data)
        return missing();
      NSData *bytes = [NSJSONSerialization dataWithJSONObject:data.selectedIds
                                                      options:0
                                                        error:NULL];
      return data_snapshot(data.view, token, bytes);
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
int32_t rinzu_macos_data_cell(void *raw, int64_t token, int64_t identity, int64_t column) {
  @autoreleasepool {
    @try {
      RZMacDataController *data = data_control(raw);
      if (!data)
        return missing();
      RZMacDataNode *node = data.model.byId[@(identity)];
      if (!node || column < 0 || (uint64_t)column >= node.cells.count)
        return fail(RZ_ARGUMENT, @"invalid row or column");
      NSData *bytes = [node.cells[(NSUInteger)column] dataUsingEncoding:NSUTF8StringEncoding];
      if (!bytes)
        _Exit(70);
      return data_snapshot(data.view, token, bytes);
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
int32_t rinzu_macos_view_accessibility(void *raw, const uint8_t *label_bytes, size_t label_length,
                                       const uint8_t *help_bytes, size_t help_length,
                                       const uint8_t *id_bytes, size_t id_length) {
  @autoreleasepool {
    @try {
      RZMacView *view = (RZMacView *)lookup(raw, RZ_VIEW);
      if (!view)
        return missing();
      NSString *label = label_length <= 4096 ? text(label_bytes, label_length) : nil;
      NSString *help = help_length <= 4096 ? text(help_bytes, help_length) : nil;
      NSString *identifier = id_length <= 256 ? text(id_bytes, id_length) : nil;
      if (!label || !help || !identifier)
        return fail(RZ_ARGUMENT, @"invalid accessibility text");
      NSView *target = view.dataController ? view.dataController.table : view.view;
      target.accessibilityLabel = label;
      target.accessibilityHelp = help;
      target.accessibilityIdentifier = identifier;
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
int32_t rinzu_macos_view_tooltip(void *raw, const uint8_t *bytes, size_t length) {
  @autoreleasepool {
    @try {
      RZMacView *view = (RZMacView *)lookup(raw, RZ_VIEW);
      if (!view)
        return missing();
      NSString *value = length <= 4096 ? text(bytes, length) : nil;
      if (!value)
        return fail(RZ_ARGUMENT, @"invalid tooltip");
      view.view.toolTip = value;
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
int32_t rinzu_macos_window_theme(void *raw, int64_t theme) {
  @autoreleasepool {
    @try {
      RZMacWindow *window = (RZMacWindow *)lookup(raw, RZ_WINDOW);
      if (!window)
        return missing();
      if (theme < 0 || theme > 2)
        return fail(RZ_ARGUMENT, @"theme must be system, light or dark");
      window.window.appearance =
          theme == 0 ? nil
                     : [NSAppearance appearanceNamed:theme == 1 ? NSAppearanceNameAqua
                                                                : NSAppearanceNameDarkAqua];
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
int32_t rinzu_macos_window_effective_theme(void *raw) {
  @autoreleasepool {
    RZMacWindow *window = (RZMacWindow *)lookup(raw, RZ_WINDOW);
    if (!window)
      return missing();
    NSString *match = [window.window.effectiveAppearance
        bestMatchFromAppearancesWithNames:@[ NSAppearanceNameAqua, NSAppearanceNameDarkAqua ]];
    return [match isEqualToString:NSAppearanceNameDarkAqua] ? 2 : 1;
  }
}

int32_t rinzu_macos_window_transparent_background(void *raw, _Bool transparent) {
  @autoreleasepool {
    @try {
      RZMacWindow *window = (RZMacWindow *)lookup(raw, RZ_WINDOW);
      if (!window)
        return missing();
      if (!accepting(window))
        return fail(RZ_BUSY, @"Window is closing");
      if (window.transparentBackground == transparent)
        return 0;
      if (transparent) {
        window.savedBackgroundColor = window.window.backgroundColor;
        window.savedOpaque = window.window.opaque;
        window.window.opaque = NO;
        // A fully clear window suppresses AppKit's title bar material.
        // A sub-8-bit alpha preserves that material on titled windows.
        window.window.backgroundColor = (window.window.styleMask & NSWindowStyleMaskTitled)
                                            ? [NSColor.whiteColor colorWithAlphaComponent:0.001]
                                            : NSColor.clearColor;
      } else {
        window.window.backgroundColor = window.savedBackgroundColor;
        window.window.opaque = window.savedOpaque;
        window.savedBackgroundColor = nil;
      }
      window.transparentBackground = transparent;
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}

int32_t rinzu_macos_window_live_resize_preview(void *raw, _Bool enabled) {
  @autoreleasepool {
    RZMacWindow *window = (RZMacWindow *)lookup(raw, RZ_WINDOW);
    if (!window)
      return missing();
    if (!accepting(window))
      return fail(RZ_BUSY, @"Window is closing");
    if (window.liveResizePreview == enabled)
      return 0;
    if (enabled && view_busy(window.content))
      return fail(RZ_BUSY, @"Window has a leased Metal surface");
    window.liveResizePreview = enabled;
    if (enabled)
      for (RZMacHandle *handle in handles.allValues)
        if (handle.kind == RZ_VIEW) {
          RZMacView *view = (RZMacView *)handle;
          if (view.scopeWindow == window && view.device) {
            install_resize_layers(view);
            layout_metal_layer(view);
          }
        }
    return 0;
  }
}

int32_t rinzu_macos_surface_live_resize_background(void *raw, const struct MacColor *color) {
  @autoreleasepool {
    @try {
      RZMacView *view = (RZMacView *)lookup(raw, RZ_VIEW);
      if (!view)
        return missing();
      if (!view.device || !color || !(color->red >= 0 && color->red <= 1) ||
          !(color->green >= 0 && color->green <= 1) || !(color->blue >= 0 && color->blue <= 1) ||
          !(color->alpha >= 0 && color->alpha <= 1))
        return fail(RZ_ARGUMENT, @"invalid live-resize surface background");
      if (!accepting(view))
        return fail(RZ_BUSY, @"surface is closing");
      view.resizeBackground = [NSColor colorWithSRGBRed:color->red
                                                  green:color->green
                                                   blue:color->blue
                                                  alpha:color->alpha];
      view.resizeRight.backgroundColor = view.resizeBackground.CGColor;
      view.resizeBelow.backgroundColor = view.resizeBackground.CGColor;
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}

// Owned, opt-in OS environment observation. Applications choose all rendering policy.
static int64_t environment_preferences(void) {
  NSWorkspace *workspace = NSWorkspace.sharedWorkspace;
  return (workspace.accessibilityDisplayShouldReduceMotion ? 1 : 0) |
         (workspace.accessibilityDisplayShouldReduceTransparency ? 2 : 0) |
         (workspace.accessibilityDisplayShouldIncreaseContrast ? 4 : 0) |
         (workspace.accessibilityDisplayShouldDifferentiateWithoutColor ? 8 : 0);
}
static void environment_changed(RZMacSession *session, int64_t reason) {
  if (!session || session.closed || !session.observingEnvironment || !accepting(session))
    return;
  if (session.environmentGeneration == INT64_MAX ||
      (reason == 1 && session.fontGeneration == INT64_MAX))
    _Exit(70);
  ++session.environmentGeneration;
  if (reason == 1) {
    ++session.fontGeneration;
    session.fontCatalogValid = NO;
  }
  [session enqueue:(struct MacEvent){.kind = RZ_ENVIRONMENT,
                                     .flags = reason,
                                     .action = session.fontGeneration,
                                     .value = (double)environment_preferences()}];
}
int32_t rinzu_macos_environment_watch(void *raw, _Bool enabled) {
  @autoreleasepool {
    @try {
      RZMacSession *session = (RZMacSession *)lookup(raw, RZ_SESSION);
      if (!session)
        return missing();
      if (session.observingEnvironment == enabled)
        return 0;
      session.observingEnvironment = NO;
      session.fontCatalogValid = NO;
      for (NSArray *registration in session.environmentObservers)
        [(NSNotificationCenter *)registration[0] removeObserver:registration[1]];
      session.environmentObservers = nil;
      if (session.deviceObserver) {
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
        MTLRemoveDeviceObserver(session.deviceObserver);
#pragma clang diagnostic pop
        session.deviceObserver = nil;
      }
      if (!enabled)
        return 0;
      if (!accepting(session))
        return fail(RZ_BUSY, @"Session is closing");
      session.observingEnvironment = YES;
      session.environmentObservers = [NSMutableArray new];
      NSNotificationCenter *local = NSNotificationCenter.defaultCenter;
      NSNotificationCenter *workspace = NSWorkspace.sharedWorkspace.notificationCenter;
      NSArray *registrations = @[
        @[ local, NSFontSetChangedNotification, @1 ],
        @[ local, (__bridge NSString *)kCTFontManagerRegisteredFontsChangedNotification, @1 ],
        @[ workspace, NSWorkspaceAccessibilityDisplayOptionsDidChangeNotification, @2 ],
        @[ local, NSApplicationDidChangeScreenParametersNotification, @4 ],
        @[ workspace, NSWorkspaceDidWakeNotification, @8 ]
      ];
      __weak RZMacSession *weak = session;
      for (NSArray *registration in registrations) {
        NSNotificationCenter *center = registration[0];
        int64_t reason = [registration[2] longLongValue];
        id token = [center addObserverForName:registration[1]
                                       object:nil
                                        queue:NSOperationQueue.mainQueue
                                   usingBlock:^(NSNotification *notification) {
                                     (void)notification;
                                     environment_changed(weak, reason);
                                   }];
        [session.environmentObservers addObject:@[ center, token ]];
      }
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
      id<NSObject> observer = nil;
      MTLCopyAllDevicesWithObserver(
          &observer, ^(id<MTLDevice> changed, MTLDeviceNotificationName name) {
            BOOL removed = [name isEqualToString:MTLDeviceRemovalRequestedNotification] ||
                           [name isEqualToString:MTLDeviceWasRemovedNotification];
            dispatch_async(dispatch_get_main_queue(), ^{
              RZMacSession *current = weak;
              if (!current || current.closed || !current.observingEnvironment)
                return;
              for (RZMacHandle *handle in handles.allValues)
                if (handle.kind == RZ_DEVICE && handle.owner == current &&
                    ((RZMacDevice *)handle).device == changed)
                  ((RZMacDevice *)handle).removed = removed;
              environment_changed(current, 16);
            });
          });
      session.deviceObserver = observer;
#pragma clang diagnostic pop
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
int32_t rinzu_macos_environment(void *raw, struct MacEnvironment *output) {
  @autoreleasepool {
    RZMacSession *session = (RZMacSession *)lookup(raw, RZ_SESSION);
    if (!session)
      return missing();
    if (!output)
      return fail(RZ_ARGUMENT, @"missing environment snapshot output");
    *output = (struct MacEnvironment){session.environmentGeneration, session.fontGeneration,
                                      environment_preferences(), session.observingEnvironment};
    return 0;
  }
}

static BOOL input_integer(id value, int64_t minimum, int64_t maximum) {
  return [value isKindOfClass:NSNumber.class] &&
         CFGetTypeID((__bridge CFTypeRef)value) != CFBooleanGetTypeID() &&
         !CFNumberIsFloatType((__bridge CFNumberRef)value) && [value longLongValue] >= minimum &&
         [value longLongValue] <= maximum;
}
static BOOL input_real(id value) {
  return [value isKindOfClass:NSNumber.class] && isfinite([value doubleValue]) &&
         fabs([value doubleValue]) <= 1000000.0;
}
static NSData *input_snapshot_spans(NSDictionary *value) {
  if (![value isKindOfClass:NSDictionary.class] || !input_integer(value[@"version"], 1, 1) ||
      !input_integer(value[@"epoch"], 1, INT64_MAX) ||
      !input_integer(value[@"revision"], 1, INT64_MAX) ||
      !input_integer(value[@"ack"], 0, INT64_MAX) ||
      ![value[@"text"] isKindOfClass:NSString.class] ||
      [value[@"text"] lengthOfBytesUsingEncoding:NSUTF8StringEncoding] > RZ_TEXT_LIMIT ||
      !input_integer(value[@"selectedStart"], 0, RZ_TEXT_LIMIT) ||
      !input_integer(value[@"selectedLength"], 0, RZ_TEXT_LIMIT) ||
      (value[@"inputStart"] && (!input_integer(value[@"inputStart"], 0, RZ_TEXT_LIMIT) ||
                                !input_integer(value[@"inputLength"], 0, RZ_TEXT_LIMIT))) ||
      (value[@"inputLength"] && !value[@"inputStart"]) ||
      !input_integer(value[@"markedStart"], -1, RZ_TEXT_LIMIT) ||
      !input_integer(value[@"markedLength"], 0, RZ_TEXT_LIMIT) ||
      ![value[@"enabled"] isKindOfClass:NSNumber.class] ||
      ![value[@"focused"] isKindOfClass:NSNumber.class] ||
      ![value[@"raw"] isKindOfClass:NSNumber.class] ||
      !input_integer(value[@"rawModifiers"], 0, UINT32_MAX))
    return nil;
  NSString *text = value[@"text"];
  NSRange selected = input_pair(value, @"selected"), marked = input_pair(value, @"marked");
  if (!input_range(text, selected) || !input_range(text, input_selection(value)) ||
      (marked.location != NSNotFound && !input_range(text, marked)) ||
      (marked.location == NSNotFound && marked.length))
    return nil;
  NSArray *caret = value[@"caret"], *spans = value[@"spans"], *codes = value[@"rawCodes"];
  if (![caret isKindOfClass:NSArray.class] || caret.count != 4 ||
      ![spans isKindOfClass:NSArray.class] || spans.count > 32768 ||
      ![codes isKindOfClass:NSArray.class] || codes.count > 256)
    return nil;
  for (id number in caret)
    if (!input_real(number))
      return nil;
  if ([caret[2] doubleValue] < 0 || [caret[3] doubleValue] < 0)
    return nil;
  NSMutableData *data = [NSMutableData dataWithLength:spans.count * sizeof(struct RZInputSpan)];
  struct RZInputSpan *output = data.mutableBytes;
  NSUInteger end = 0;
  int64_t line = 0;
  for (id item in spans) {
    if (![item isKindOfClass:NSArray.class] || [item count] != 7)
      return nil;
    NSArray *span = item;
    if (!input_integer(span[0], 0, RZ_TEXT_LIMIT) || !input_integer(span[1], 1, RZ_TEXT_LIMIT) ||
        !input_integer(span[6], line, 32768))
      return nil;
    NSRange range = NSMakeRange([span[0] unsignedIntegerValue], [span[1] unsignedIntegerValue]);
    if (!input_range(text, range) || range.location < end)
      return nil;
    for (NSUInteger index = 2; index < 6; ++index)
      if (!input_real(span[index]))
        return nil;
    NSRect rect = NSMakeRect([span[2] doubleValue], [span[3] doubleValue], [span[4] doubleValue],
                             [span[5] doubleValue]);
    if (rect.size.width < 0 || rect.size.height < 0)
      return nil;
    end = NSMaxRange(range);
    line = [span[6] longLongValue];
    *output++ = (struct RZInputSpan){range, rect, line};
  }
  for (id code in codes)
    if (!input_integer(code, 0, 65535))
      return nil;
  return data;
}
static NSData *input_grid_edges(NSArray *edges, double scale) {
  NSMutableData *data = [NSMutableData dataWithLength:edges.count * sizeof(int64_t)];
  int64_t *output = data.mutableBytes;
  int64_t previous = -8000000;
  for (id edge in edges) {
    if (!input_integer(edge, previous, 8000000) || fabs([edge longLongValue] / scale) > 1000000.0)
      return nil;
    previous = [edge longLongValue];
    *output++ = previous;
  }
  return data;
}

static NSData *input_grid_spans(NSDictionary *value, NSData *data) {
  NSArray *xs = value[@"xEdges"], *ys = value[@"yEdges"], *sizes = value[@"lineSizes"];
  id scaleNumber = value[@"scale"];
  if (![xs isKindOfClass:NSArray.class] || xs.count < 2 || xs.count > 32769 ||
      ![ys isKindOfClass:NSArray.class] || ![sizes isKindOfClass:NSArray.class] ||
      sizes.count == 0 || sizes.count > 32768 || ys.count != sizes.count + 1 ||
      !input_real(scaleNumber) ||
      CFGetTypeID((__bridge CFTypeRef)scaleNumber) == CFBooleanGetTypeID() ||
      [value[@"spans"] count] != 0)
    return nil;
  double scale = [scaleNumber doubleValue];
  if (!(scale > 0.0 && scale <= 8.0))
    return nil;
  NS_VALID_UNTIL_END_OF_SCOPE NSData *horizontal = input_grid_edges(xs, scale);
  NS_VALID_UNTIL_END_OF_SCOPE NSData *vertical = input_grid_edges(ys, scale);
  if (!horizontal || !vertical)
    return nil;

  NSString *text = value[@"text"];
  NSUInteger textLength = text.length;
  NSUInteger columns = xs.count - 1;
  NSUInteger lines = sizes.count;
  const int64_t *xEdges = horizontal.bytes, *yEdges = vertical.bytes;
  NS_VALID_UNTIL_END_OF_SCOPE NSMutableData *utf16 =
      [NSMutableData dataWithLength:textLength * sizeof(unichar)];
  unichar *characters = utf16.mutableBytes;
  if (textLength)
    [text getCharacters:characters range:NSMakeRange(0, textLength)];
  NSMutableData *spans =
      [NSMutableData dataWithLength:data.length / 2 * sizeof(struct RZInputSpan)];
  struct RZInputSpan *output = spans.mutableBytes;
  const uint8_t *pairs = data.bytes;
  NSUInteger position = 0, start = 0;
  for (NSUInteger line = 0; line < lines; ++line) {
    id lineSize = sizes[line];
    if (!input_integer(lineSize, 0, data.length - position))
      return nil;
    NSUInteger size = [lineSize unsignedIntegerValue];
    if (size % 2 != 0)
      return nil;
    NSUInteger end = position + size, column = 0;
    double y = yEdges[line] / scale;
    double height = (yEdges[line + 1] - yEdges[line]) / scale;
    if (height > 1000000.0)
      return nil;
    for (; position < end; position += 2) {
      NSUInteger units = pairs[position], next = column + pairs[position + 1];
      NSUInteger finish = start + units;
      // The previous span already verified the current start.
      if (!units || next > columns || finish > textLength ||
          (finish < textLength && CFStringIsSurrogateHighCharacter(characters[finish - 1]) &&
           CFStringIsSurrogateLowCharacter(characters[finish])))
        return nil;
      int64_t x = xEdges[column];
      double width = (xEdges[next] - x) / scale;
      if (width > 1000000.0)
        return nil;
      *output++ = (struct RZInputSpan){NSMakeRange(start, units),
                                       NSMakeRect(x / scale, y, width, height), (NSInteger)line};
      start = finish;
      column = next;
    }
  }
  return position == data.length && start == textLength ? spans : nil;
}

static int32_t input_publish(void *raw, const uint8_t *bytes, size_t length,
                             const uint8_t *clusters, size_t cluster_length, BOOL grid) {
  @autoreleasepool {
    @try {
      RZMacView *control = (RZMacView *)lookup(raw, RZ_VIEW);
      if (!control)
        return missing();
      if (![control.view isKindOfClass:RZMacNativeView.class] || !accepting(control))
        return fail(RZ_ARGUMENT, @"text input requires a live custom view");
      if (!bytes || !length || length > RZ_EVENT_BYTES_LIMIT)
        return fail(RZ_ARGUMENT, @"invalid input snapshot size");
      if (grid &&
          (cluster_length > 524288 || cluster_length % 2 != 0 || (cluster_length && !clusters)))
        return fail(RZ_ARGUMENT, @"invalid input grid size");
      NSData *data = [NSData dataWithBytes:bytes length:length];
      NSData *gridData = grid ? [NSData dataWithBytes:clusters length:cluster_length] : nil;
      NSDictionary *value = [NSJSONSerialization JSONObjectWithData:data options:0 error:NULL];
      NSData *spans = input_snapshot_spans(value);
      if (!spans)
        return fail(RZ_ARGUMENT, @"invalid text/geometry snapshot");
      RZMacNativeView *view = (RZMacNativeView *)control.view;
      int64_t epoch = [value[@"epoch"] longLongValue],
              revision = [value[@"revision"] longLongValue], ack = [value[@"ack"] longLongValue];
      if (ack > control.owner->sequence || epoch < view.inputEpoch ||
          (!view.inputSnapshot && epoch == view.inputEpoch) ||
          (view.inputSnapshot && (revision < [view.inputSnapshot[@"revision"] longLongValue] ||
                                  ack < view.inputAcknowledged)))
        return fail(RZ_ARGUMENT, @"stale text-input snapshot");
      if (view.inputSnapshot && revision == [view.inputSnapshot[@"revision"] longLongValue])
        return [data isEqualToData:view.inputData] && (gridData == view.inputGridData ||
                                                       [gridData isEqualToData:view.inputGridData])
                   ? 0
                   : fail(RZ_ARGUMENT, @"conflicting text-input revision");
      if (grid) {
        spans = input_grid_spans(value, gridData);
        if (!spans)
          return fail(RZ_ARGUMENT, @"invalid input grid geometry");
      }
      NSDictionary *previous = view.inputSnapshot;
      // Deactivate native focus under the previous producer epoch.
      [view syncInputContext];
      BOOL contextChanged = epoch != view.inputEpoch || ![value[@"enabled"] boolValue];
      if (contextChanged) {
        view.inputPending = NO;
        view.suppressInput = YES;
        [view.ownedInputContext discardMarkedText];
        [view clearInputMark];
        view.suppressInput = NO;
      }
      view.inputSnapshot = [value copy];
      view.inputSpans = spans;
      view.inputData = [data copy];
      view.inputGridData = gridData;
      view.inputEpoch = epoch;
      view.inputAcknowledged = ack;
      [view syncInputContext];
      if (!contextChanged && ack >= view.inputMutationSequence) {
        NSRange marked = input_pair(value, @"marked"), selected = input_selection(value);
        if (marked.location != NSNotFound && marked.length &&
            selected.location >= marked.location && NSMaxRange(selected) <= NSMaxRange(marked)) {
          view.inputTransientText = nil;
          view.inputMarkedRange = marked;
        } else {
          if (view.hasMarkedText) {
            view.suppressInput = YES;
            [view.ownedInputContext discardMarkedText];
            view.suppressInput = NO;
          }
          [view clearInputMark];
        }
      }
      view.window.acceptsMouseMovedEvents = YES;
      if (!view.inputTracking)
        [view updateTrackingAreas];
      if (![previous[@"text"] isEqual:value[@"text"]])
        NSAccessibilityPostNotification(view, NSAccessibilityValueChangedNotification);
      if (![previous[@"selectedStart"] isEqual:value[@"selectedStart"]] ||
          ![previous[@"selectedLength"] isEqual:value[@"selectedLength"]] ||
          ![previous[@"inputStart"] isEqual:value[@"inputStart"]] ||
          ![previous[@"inputLength"] isEqual:value[@"inputLength"]])
        NSAccessibilityPostNotification(view, NSAccessibilitySelectedTextChangedNotification);
      if (![previous[@"focused"] isEqual:value[@"focused"]])
        NSAccessibilityPostNotification(view, NSAccessibilityFocusedUIElementChangedNotification);
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
int32_t rinzu_macos_input_publish(void *raw, const uint8_t *snapshot, size_t length) {
  return input_publish(raw, snapshot, length, NULL, 0, NO);
}
int32_t rinzu_macos_input_publish_grid(void *raw, const uint8_t *snapshot, size_t length,
                                       const uint8_t *clusters, size_t cluster_length) {
  return input_publish(raw, snapshot, length, clusters, cluster_length, YES);
}
int32_t rinzu_macos_input_detach(void *raw) {
  @autoreleasepool {
    @try {
      RZMacView *view = (RZMacView *)lookup(raw, RZ_VIEW);
      if (!view)
        return missing();
      if (![view.view isKindOfClass:RZMacNativeView.class])
        return fail(RZ_ARGUMENT, @"not a custom input view");
      [(RZMacNativeView *)view.view detachInput];
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
int32_t rinzu_macos_input_discard(void *raw) {
  @autoreleasepool {
    @try {
      RZMacView *control = (RZMacView *)lookup(raw, RZ_VIEW);
      if (!control)
        return missing();
      if (![control.view isKindOfClass:RZMacNativeView.class])
        return fail(RZ_ARGUMENT, @"not a custom input view");
      RZMacNativeView *view = (RZMacNativeView *)control.view;
      [view unmarkText];
      view.suppressInput = YES;
      [view.ownedInputContext discardMarkedText];
      view.inputPending = NO;
      [view clearInputMark];
      view.suppressInput = NO;
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
int32_t rinzu_macos_input_state(void *raw, struct MacInputState *output) {
  @autoreleasepool {
    @try {
      RZMacView *control = (RZMacView *)lookup(raw, RZ_VIEW);
      if (!control)
        return missing();
      if (!output || ![control.view isKindOfClass:RZMacNativeView.class])
        return fail(RZ_ARGUMENT, @"invalid input state output");
      RZMacNativeView *view = (RZMacNativeView *)control.view;
      if (!view.inputSnapshot)
        return fail(RZ_ARGUMENT, @"input client is detached");
      NSRange selected = view.selectedRange, marked = view.markedRange;
      NSRect rect = input_screen_rect(view, input_caret(view));
      *output = (struct MacInputState){
          .epoch = view.inputEpoch,
          .selectedStart = selected.location == NSNotFound ? -1 : (int64_t)selected.location,
          .selectedLength = (int64_t)selected.length,
          .markedStart = marked.location == NSNotFound ? -1 : (int64_t)marked.location,
          .markedLength = (int64_t)marked.length,
          .x = rect.origin.x,
          .y = rect.origin.y,
          .width = rect.size.width,
          .height = rect.size.height,
          .enabled = view.inputEnabled,
          .focused = view.isAccessibilityFocused,
          .composing = view.hasMarkedText};
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}

int32_t rinzu_macos_input_ack(void *raw, int64_t epoch, int64_t sequence) {
  @autoreleasepool {
    @try {
      RZMacView *control = (RZMacView *)lookup(raw, RZ_VIEW);
      if (!control)
        return missing();
      if (![control.view isKindOfClass:RZMacNativeView.class])
        return fail(RZ_ARGUMENT, @"not a custom input view");
      RZMacNativeView *view = (RZMacNativeView *)control.view;
      if (!view.inputSnapshot || epoch != view.inputEpoch || sequence < view.inputAcknowledged ||
          sequence > control.owner->sequence)
        return fail(RZ_ARGUMENT, @"invalid input acknowledgement");
      view.inputAcknowledged = sequence;
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}

int32_t rinzu_macos_view_convert(void *raw, const struct MacRect *input_rect,
                                 struct MacRect *output, int32_t space) {
  @autoreleasepool {
    @try {
      RZMacView *view = (RZMacView *)lookup(raw, RZ_VIEW);
      if (!view)
        return missing();
      if (!input_rect || !output || !isfinite(input_rect->x) || !isfinite(input_rect->y) ||
          !isfinite(input_rect->width) || !isfinite(input_rect->height) || input_rect->width < 0 ||
          input_rect->height < 0 || space < 0 || space > 3 || (space >= 2 && !view.view.window))
        return fail(RZ_ARGUMENT, @"invalid coordinate conversion");
      NSRect rect = nsrect(input_rect);
      if (space == 0)
        rect = [view.view convertRectToBacking:rect];
      if (space == 1)
        rect = [view.view convertRectFromBacking:rect];
      if (space == 2)
        rect = [view.view.window convertRectToScreen:[view.view convertRect:rect toView:nil]];
      if (space == 3)
        rect = [view.view convertRect:[view.view.window convertRectFromScreen:rect] fromView:nil];
      *output = (struct MacRect){rect.origin.x, rect.origin.y, rect.size.width, rect.size.height};
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}

int32_t rinzu_macos_open_url(void *raw, const uint8_t *bytes, size_t length) {
  @autoreleasepool {
    @try {
      RZMacSession *session = (RZMacSession *)lookup(raw, RZ_SESSION);
      if (!session)
        return missing();
      if (session.stopping || !bytes || !length || length > 65536)
        return fail(RZ_ARGUMENT, @"invalid URL dispatch");
      NSString *value = text(bytes, length);
      NSURL *url = value ? [NSURL URLWithString:value] : nil;
      if (!url || !url.scheme.length)
        return fail(RZ_ARGUMENT, @"URL requires an absolute scheme");
      return [NSWorkspace.sharedWorkspace openURL:url]
                 ? 0
                 : fail(RZ_ARGUMENT, @"OS URL dispatch failed");
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
int32_t rinzu_macos_view_cursor(void *raw, int32_t cursor) {
  @autoreleasepool {
    @try {
      RZMacView *view = (RZMacView *)lookup(raw, RZ_VIEW);
      if (!view)
        return missing();
      if (![view.view isKindOfClass:RZMacNativeView.class] || cursor < 0 || cursor > 3)
        return fail(RZ_ARGUMENT, @"invalid custom view cursor");
      NSArray *cursors = @[
        NSCursor.arrowCursor, NSCursor.IBeamCursor, NSCursor.pointingHandCursor,
        NSCursor.crosshairCursor
      ];
      ((RZMacNativeView *)view.view).explicitCursor = cursors[(NSUInteger)cursor];
      [view.view.window invalidateCursorRectsForView:view.view];
      return 0;
    } @catch (NSException *exception) {
      return caught(exception);
    }
  }
}
