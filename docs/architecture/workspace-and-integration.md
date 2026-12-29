# Integration modes and automatic discovery

## A — Standalone Open Folder / Open Project

A user chooses a folder containing a component library, sample app or monorepo. Viewlith first performs a **non-executing scan** limited to that chosen root. It reads approved project metadata and known file names, never runs arbitrary developer scripts during discovery. Detect candidate targets from manifests (for example Package.swift/Xcode projects, .csproj/.sln, settings.gradle.kts/build.gradle.kts, pubspec.yaml, package.json/tsconfig), toolchain pins and explicit Viewlith metadata. In a polyglot monorepo enumerate multiple candidates instead of choosing one by extension. Do not traverse symlinks outside the workspace.

Proposed `viewlith.yaml` declarative manifest concept:

```yaml
version: 1
workspace: sample-controls
targets:
  - id: swift-macos
    engine: swiftui
    project: Samples/Swift
    target: ViewlithFixtures
    supportedHosts: [macos]
    stories: [Sources/Stories]
  - id: web-components
    engine: web
    project: Samples/Web
    target: preview
    supportedHosts: [web, macos, windows, linux]
    stories: [src/stories]
```

This is a design example, not executable configuration. Schema must define supported engine IDs, relative paths confined to workspace, pinned toolchain, explicit target/entrypoint, source/story discovery rules, reload strategy and optional capabilities. Argument changes and fixtures are typed and bounded. Manifest never carries raw secrets or shell snippets. If build customization is necessary, treat executable scripts as explicit trusted project commands, displayed before first execution.

Discovery strategy from least to most powerful:

1. Existing manifest or SDK registration metadata -> exact candidates.
2. Known framework adapter introspection of declared public story factories or annotations and build graph. Static AST/symbol enumeration is optional, not a universal promise (many functions are not independently constructible).
3. If folder has components but no stories, present a proposed generated fixture/stub and inferred prop schema where reliable. User/agent approves the exact target and generated wrappers; do not import all arbitrary functions or run code by guessing constructors.
4. Display unresolved prerequisites (missing SDK, incompatible target, missing dependency, unsupported build graph) with concrete instructions. No silent install, untrusted code execution, or pretending not-yet-indexed components are supported.

After scoped trust, use the native compiler and project's declared build graph: dependency resolution, compile selected preview target, launch isolated host, retrieve catalog, validate schemas and add entries automatically. Generate adapter wrapper/build target in a broker-owned scratch or explicitly opted-in project directory; retain source references, never modify user's code by default. Use normal compiler dependency graph and hash only relevant inputs. Do not attempt a single universal compiler. Multiple engine hosts can coexist in one workspace, independently cancellable.

For a changed file, map it to affected targets/stories, coalesce changes, trigger a legitimate incremental build or runtime reload, publish fresh catalog/preview revision. Failed compilation leaves last-good preview visible with a clearly stale label and actual location-aware diagnostics. Deleted story is invalidated rather than silently reusing its ID.

## B — Embedded SDK / Existing application

An existing target application or UI library subscribes to Viewlith via a dev-only SDK/adaptor with small APIs: register story, typed args, construct/destroy preview, report event and optional snapshot/AX metadata. A story factory receives context (theme/locale/viewport), validates arguments and returns or mounts the framework's genuine widget/view. App/module dependencies, dependency-injection test fakes, fonts and assets can be reused. For full-screen application stories, launch a safe debug session or isolated preview target using synthetic data. No process injection or attach to production applications.

Embedding surfaces:
- **Target app embeds SDK:** launch explicitly dev mode; local discovery handshake/pairing and optional developer menu. Catalog and renderer exposed to Viewlith; shut down on exit and disable in release builds.
- **Standalone workbench embeds target previews:** the default mode described above; all target engines can open inside one workbench session without linking application binaries into Flutter.
- **Optional external host embeds workbench/client:** a documented reusable Flutter module or protocol client that can show a workbench view inside another dev tool, after core transport and safety are validated. Separate from mandatory renderer SDK. Web iframe is isolated and uses origin-scoped messaging; no hidden cross-origin control.

The two mandatory modes share manifest/story IDs, argument schema, adapter version and preview transport. Test the same fixture stories in both modes; no duplicate business logic or second incompatible protocol.

## Developer workflow

1. Open folder, inspect and trust the exact selected target(s).
2. Select adapter, compiler, platform runner and story; broker resolves and reports build plan.
3. Compiler produces artifact in owned scratch; renderer advertises catalog and capabilities.
4. Preview auto appears; change args in inspector; events reflect invocation.
5. Edit actual source in preferred editor; watcher compiles/reloads just the affected target.
6. Run test and compare visual baseline, request explicit acceptance of changed images.
7. Stop session to terminate child processes and release buffers. Reopen using safe workspace state.
