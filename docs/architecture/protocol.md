# Proposed versioned protocol and schema

Language-neutral, independent of Flutter. Use JSON over authenticated framed stdio/local IPC for local broker and renderer where practical, WebSocket with a secure pairing model for Web/remote clients. Keep protocol envelope metadata on control channel, images/binary separately. Start with one protocol version and generated JSON Schema conformance fixtures before considering Protobuf/another encoding. Avoid stringly typed property mutations.

## Identity and envelope

Every request/response/event includes protocol major/minor, type, correlation ID for requests and responses, sessionId, engineId, hostId, workspaceId and buildGeneration where relevant. Renderer emits monotonically increasing event sequence number and generation. FrameId and inputId match acknowledgments. Commands requiring active story include storyId and expected argumentRevision; stale generations are rejected, not applied to newest host. Responses carry structured error code, user-fixable diagnostic and retryability, not raw secrets/path dumps.

Example (illustrative, not implemented):

```json
{"v":"1.0","type":"story.setArgs","id":"req-42","sessionId":"s1","engineId":"swiftui","hostId":"h1","generation":7,"storyId":"buttons.primary","expectedRevision":3,"patch":[{"path":"enabled","type":"boolean","value":false}]}
```

Success returns revision 4, accepted values and frame scheduling acknowledgment. Event later indicates rendered frame from generation 7/revision 4. Failure returns expected revision and safe diagnostic, no partial application; if adapter cannot apply atomically, declare recovery and full rebuild.

## Typed records

`Workspace` root scope, targets, trust state, source revision.
`Target` adapter/version, framework/SDK, build graph, supported host, launch contract.
`StoryDescriptor` stable ID, component ID, labels/tags, optional source location, factory ID, supported viewport/environment, parameter schema, fixture/action declarations.
`ArgumentSchema` name, type, default, required, readonly, nullable, enum domain, bounded numeric range/step, color format, string length, allowed fixture refs and optional nested object/array fields. Explicit validators and limits. No arbitrary eval; unsafe values rejected before host.
`Environment` logical viewport, scale/device pixel ratio, theme, locale, text scale, layout direction, fixed clock/seed when supported, app-data fixture selection.
`FrameDescriptor` generation/revision/frameId, surface ID, logical dimensions, pixel dimensions, scale, pixel/color format, damage or full frame, timestamp.
`InputEvent` pointer coords/buttons/pressure (capability), keyboard semantic/code/modifiers, text/IME composition, scroll delta, focus, eventId, generation/frameId.
`Diagnostic` stage, severity, code, safe relative source location, message, recovery action. Redact paths/secrets in remote mode.
`TestRun` target/story/state, environment, assertion list, input sequence, generation, baseline identity, capture artifact, diff metrics and status.

## Command groups

- `hello / capabilities` version negotiation, max sizes, supported transport, reload/input/AX/capture/test features, role, host OS, SDK and engine versions, authentication and consent state.
- `workspace.probe / trust / catalog.get / catalog.changed`
- `build.plan / build.start / build.cancel / build.progress / build.diagnostic / build.result`
- `session.open / heartbeat / close / stopped`
- `story.open / setArgs / resetArgs / setEnvironment / state.get / story.ready`
- `preview.subscribe / frame.ready / frame.ack / preview.resize / surface.invalidate`
- `input.dispatch / input.ack / focus / ax.tree / ax.action`
- `reload.classify / reload.start / reload.result / state.snapshot / state.restore`
- `test.plan / test.run / test.cancel / test.result / baseline.compare / baseline.accept`

## Compatibility and backpressure

Negotiate highest common major/minor; unsupported required capability is a structured unavailable result (no simulated substitute). Optional fields are additive; breaking semantics require new major adapter version. Unknown required message errors explicitly. No conflicting commands on same session; serialize story operations, coalesce argument updates, keep event and build generation monotonic. Cap pending requests, frame sizes, diagnostic sizes, catalogs and queues. Prioritize control/input over frame delivery; drop obsolete frames, never drop critical acknowledgments or coalesced terminal errors. Bound request timeouts and cancel on session termination.

Document exact schema examples and versioned fixtures for happy path, unsupported operations, repeated packets, malformed messages, canceled builds, late old frames, disconnect/reconnect and stale revisions. Use one canonical schema artifact across Dart/Swift/C#/Kotlin/JS adapters. Keep engine SDK small; a third-party adapter must pass conformance and trust review.

## The schema so far

[1.0.schema.json](../../schemas/protocol/1.0.schema.json) is the source of truth for the messages that exist. [1.0.fixtures.json](../../schemas/protocol/1.0.fixtures.json) holds messages every adapter must accept and messages it must refuse, with the place and the rule that refuses them. No program reads them yet.

```bash
python3 -m pip install -r schemas/protocol/requirements.txt
python3 -m unittest schemas/protocol/conformance_test.py
```

| Message | Kind | For |
|---|---|---|
| `capabilities` | event | what one engine version supports on one host; a name that is absent is unsupported, and there is no way to write "no" |
| `story.setArgs` | request | changes arguments against an expected revision, all or none |
| `story.setArgs.result` | response | the new revision and the accepted values |
| `frame.ready` | event | describes a frame; the bytes follow on their own |
| `frame.ack` | event | the frame was shown or dropped |
| `error` | response | why a request was refused; with `stale-revision` also the current revision |

Chosen here, and **proposed** until the first adapter speaks it:

- The names `story.setArgs.result` and `error`, the error codes, and the limits: 128 characters for an id, 16,384 for a text value, 2,000 for a diagnostic, 256 changes in one patch.
- The build generation is called `generation`, as in the example above.
- Counters stop at 2^53 - 1. A Web workbench holds every number as a double, and a larger one would change on the way.

Not in the schema, because the design does not settle it yet: `hello` with pairing and consent, the story manifest and argument schema, input events (mouse, keyboard, text composition), the unit of a frame's timestamp, its color format and damage. A schema also cannot say what depends on earlier messages: repeated packets, late frames and the order of sequence numbers belong to the tests of the session client.
