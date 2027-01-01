# Trust, isolation and privacy

Viewlith executes foreign project code and compiler tooling; treat this as running an application, not viewing a passive document.

- Workspace discovery is read-only and constrained to selected directory. No arbitrary executing scripts, package installation, network access, shell expansion, symlinks outside scope, or credential access before explicit trust. Show target, toolchain, paths, executable/args and permissions before first build. Trust scoped by workspace and target identity, engine/toolchain changes and suspicious manifest changes require review.
- Separate broker, shell and engine processes. Render host least privilege, owned scratch, minimal environment, no inherited GitHub tokens/SSH agents/secrets/keychain, no auto-loading production configurations. Input fixture/synthetic data; no local personal app sessions. Use sandbox/VM or restricted user and resource caps for untrusted code as platform supports; when isolation is insufficient, mark and refuse untrusted execution rather than claim process isolation is security.
- Build tools may legitimately need dependencies; ask for specific network/dependency resolution scope, validate lock files, pin toolchain/adapter and verify artifacts. Do not auto-fetch and run arbitrary adapters or grant generic access. Disable workbench embedded SDK in release and verify package linkage with a release test.
- Local broker binds only to private loopback or OS IPC, never 0.0.0.0 by default. Pairing is explicit per workbench/runner, short-lived scoped token, origin and session binding, authenticated encryption for remote; reject unsolicited localhost requests, CSRF/DNS rebinding and unauthorized browser origins. No unauthenticated WebSocket or permissive CORS. Secure browser local transport spike must account for secure context, certificate trust and platform restrictions, not disable browser security. Remote adapter only when explicitly configured; no unsolicited infrastructure deployment.
- Preview frames, AX trees, source paths, events and fixtures can contain secrets. Data stays local by default; explicit user approval for remote execution/upload/export, storage deletion controls, no telemetry by default. Review build log redaction and safe path display, max message/file/frame sizes.
- Real input scoped only to owning story surface, not OS-wide control. Execution always visible and stoppable. Cancellation revokes session token, terminates own process tree, releases handles, removes owned scratch only. No cleanup of other agents' projects or target binaries.
- Renderer adapters are extensible code, not automatically trusted plugins. Pin supported version/checksum, allowlist and confirm new adapter installs; validate capabilities and version negotiation. Unknown schemas/messages rejected fail-closed.
- Screenshot baselines may be source-controlled only with explicit project choice. Accepted baseline diff requires informed human decision; do not publish or push files automatically.
- Threat model and tests: malicious manifest traversal, build command injection, environment credential leak, cross-session routing, wrong generation, client origin spoof, replay, huge payload, path escape, sandbox/release isolation, resource exhaustion, remote preview without consent. Add explicit negative tests before enabling integration.

## The broker so far

`apps/host_broker` is a Dart library without dependencies and without a program around it. It holds the first of the rules above:

- **Planning runs nothing.** A plan names the real folder, the real project folder, the adapter and its version, each program with the place its name leads to, and the arguments. That is what the user gets to see.
- **An approval is for one plan.** Another folder, project or adapter needs its own. If a program, a required tool, an argument or the version is no longer what was approved, the start is refused as changed and waits for a new look. Folders are compared by their real path, so a link that leads elsewhere is another folder.
- **The folder does not choose what runs.** Adapters come with the broker. A project that leaves the folder is refused, also through a link, and programs inside the folder are never used, whatever `PATH` says.
- **Missing tools are named** before anything starts. Nothing is installed.
- **The adapter gets little**: the project path as its last argument, `PATH`, and an empty folder of its own as working, home and temporary folder. No other variable of the broker reaches it.
- **Stopping** asks the adapter and everything it started to end, kills what is left after two seconds and removes that folder. It works by process group, so nothing the broker did not start is touched.

```bash
cd apps/host_broker
dart run test/broker_test.dart
```

The tests start real processes, with a shell script as the adapter; they say nothing about rendering. They ran on Linux only.

Not covered:

- This is no sandbox. An approved adapter runs with the rights of the user.
- An approval does not cover what the project's files say, and ends with the broker. Where approvals are stored and how one is withdrawn is open.
- A process that leaves its group on purpose is not followed, and adapters outlive a broker that crashes.
- A program changed in place, at the same path, is not noticed.
