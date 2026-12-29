# Genuine preview transport and interactive surfaces

## Baseline

Frame transport is the required portable path. The engine mounts the real story using its framework render lifecycle at declared viewport/scale/theme, captures only the story surface and sends PNG for first proof. For responsive continuous updates use measured changed-region or encoded frames; local desktop may use shared-memory surfaces or external texture plugins, after profiling. For native input fidelity use actual framework event dispatch or verified native hosting (supported desktop platform view/native child view where public APIs permit). Native rendering is real even when composited as a remote frame; the host, not Flutter, owns control layout and semantics.

Browser DOM rendering can use isolated sandboxed iframe on controlled origin with explicit event bridge. Prefer actual DOM and accessibility over screenshots when browser story is same local/paired target. No reading arbitrary adjacent tabs or cross-origin frames. Native engines connected from browser require companion on target OS or explicitly authorized remote runner; browser does not directly load native toolkit binaries.

## Per-platform candidates for spike

- macOS: SwiftUI hosting/AppKit or Flutter platform view if supported, actual window/render target; capture only declared surface using public APIs or framework-provided image/snapshot. AppKit native input/AX via own host. Real SwiftUI preview and focus/IME tested.
- Windows: actual WinUI/WPF window or offscreen/framework target; public APIs for dedicated window capture, verified native input and accessibility/UI Automation for own preview.
- Linux: GTK/Qt/Compose/Flutter surface; framework capture or isolated compositor under X11/Wayland. Explicit permission for any desktop portal; do not capture unrelated host windows. Validate Wayland constraints rather than claim X11 methods work everywhere.
- Web: DOM/Flutter Web story runs within isolated browser context; native remote preview uses secure WebSocket control + bounded binary frame stream. WebRTC/video may be added only if measured and after threat model; no deployment default.

Use deterministic first-frame fixture to prove native renderer rather than a Flutter representation. Expose capture source and engine/platform in UI. Unsupported mode, headless prerequisites and genuine window requirement are visible.

## Geometry / input

The shell calculates letterbox/fit/100%/zoom transform from actual frame's logical and physical sizes. Input coordinates inverse-transform into logical renderer coordinates, clip to surface bounds, include frame/generation token. Host validates event focus/session/viewport. Real pointer press/release, drag, scroll, keyboard modifiers, tab navigation, hover, text/IME composition and focus blur where supported; no OS-wide input injection. Record input capture time, host dispatch acknowledgment and new frame; avoid duplicate effects upon reconnect. Keyboard shortcut interception needs explicit focus ownership (Ctrl/Cmd+K belongs to shell except preview focused with negotiated pass-through). Capture and AX metadata may be delayed; never claim exact current frame based solely on an old accessibility tree.

## Preview UI behavior

Placeholder shows engine startup, compiling, loading, disconnected, unsupported, ready or stale LAST-GOOD frame with generation and time. Show zoom controls, grid, background, placement, logical/pixel size, scale, theme and actual selected story. Real frame remains independent of shell theme; a dark workbench can preview light component. No arbitrary full desktop capture by default. User can save an explicit screenshot or run baseline test, and can inspect source location (open locally only with authorization).

## Performance

Measure first-frame time separately from hot reload and input latency, memory/cpu per host and data transfer. Start at bounded frame rate and update on content changes. Reuse warmed host only within approved target; don't globally pool unrelated user code. Cap dimensions, memory, queued frames, build concurrency and wall/timeouts. Cancel long operations without deleting user's sources. Optional GPU/shared texture or WebRTC path only has value if independent measurements improve fidelity/latency without an unacceptable regression.
