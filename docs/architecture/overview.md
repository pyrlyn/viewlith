# Architecture and invariants

## Goal

A single workbench can discover, run, inspect and test component stories built with unrelated UI frameworks. The user's actual code is the source of truth. A SwiftUI story is compiled by Swift/Xcode and rendered by SwiftUI; a C# story by .NET and WinUI/WPF; a Kotlin/Compose story by its own toolchain; Dart by Flutter; JavaScript/TypeScript by its browser framework. Rendering cross-process pixels is acceptable; simulating the component with a different toolkit is not.

The shell, protocol and engine are three separate ownership boundaries. The same shell layout and behavior across macOS, Windows, Linux and browser use Cross platform UIKit tokens and reusable Flutter widgets. Native window controls only differ on desktop. A preview may deliberately look different across target platforms.

## Logical diagram

```mermaid
flowchart LR
  UI[Flutter workbench desktop or web] --> Client[Workbench controller and protocol client]
  Client <--> Broker[Session and capability broker]
  Broker --> Discover[Workspace discovery and trust]
  Broker --> Build[Compiler supervisor and watcher]
  Broker --> Adapter[Engine adapter contract]
  Build --> Adapter
  Adapter --> Host[Framework-native render host]
  Host --> Surface[Actual framework output]
  Surface --> Transport[Frame or interactive surface transport]
  Transport --> UI
  Host --> Events[Input events and inspection]
  Events --> Broker
```

For browser JavaScript/DOM stories, the renderer can run in an isolated browser context using the browser's own engine. For a native preview served to the browser, the broker and host execute on a paired computer with the required OS, SDK and runtime. A Mac does not pretend to host WPF; a Windows machine does not execute SwiftUI/AppKit.

## Decisions and non-goals

1. **Flutter-only shell**. Dart domain, session client and presentation state shared among all four targets. Desktop shell talks to the local broker over a private local channel. Web connects to an explicitly paired broker (local or remote). A standalone broker CLI shares platform-neutral Dart modules; no persistent server is required for desktop.
2. **Real native hosts, not UI translation**. Renderer adapters are independently versioned and can be written using each target framework. The host loads a registered story factory and executes on the target UI thread.
3. **Two component integration modes**. Embedded SDK inside a developer's existing application; standalone opened-folder builds a generated small host without modifying the source by default. Both use the same story schema, protocol and test contracts. Optional embedded workbench widget/client is a separate integration, not required for MVP.
4. **Target support is capability-based**. No claim that any language, arbitrary source folder, framework version or platform is supported by default. A framework adapter, SDK/toolchain and explicit component invocation contract are required. Unknown projects return actionable diagnostic and a configuration proposal, not guesses.
5. **Minimal v1 transport**. Control protocol JSON RPC-style envelopes over authenticated local streams or WebSocket with strict validation; frame transport separate. Start with exact PNG frames and real input roundtrip; optimize with shared texture/encoded frames/WebRTC when measured. No speculative network infrastructure, no multi-user production service in MVP.
6. **Hot reload is a negotiated capability** rather than a universal compiler feature. Persistent session supports live args, native runtime hot reload where documented, fallback selective rebuild/restart with explicit state restore. Never silently pretend fallback is in-process reload.
7. **Local-first**. No central storage of source, screenshots or credentials. Offline operation for local hosts works after dependencies are installed; remote execution is explicit and isolated.
8. **Do not subclass or inject into arbitrary processes**. Host code and toolchains must be trusted, opt-in and isolated. No private framework APIs or code injection into arbitrary applications.

## Product flow

Open Folder -> fingerprint build and adapter candidates -> review scope/trust -> resolve SDK and manifest -> list stories -> build preview host -> open session -> select story -> obtain prop schema, preview and accessibility -> apply typed changes -> watch edits -> classify reload -> show generation-correct frames/events/errors -> run deterministic test -> compare baseline -> explicitly accept baseline or diagnose.

## Reference material (validate version compatibility at implementation time)

- [Flutter platform support and desktop integration](https://docs.flutter.dev/platform-integration/desktop)
- [Flutter macOS platform views](https://docs.flutter.dev/platform-integration/macos/platform-views)
- [Flutter architecture](https://docs.flutter.dev/resources/architectural-overview)
- [Kotlin supported-platform stability](https://kotlinlang.org/docs/multiplatform/supported-platforms.html)

A platform view on one OS is not a universal native-hosting guarantee. Frame transport is the portable baseline, optional validated native embedding an optimization.
