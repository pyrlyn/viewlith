# Viewlith

**Architecture proposal — documentation, one small browser fixture, the first protocol messages as JSON Schema and the first rules of the broker as a tested Dart library. There is no program to run yet.** Viewlith is a universal, interactive component workbench: a Storybook-like experience for real UI components from different languages, frameworks, and operating systems. One consistent Flutter UI for macOS, Windows, Linux and Web; genuine framework-owned rendering, not approximations painted by the workbench.

## Product

- Open a workspace or folder and discover, build, preview, edit, reload, and test its components with the correct compiler and toolchain.
- Embed a development-only Viewlith adapter/preview host in an existing application or use an isolated standalone renderer.
- Change typed arguments, viewport, appearance, data scenarios and interactions in real time; inspect events, compare images and run native UI tests.
- Add engines independently without modifying the Flutter shell or translating the target component into Dart.
- Keep Web useful for local web previews and paired local/remote native hosts; a browser cannot directly execute AppKit, WinUI, GTK or JVM/Native GUI programs.

The first milestone is a proven vertical slice, not universal support at once. No application code, binaries, runner registration, releases or CI deployment are included in this revision.

## Reading order

1. [Architecture and boundaries](docs/architecture/overview.md)
2. [Module layout and responsibilities](docs/architecture/modules.md)
3. [Workspace discovery and both integration modes](docs/architecture/workspace-and-integration.md)
4. [Renderer engine architecture and support matrix](docs/architecture/renderers.md)
5. [Versioned protocol and data model](docs/architecture/protocol.md)
6. [Preview transport and real interaction](docs/architecture/preview.md)
7. [Live editing, compiler lifecycle and hot reload](docs/architecture/hot-reload.md)
8. [Flutter workbench and Cross platform UIKit](docs/architecture/workbench-ui.md)
9. [Trust, security, isolation and privacy](docs/architecture/security.md)
10. [Test strategy and quality gates](docs/architecture/testing.md)
11. [Implementation roadmap with acceptance criteria](docs/roadmap.md)
12. [Implementation agent handoff](docs/agent-implementation-prompt.md)

## Decisions

Flutter is the workbench only. The protocol and adapters are language-independent. Start with Dart packages shared by Flutter desktop/Web and a standalone Dart CLI/broker; keep OS-specific capture/embedding in narrowly scoped adapter or platform plugins. Use public toolchain APIs, advertise capabilities, and measure rungs of reload rather than promising arbitrary binary patching. Do not introduce a database, server deployment, custom compiler, or translation layer until a measured need warrants one.

Names and APIs below are proposals; validate them in spikes before freezing a version.

## License

Viewlith is source-available under the [PolyForm Noncommercial License 1.0.0](LICENSE). Personal and other permitted noncommercial uses are free under the license, including the expressly permitted organizations described in its terms. Commercial use outside those permissions requires a separate commercial license from the applicable rights holders. Contact the Pyrlyn maintainers through this repository to discuss commercial licensing; no commercial rights are granted by this notice. This is not an OSI-approved open-source license.

Third-party components remain under their respective licenses. Contributions must have documented rights sufficient for the intended licensing model; do not assume rights to offer third-party contributions commercially.
