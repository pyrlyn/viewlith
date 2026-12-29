# Framework-native renderer engine architecture

The adapter is responsible for a target framework and runtime, not merely a file extension. Each adapter supplies a toolchain detector, project scanner, manifest/story schema support, build plan, host lifecycle controller, preview transport and capability report. The host is a small application/library running the genuine target framework. Native components are instantiated on the correct UI/main thread with a real scene/window/surface as appropriate.

## Contract (conceptual)

- `probe(workspaceMetadata) -> Candidate[]` non-executing
- `capabilities(target, hostOS, toolchain) -> CapabilitySet`
- `discover(approvedTarget) -> Catalog`
- `prepareBuild(target, changedFiles, priorBuild) -> BuildPlan` (structured executable/args; trusted target only)
- `build(plan, cancellation) -> Artifact + Diagnostic[]`
- `launchHost(artifact, sessionToken, sandbox) -> HostEndpoint`
- `listStories / createStory / setArgs / setEnvironment / dispatchInput / captureFrame / inspect / runTest`
- `classifyReload(changeSet) / reload / shutdown`

Engine-specific implementation may use Swift, C#, Kotlin, Dart, JS/TS, C++ or other languages. No need for all languages to compile to Flutter. Each engine implements conformance protocol fixtures and emits typed responses. Explicit registration/type schema is required when safe reliable reflection/compiler metadata is unavailable.

## Support matrix (planned, not shipped)

| Engine | Genuine renderer / execution host | Build path | Live update design |
|---|---|---|---|
| Swift / SwiftUI | macOS SwiftUI hosted in a debug Swift host, UIKit previews only on corresponding iOS simulator/device; AppKit in native window | SwiftPM/Xcode build per supported project; explicit story factories | live arguments; incremental compilation + restart/state replay baseline; evaluate supported public reload mechanisms later, no private Xcode preview internals |
| Swift / AppKit | macOS AppKit NSView/window and native event loop | SwiftPM/Xcode | same; preserve actual drawing, backing scale, appearance and native input |
| C# / WinUI 3 | Windows native WinUI host | dotnet/MSBuild/XAML/Windows SDK as required | .NET Hot Reload where runtime and edit supported; restart fallback |
| C# / WPF | Windows WPF host | dotnet/MSBuild Windows; framework-specific | supported managed/XAML reload only, restart fallback |
| Kotlin / Compose Desktop/JVM | actual Compose Desktop JVM host on macOS/Windows/Linux; optionally dedicated Android emulator host later | Gradle/Kotlin plugin and target JVM | Compose Hot Reload if supported by exact compatible stack; otherwise incremental build and restart |
| Kotlin Multiplatform / Native | engine targets actual framework/OS (e.g. iOS Compose via simulator, macOS Native AppKit binding if explicitly supported); KMP is code-sharing technology, not standalone widget toolkit | Gradle/Kotlin Native linker / platform build tool | args live; compile and restart by default. No claim JVM hot reload works for native binaries |
| Dart / Flutter | real separate Flutter runner for macOS/Windows/Linux, browser Flutter target (mobile later) | Flutter/Dart tool; project pub dependencies and debug runner | documented Flutter debug hot reload where supported; hot restart/full restart where required |
| JavaScript/TypeScript / DOM | actual browser DOM, CSS and browser framework (React, Vue, Angular, custom elements via extension adapters) | selected project npm/pnpm/yarn/other configured dev/build command; no default network install | framework HMR where supported; iframe reload/state replay fallback |
| C/C++ / GTK, Qt | Linux GTK/Qt, Qt cross-platform where SDK available; no fake controls | supported project Meson/CMake/QMake/etc. only when configured | args live, incremental native compile/restart |
| Future framework | explicit adapter, host runtime, toolchain, fixture and capabilities | adapter-specific | tested and documented by capability |

Mobile native runtimes are future optional targets; workbench itself mandatory for macOS/Windows/Linux/Web. Desktop browser-hosted stories may use browser locally. A Web workbench with native engines pairs with machine/VM/runner for that OS; it is not a WebAssembly conversion of native GUI frameworks.

### Actual preview ownership

A target's render host owns timers, state, framework event dispatch, lifecycle, focus, native dialogs and rendering. It should provide a declared story surface, not screen-share the user's desktop. Support single widget and full scene/window story. Adapter declares display availability, scale, color mode, real window required, capture methods, input methods, AX semantics, reload class, test capabilities and version constraints. Broker rejects unsupported combinations before a build.

### Lifecycle and failures

State machine: discovered -> needs trust/toolchain -> ready -> building -> launching -> ready-to-preview -> reloading -> ready or diagnostic -> stopping -> stopped. A generation changes at every build/reload; host instances have unique IDs. Use timeouts/cancellation, per-host CPU/memory limits and exact session ownership. A crashed engine cannot crash Flutter or destroy other sessions. Retain previous successful frame, visibly stale, when build fails; release frame buffers only after consumer acknowledgment/timeout, terminate child process tree and wipe only owned scratch data on stop.

No shared mutable runtime across user projects. Engine can expose one selected story per session or bounded multi-story sessions later. Cache identity includes toolchain+adapter version, target, build options, source/dependency graph and environment fingerprint. Keep user caches untouched; allow explicit prune of Viewlith owned data.

## Primary references

- [SwiftUI previews documentation](https://developer.apple.com/documentation/swiftui/previews-in-xcode) (reference for developer experience; not a promise of external Xcode preview API)
- [.NET watch](https://learn.microsoft.com/en-us/dotnet/core/tools/dotnet-watch)
- [Flutter hot reload](https://docs.flutter.dev/tools/hot-reload)
- [Kotlin Multiplatform platform support](https://kotlinlang.org/docs/multiplatform/supported-platforms.html)

Pin actual compatible SDK versions and supported operations during each adapter spike. Do not advertise any engine until both embedded and standalone integration are tested on its supported host.
