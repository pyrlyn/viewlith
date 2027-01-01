# Implementation roadmap (ordered, testable)

The deliverable of this repository is the plan. An implementing agent should create ordinary scoped PRs one phase at a time, not scaffold all engines at once. Each phase must demonstrably complete its acceptance gate. Stop for genuine user decision or unmet prerequisites, not for routine reversible decisions.

## P0 — Confirm contracts and reduce risk (before broad code)

- Review existing UILens Swift behavior and Figma concepts only if the user authorizes access. Do not copy code or assets across repositories without permission; use the desired scenarios as product contract.
- Confirm default host versions/toolchains and minimum platforms. Select a single stable Flutter/Dart version with macOS, Windows, Linux and Web support; document rationale. Respect the approved PolyForm Noncommercial 1.0.0 license and separate commercial licensing model; verify dependency compatibility and contribution rights before implementation.
- Spike public native rendering of one SwiftUI button on Apple Silicon in a dedicated story host; capture preview with true native surface. Separately spike one DOM fixture in sandboxed iframe. Test actual pointer events and keyboard focus, correct coordinate mapping and safe teardown. Investigate local Web pairing under secure browser restrictions. No arbitrary code execution, no external deploy.
- Record short decisions for broker language (initial Dart VM), wire schema and preview media baseline (PNG + input), capability contract, generated wrapper placement, consent, build cache and renderer states.

**Gate:** concrete evidence (fixture, capture, input action, logs and limits) on actual host, no fake rendered buttons, clear Web limitations. Reject unsupported transport, revise contract before bulk UI.

### P0 evidence

| Item | State |
|---|---|
| Decisions for broker, wire schema, media and capabilities | Recorded in [P0 contract decisions](decisions/p0-contracts.md), with the open questions for the owner |
| Limits of the Web | Written down in [Limits of the Web](architecture/web-limits.md) |
| Flutter version | Proposed, not built yet |
| DOM button in a sandboxed iframe | `fixtures/dom/button` exists. Its message and coordinate rules pass in Node 22. **It has not run in a browser yet**, and a capture needs a test driver |
| SwiftUI button in a story host | Not started. It needs a Mac on Apple Silicon with Xcode |

The gate is open until both spikes have run on a real host.

## P1 — Workbench shell and shared domain/protocol

- Create Flutter desktop/Web app and minimal Dart packages domain, protocol, session_client, ui_kit. Shared theme tokens and native desktop chrome. Build coherent left catalog, center preview, right args, action/tests panel, workspace header with design references; route basic responsive panes and accessibility.
- Define JSON Schema for commands, events, capabilities, story manifest, props, revisions, frame metadata and errors; generate conformance fixtures; implement pure typed models, serialization validation and fake transport for shell unit/Widget tests.
- UI fixtures use plainly labeled synthetic data only; don't imply that actual engines run yet.

