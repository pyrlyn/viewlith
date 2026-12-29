# Repository layout and module ownership

Proposed logical workspace (directories will be created during implementation, not in this architecture-only commit):

```text
apps/workbench/                     Flutter desktop + Web (one product)
apps/host_broker/                   standalone Dart VM CLI/service (local or paired)
packages/ui_kit/                    shared Flutter tokens, widgets, theme, icons
packages/workbench_domain/          immutable workspace/story/session/argument/test models
packages/protocol/                  versioned envelopes, schema, codec, capabilities
packages/session_client/            transport, auth pairing, session state and commands
packages/workspace_discovery/       manifest and project fingerprints; Dart VM-only operations
packages/compiler_supervisor/       DAG, watch/debounce, diagnostics, cache, process lifetime
packages/preview_transport/         frame metadata, snapshots, input messages, client controller
packages/preview_desktop/           optional platform plugins for verified import/native surfaces
packages/testing_core/              fixture runner, assertions, baselines, image comparison interface
sdk/<framework>/                    small opt-in registration + typed args/events bridge
engines/<framework>/                adapter bootstrap, discovery/build/reload/capture implementation
fixtures/<framework>/               synthetic runnable controls/screens, nonsecret assets
schemas/                            language-neutral protocol and manifest schemas as source of truth
tools/                              documented helper scripts / generated conformance fixtures
docs/                               living Obsidian-friendly Markdown architecture
```

Do not create empty directories that imply support. Add a package only when the roadmap milestone uses it. Prefer modular Dart packages rather than a prematurely complicated application framework. VM-only filesystem/compiler functions never import into Web; domain and protocol must compile without `dart:io`. Web and desktop transports implement a common interface selected by conditional imports, and share UI, domain state and capabilities.

| Module | Owns | Must not own |
|---|---|---|
| Workbench | composition, navigation, theme, inspector, actions, keyboard and accessibility | native compiler invocations or platform-specific target controls |
| UI kit | reusable Cross platform UIKit controls, design token mapping with light/dark, focus, contrast | story domain or renderer details |
| Domain | immutable canonical IDs, schema validation, diagnostics, local documented state | OS services or widget dependencies |
| Protocol | language-neutral messages and compatibility tests | engine implementation or business UI |
| Session client | connection, retries, generation filtering, commands, frame subscriptions | executable project code |
| Broker | adapter discovery, trust gates, session/resource supervisor, scheduling, remote pairing | rendering component semantics or Flutter UI |
| Compiler supervisor | file events, target graph, isolated build/cache, cancellation, toolchain version checks, diagnostics | compiler wishing, code generation without explicit registration rules |
| Adapter | supported framework detection, story metadata, toolchain and render-host lifecycle | shell UI custom behavior |
| Renderer host | instantiate, update and render actual story on native UI thread, input dispatch, inspection | network credentials, unrestricted files, automatic publishing |
| SDK | story registration and explicit serializable args/fixtures, launch handshake, event collection | production telemetry or obligatory Viewlith runtime in release |
| Preview transport | generation-correct frame stream or native surface, coordinate/input contract | driver-specific rendering, capture outside declared host surface |
| Testing core | test metadata, screenshot baseline lifecycle, diff and deterministic assertion contracts | adopting baselines silently |

## State and dependency rules

Use a typed state reducer or equivalent for project catalog, selected story, argument revisions, connection, build generation and test runs. Keep side effects behind services and inject transports/adapters for tests. A single immutable story ID consists of workspace, engine, declared component and story IDs, not a label or file path. Workspace state may be stored as versioned local JSON; source project metadata is explicit via manifest. Secrets and tokens never belong to story args or baselines.

Dependency direction: Flutter UI -> domain/controller -> protocol/client interfaces; broker -> adapter registry -> compiler and hosts. Renderer implementations never import workbench UI. Conformance tests are shared contract fixtures in schemas and each language validates them. Do not fork the UI to add a new engine.

Packaging: desktop installer contains workbench, broker and only explicitly bundled reliable runtimes; optional adapters have independent versions/checksums and install in user-controlled workspace/cache. Web bundle is just the frontend; a target-specific companion is installed separately with clear pairing. Do not bundle Xcode, .NET SDK, JDK, Android SDK or other licensed toolchains; detect installed versions, provide instructions, do not silently install.
