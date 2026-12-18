# rinzu.macos

AppKit, CoreText, and Metal SDK for Rinzu on Apple Silicon. It provides native windows and controls, owned events, async UI scopes, 2D drawing, GPU resources, and document and sheet APIs.

## Install

Use the [Rinzu v0.7.0 macOS arm64 toolchain](https://github.com/remi0753/rinzu/releases/tag/v0.7.0) for [macOS SDK v0.5.6](https://github.com/remi0753/rinzu-macos/releases/tag/v0.5.6) and the examples in this checkout. Run GUI applications from a desktop session.

From your application directory, register the module and refresh the native build lock.

```sh
rinzu modules add rinzu.macos https://github.com/remi0753/rinzu-macos/releases/download/v0.5.6/rinzu-macos-0.5.6-aarch64-apple-darwin.tar.gz
rinzu lock .
```

Use `import rinzu.macos;` in the application. Commit the manifest and `rinzu.modules.lock`, then use `rinzu modules sync` in other checkouts. Rinzu verifies and reuses the archive's precompiled native libraries for JIT and AOT.

When upgrading, save a copy of `rinzu.toml`, move the existing `rinzu.modules.lock` aside, and remove the old `rinzu.macos` entry from the manifest. Update any exact `[toolchain]` pin to `0.7.0`. Run the install commands, then compare the regenerated lock with the saved copy to check the other dependencies.

### Build a precompiled SDK archive

On macOS arm64, build the archive from this SDK checkout with Rinzu v0.7.0 and Xcode's command-line tools.

```sh
MACOSX_DEPLOYMENT_TARGET=11.0 rinzu build . --public --output ../rinzu-macos-aarch64-apple-darwin.tar.gz
```

The archive contains the Rinzu sources, the macOS arm64 ABI descriptor, and
the compiled SDK libraries. It can be shared as a local file or hosted at a
public HTTPS URL. From the application directory, register the archive and
build the application.

```sh
rinzu modules add rinzu.macos ../rinzu-macos-aarch64-apple-darwin.tar.gz
rinzu build . --output ./my-app
```

Keep `import rinzu.macos;` in the application. The toolchain verifies the
published SDK and reuses its libraries. For an application with
`macos-app.json`, use `rinzu bundle . --output ./MyApp.app` to package the
executable, resources, and SDK libraries.

The examples in this SDK checkout use its sources for SDK development. Start with the [GUI guide](docs/guide.md), [API reference](docs/api.md), or [Metal example](examples/macos-metal/src/main.rinzu).

## Start and stop an application

application(title,width,height,body) owns the OS loop and invokes an async body receiving UiApplication. applicationWithSignals also registers cooperative process signals. Use app.primary for the initial UiScope and app.session for session-wide operations.

A scope owns its window, resources, and jobs. Dispatch owned UiEvent values in managed async handlers. Request stop when closing or quitting, stop intake, and await jobs/native/GPU completion before releasing their resources. Application shutdown is explicit; a native window does not become a transferable Worker value.

Session/Window/View and rendering resources are managed classes wrapping exported opaque handle types. Opaque handles have no methods or constructors and are used at the native ABI. Rect, Color, Event, and statistics are native scalar records with automatic writeback.

The low-level run handler has type fn(RunContext,Event)->Unit. RunContext is a language record containing session. Native code keeps the context through actual call/callback settlement and uses its checked fallback. Do not retain arbitrary managed callbacks outside supported call lifetimes.

## Controls and events

The [configuration guide](docs/guide.md#configure-application-controls)
covers window and activation policies, file and alert options, native text and
data settings, Canvas lifecycle, and recoverable event overflow.

The SDK includes labels, buttons, text fields/views, menus, checkboxes, layout helpers, accessibility, tooltips, themes, focus/scroll state, and owned window events. `windowOccluded` in `Window.state()` and
`eventWindowState.flags` reports AppKit occlusion separately from window visibility.
Occlusion-only transitions emit a state event, so applications can stop their own
work without polling. Keep application save/close policies in managed handlers. Programmatic state updates do not automatically reproduce user events.

Native views and Metal surfaces report raw key-down and key-up events. `UiEvent.text` owns the event's `NSEvent.characters` as UTF-8, including control characters and NUL. `keyCode` and `modifiers` retain the native values; `flags & keyRepeat` identifies repeats. The existing event queue limits apply to these snapshots. Applications interpret key meaning.

Custom drawn views can opt into `NSTextInputClient` with `View.publishInput`. An owned UTF-16 text and geometry projection supplies synchronous IME and accessibility queries. The SDK delivers marked text, replacement ranges, commits, commands, pointer and focus proposals as owned `eventInput` packets. The application owns editing, layout, authorization and routing. See the [custom input contract](docs/input.md).

Use `view.setAcceptsFileDrops(true)` on a custom input view to receive dropped file paths in input packets of kind 15. File drops are disabled by default.

`Session.clipboardText` and `Session.setClipboardText` support up to 8 MiB of UTF-8 text. Use `Session.clipboardTypes` to list available formats and `Session.clipboardData` to read one. `Session.setClipboardData` writes up to 16 representations of one item, with an 8 MiB total data limit.

List/table/tree DataView models use stable row IDs, columns, selection, expansion, sorting, and owned cell values. Dataset limits are 100000 rows, 32 columns, 16 MiB UTF-8 content, and tree depth 64. Generation yields every 256 rows and commits a completed model; failed or stopped updates discard uncommitted state. Serialize competing async operations on a view. These are bounded copied models, not remote paging or unbounded lists.

## Drawing and GPU resources

Metal APIs cover devices, buffers, textures, samplers, pipelines, compute/render commands, offscreen targets, uploads/readback, and asynchronous GPU completion. Resources must remain live through submitted work. Await physical completion before reuse or destroy.

`Buffer.inflateZlib` expands one zlib stream directly into a Metal buffer at offset zero and returns the number of bytes written. The buffer capacity limits the output. Discard the contents after an error because the buffer may contain partial output.

`Command.drawTrianglesInstanced` accepts a vertex range, instance count and base instance.
Metal's instance ID includes that base; applications bound shader buffer indexing.
`pixelRGBA8Srgb` and `pixelBGRA8Srgb` provide four-byte, hardware sRGB decode/encode.
They support sampling/rendering, not shader writes. Upload/readback preserve stored
encoded bytes. Shaders supply linear RGB and the selected blend contract.
Use Texture.setAlphaMode to declare how uploaded colors represent alpha.
Batch2D.renderTexture produces premultiplied output and records that mode for
subsequent drawing. Its clear color uses linear RGB and straight alpha.
`View.setPixelFormat(pixelBGRA8Srgb)` also declares the layer's sRGB color space;
changes require no GPU lease. Defaults remain compatible with existing clients.

Textures support RGBA8/BGRA8 and single-byte R8/Alpha8 storage. Alpha8 samples coverage as premultiplied `(a,a,a,a)` for ordinary tinted drawing; it is not a render-target format. `Texture.readChannel` returns one tightly packed stored byte channel. `Font.metrics` exposes unrounded CoreText face and underline measurements in logical points.

Session.fontCatalog provides owned installed-face descriptors. Font.info reports the actual face, traits, matrices and variation axes; withTraits and withVariation derive real fonts. Font.shape exposes unrounded line advances and owned visual-order run/glyph/UTF-16 cluster data. TextLayout.fragment retains complete shaped clusters for independent rasterization, including fallback and color glyphs. Application segmentation, layout and cache policies stay in Rinzu. [Font and shaping guide](docs/guide.md#font-catalog-and-shaped-text)

Batch2D preserves draw order and batches compatible texture/filter/clip operations. Low-level coordinates are top-left drawable pixels. The managed canvas uses points with backing scale, and offers explicit pixel mode. Images are decoded/uploaded on Main. Text2D is a reusable shaped-text/texture snapshot; rebuild it when text changes.

Surface rendering admits only a drawable matching the captured pixel extent. `Command.beginRenderMatching` exposes that check; a size mismatch remains idle and unleased. Canvas jobs manage a surface, batch, frame waits, and cleanup. Invalidation coalesces requests. Idle/hidden/minimized/occluded views stop their frame timer; unavailable drawables use bounded backoff. `View.frameClock` keeps its Main RunLoop deadline contract. `View.displayClock`
uses the view's CADisplayLink on macOS 14+, capped by the screen and requested
maximum FPS, with deadline fallback on earlier systems. `FrameClock.timing`
identifies the active source and exposes native timestamps/period. Paused, idle
and hidden readers have no active display callback. Neither clock promises an
exact callback rate under system load.

A Metal surface stretches its last frame to fill new bounds by default.
Use `view.setSurfaceStretching(false)` to keep that frame at its original scale
in the top left and clip any overflow until the next frame arrives. This applies
to programmatic layout changes as well as window resizing. It works independently
of `Window.setLiveResizePreview`, which defers drawing during a drag.
Call `view.setSurfaceStretching(true)` to restore stretching.

`Window.setTransparentBackground` controls window composition and restores its
previous background when disabled. Titled windows use a nearly clear backing
to keep the native title bar drawn. Borderless windows use a clear backing.
Use `View.setSurfaceOpaque(false)` on each
Metal surface that supplies alpha. The renderer owns its pixel colors and alpha.

## Documents and sheets

The document layer provides state, selection, undo/redo, snapshots, and explicit file saving. Await saves and resource users before closing. Open/save panels and alert sheets complete asynchronously; distinguish user cancellation from ordinary Error and runtime cancellation. Keep UI event and text ownership rules when composing IME or document callbacks.

### Text view keys

`TextView.setEditable` switches between editable and selectable read-only
text. Once the view is attached, `TextView.configureKeys` can register up to
128 bindings for one text view per window. A binding has a single key character
as returned by AppKit's `charactersIgnoringModifiers`, a combination of the
Shift, Control, Option, and Command flags, a context, and a command.

Use `textKeyReadOnly`, `textKeyEditable`, or `textKeyFindBar` for contextual
bindings. `textKeyWindow` supplies a fallback within the owning window.
Editing, motion, and find commands run before AppKit dispatches the key.
A positive binding action also emits `eventAction` with the text view and
window identities for the initial key press. Active IME composition receives
the original keys. The containing scroll view hosts the optional find bar.
Closing the view or window releases its key routes.

## Bundled resources

session.resourceRoot returns Option<String> for application assets, or None in an ordinary JIT/console host. resourcePath validates a package-relative name and returns its bundled absolute path without reading it or changing cwd.

Use rinzu bundle to create an application from macos-app.json, then bundle-verify to inspect the generated inventory and ad-hoc signature. Keep the entire bundle together. Native OS-image compatibility still applies. Developer ID signing, notarization, and App Store submission are separate distribution steps.

See [AOT and bundle distribution](https://github.com/remi0753/rinzu/blob/v0.7.0/docs/tooling/distribution.md).

The distribution test can verify a local candidate before publishing. It checks archive integrity, offline restoration, AOT builds of all examples, JIT, and relocated signed bundles.

## Compatibility and source provenance

| SDK tag  | Dependency                          | Rinzu                                     | Target      |
| -------- | ----------------------------------- | ----------------------------------------- | ----------- |
| `v0.5.6` | Precompiled module and SDK checkout | Verified with Rinzu `0.7.0`               | macOS arm64 |
| `v0.5.5` | Precompiled module and SDK checkout | Verified with Rinzu `0.7.0`               | macOS arm64 |
| `v0.5.4` | Precompiled module and SDK checkout | Verified with Rinzu `0.6.2`               | macOS arm64 |
| `v0.5.3` | Precompiled module and SDK checkout | Verified with Rinzu `0.6.2`               | macOS arm64 |
| `v0.5.2` | Precompiled module and SDK checkout | Verified with Rinzu `0.6.1`               | macOS arm64 |
| `v0.5.1` | Precompiled module and SDK checkout | Verified with Rinzu `0.6.0`               | macOS arm64 |
| `v0.4.0` | Published module and SDK checkout   | Verified with Rinzu `0.4.0`               | macOS arm64 |
| `v0.3.0` | Published module and SDK checkout   | Verified with Rinzu `0.4.0`               | macOS arm64 |
| `v0.2.0` | Published module and SDK checkout   | Verified with Rinzu `0.4.0`               | macOS arm64 |
| `v0.1.5` | Published module and SDK checkout   | Verified with Rinzu `0.4.0`               | macOS arm64 |
| `v0.1.4` | Published module and SDK checkout   | Verified with Rinzu `0.4.0`               | macOS arm64 |
| `v0.1.3` | Published module and SDK checkout   | Verified with Rinzu `0.4.0`               | macOS arm64 |
| `v0.1.2` | Published module and SDK checkout   | Verified with Rinzu `0.4.0`               | macOS arm64 |
| `v0.1.1` | Published module and SDK checkout   | Verified with Rinzu `0.4.0`               | macOS arm64 |
| `v0.1.0` | Published module                    | Toolchain with native SDK archive support | macOS arm64 |
| `v0.1.0` | SDK checkout                        | Released Rinzu `0.3.0`                    | macOS arm64 |

The SDK, examples, and original test vectors come from the [Rinzu v0.2.0 source tree](https://github.com/remi0753/rinzu/tree/7aa3591af36cf4635f579a8d12803362dc48bff8/sdk/macos). The repository records upstream commit `7aa3591af36cf4635f579a8d12803362dc48bff8` as the extraction baseline.

See the [v0.4.0 validation record](docs/window-validation.md#v040-release-validation) for the distribution and SDK results.

For v0.3.0, use `Device.batch2D` and `UiScope.canvas2D` or
`canvas2DWithOptions` to create drawing objects. Use `Document.create` or
`Document.withHistory` to create documents and `Document.snapshot` to obtain
save snapshots. These factories initialize the additional state used by the
release. [Validation](docs/input-validation.md#v030-release-validation)

## Verify the SDK

Run the tests from an unlocked macOS session with Metal and Xcode command-line tools. Put Rinzu v0.7.0 on `PATH`. The published archive check also needs network access.

```sh
rinzu test ./tests
sh tests/native/run.sh
sh tests/integration/run.sh
```

The Rinzu runner finds the SDK tests in `*.test.rinzu` files. The native script builds and runs the Objective-C probes with Clang, including the AddressSanitizer, UndefinedBehaviorSanitizer and ThreadSanitizer variants. The integration script starts separate processes for JIT/AOT comparisons, the example applications, interrupt handling, and deployment. Scenario assertions for the SDK and examples live in Rinzu files.

Set `RINZU_SOURCE_ROOT` to the matching Rinzu source checkout to also run
the integration suite's interrupt and callback cases with an AOT runtime
built from the fixed C sources under AddressSanitizer and UndefinedBehaviorSanitizer.

The shell scripts put binaries, logs, and caches in the Git-ignored `build/tests/native/` and `build/tests/integration/` directories. Each script creates and removes its own directory for the run. The integration launcher gives test processes a deadline and rejects non-cancellation cleanup diagnostics when cancellation is expected. Example tests have their own Rinzu entry points under `tests/examples/` and import the same source used to build the examples. The AppKit input driver exercises native text events, IME commits, and sheet responses through the ordinary SDK entry points. The Editor IME test uses that driver to start composition. Distribution tests exercise archive installation and produce their app bundles in the same build directory.

The acquisition tests check the cancellation location after a native call returns. For Canvas2D, the test observes a scope-owned canvas when cancellation prevents the caller from receiving it, then checks that shutdown releases its resources.

```sh
rinzu test ./tests --list
rinzu test ./tests/document.test.rinzu --case 'reset changes document generation and clears history'
sh tests/native/run.sh tsan
sh tests/integration/run.sh runner
sh tests/integration/run.sh appkit
sh tests/integration/run.sh acquisitions
sh tests/integration/run.sh distribution-candidate
```

Use `--format json` for case results and resource settlement reports. The `distribution-candidate` suite builds a precompiled archive with `rinzu build --public` and tests it offline. To verify a prebuilt archive instead, set `RINZU_MACOS_TEST_ARCHIVE` to its absolute path and `RINZU_MACOS_TEST_SHA256` to its expected digest. Providing both variables also selects candidate-only verification when running `distribution` or `all`.

## OS environment snapshots

`Session.observeEnvironment(true)` owns opt-in font, accessibility display,
screen-change and wake observers until disabled or the Session closes.
`eventEnvironment` carries a reason flag; `Session.environment()` is an owned
scalar snapshot with monotonically increasing font/environment generations and
current reduce-motion/transparency/contrast/color preferences. Notification
coalescing uses the ordinary bounded event queue. Late callbacks cannot re-open
a stopped owner. Font selection, rendering preferences and recovery policy belong
to the application.

A physically settled Metal surface can rebind to another Device in the same
Session with `View.setDevice`. Its view identity and frame reader remain stable.
`Device.isAvailable` exposes Metal's removal-request state. Clients recreate
their pipelines, buffers and textures; the SDK does not retain application caches.

The v0.2.0 API report flags one constructor change: Batch2D owns four additional
sRGB pipelines. Use `Device.batch2D` to acquire batches; existing factory calls,
legacy formats and examples remain supported. The new features are generic Metal
and OS environment bindings; application color, layout and scheduling policy stay
outside this SDK. [Validation](docs/rendering-validation.md)

### Matching input to displayed drawables

Call `command.tagPresentation(tag)` after beginning a render pass on a surface and before committing it. Use positive identifiers. For a raw mouse event, `view.presentedTag(event.pointerUptime())` returns the latest tag whose confirmed Metal presentation time is at or before the AppKit event timestamp. A result of zero means there is no matching observation. A surface retains its last 64 tagged presentation callbacks. A dropped drawable, an abandoned command or a GPU completion alone cannot publish a tag. Callbacks that have not arrived yet are outside this history.