So far: the [first protocol messages](architecture/protocol.md#the-schema-so-far) have a schema and fixtures. No package, model or shell exists.

**Gate:** compile and run same application shell on all four targets, keyboard and screen resizing verified; same design tokens/states; protocol test fixture passing; no native claims yet.

## P2 — Broker, safe Open Folder and adapter boundary

- Create Dart VM broker with explicit local IPC, lifecycle states and cancellation; Web-compatible client separately. Define guarded workspace registry/read-only scanning, multi-target fingerprints, declarative manifest, trust grant, toolchain detection, adapter registry/capabilities, process supervisor and log redaction.
- Implement build planning without executing until approved; owned scratch artifacts, source integrity, cancellation, per-session caps. Test malicious/unknown folders and process cleanup.
- Define developer opt-in embedded SDK contract and standalone generated host strategy, same stories/args; no universal compiler and no automatic unapproved package installs.

So far: the [first rules of the broker](architecture/security.md#the-broker-so-far) exist as a library with tests on Linux: it starts nothing in an untrusted folder, starts one approved fixture adapter, names missing tools and stops what it started. Detection, the manifest, the local channel, limits per session, builds and pairing do not exist. The gates of P0 and P1 are still open; this part needs nothing from them.

**Gate:** opening a synthetic project safely detects a target; untrusted folder never starts commands; trusted adapter launches exact fixture, reports missing dependencies, stops own processes. Browser can't spawn executable; pairing explicitly tested.

## P3 — First complete native vertical slice: SwiftUI macOS

- Swift adapter / SDK in dedicated module: register story factory with typed schema/fixtures, discovery from SwiftPM/Xcode target, generated bootstrap in owned scratch. Use native SwiftUI host render surface (AppKit window if useful); report genuine OS renderer.
- Build and launch from folder, list stories, select button/toggle/text input, frame transport to Flutter, real input/action event, typed edits, native AX where supported, light/dark/viewport and screenshot.
- Implement live argument updates and selective incremental build/restart preserving declared arg/story/env metadata. Report actual reload type; do not promise external Xcode private hot reload.
- Fixture embedded in existing sample app via dev-only SDK, standalone generated wrapper running identical stories; release build does not expose SDK endpoint.

**Gate:** end-to-end Mac native evidence for both modes, baseline screenshot/diff, invalid arg, compile error recovery, stop cleanup; memory/first-frame/input/rebuild baseline on exact host.

## P4 — Web native DOM and Flutter Web workbench

- Local web engine adapter uses project manifest/dev build and isolated browser context/iframe; actual HTML/CSS/framework components, typed props/events, framework-supported HMR or restart. Validate browser focus, sandbox and origin.
- Implement explicit local/remote secure broker pairing from Flutter Web; show native SwiftUI frame from target Mac and real input dispatch. No browser direct process execution, no weakening browser security or cross-origin trust.
- Keep local desktop and Web UI behavior identical. Test disconnect/reconnect and stale-generation frames.

**Gate:** native DOM preview and paired genuine macOS preview in Web, open catalog/edit/run test, secure rejection of unpaired client and no unsafe uploads.

## P5 — Expand native engines independently

Priority order: C# WinUI/WPF on Windows, Compose Desktop JVM (and KMP/Native targets when framework-supported), Dart Flutter, Linux GTK/Qt if desired, optional React/Vue/Angular/other JS adapters. For each: detect, configure, trust, compile actual fixture, standalone + embedded SDK, true live args and native input, capture/AX metadata, actual reload classification, deterministic native tests, platform packaging notes.
- .NET Hot Reload classify supported changes and restart fallback. Swift Native and Kotlin Native rebuild/restart baseline.
- Compose hot reload verify compatible runtime/target; Kotlin/JVM is not Kotlin Native.
- Flutter debug hot reload where supported; unsupported changes hot restart/full restart.
- JS HMR via framework adapter; no promise for arbitrary scripts.
- Third-party adapter template + protocol conformance; no shell special cases.
- Add launch-on-remote target host incrementally; allow multiple independent hosts without requiring one machine to run all OS toolchains.

**Gate per engine:** same workbench and schema, actual native control not translated, reported capability matrix, both integration modes, tests on real target OS, no change to shell except generic capability-driven feature.

## P6 — Advanced preview, tests, usability and performance

- Add richer AX inspector, frame acknowledgement/backpressure, keyboard/IME/drag/scroll/focus, viewport capture and diff threshold/baseline workflow, test scenarios replay with deterministic fixtures. Multi-engine workspace and concurrent sessions bounded. Add screen/window story, no args/no project/unsupported diagnostics. Add local optional GPU texture, native embed or compressed frames if measured end-to-end gain and no security/fidelity regression. Web remote streaming opt-in once safe.
- Independent UI acceptance for all shell controls in light/dark and native platform window chrome. Verify Figma matching and accessible interactions. Build packaging docs, offline setup, troubleshooting and adapter development guide.
- Implement and verify optional embedded workbench client/API; continue using common protocol. Do not require application SDK in production.

**Gate:** full exact-platform E2E + conformance and security tests, repeatable measurements including regressions and known limitations. User decides release/publication separately; no automatic publishing.

## Work decomposition

Possible independent work after P1/P2 contract freeze: Flutter UI package, broker/compiler supervisor, engine adapter tracks (one per framework), protocol schema/conformance, preview transport and QA. Owners must use exact branches/worktrees, agree schema before changes and avoid duplicating engine infrastructure. Start serial for the first vertical slice, parallelize only after proven contracts. Never skip acceptance to hit a roadmap date.
