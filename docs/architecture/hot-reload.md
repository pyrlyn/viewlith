# Compiler lifecycle, live editing and hot reload

## Three separate promises

1. **Live arguments** (mandatory for every supported engine): send typed change to active story; update native framework state, re-render; preserve unrelated state. Reset returns declared defaults. Test one changed arg, read-only rejected, invalid value rejected, async action emits event.
2. **True runtime hot reload** (capability, not universal): supported framework update keeps process and allowed state. Detect incompatible changes, show fallback explicitly. Flutter debug hot reload, .NET supported Hot Reload, JS HMR, compatible Compose Hot Reload are candidates. Verify exact versions and supported edits; no arbitrary code injection or private APIs.
3. **Incremental rebuild and host restart** (mandatory practical fallback): compile just affected target using its own toolchain, launch a new native host using exact generation, restore declared/serializable state, retain previous last-good preview while compiling. Mark as rebuild/restart and display duration; state cannot always be fully preserved. Swift/AppKit/Native/C++ start here. If compilation fails, do not terminate the last working host until policy requires, display actual diagnostics.

## Build pipeline

Metadata -> safe discovery -> scoped trust -> adapter target plan -> toolchain validation -> dependency resolution (approved) -> compile -> build diagnostic normalization -> artifact/provenance -> start host -> story catalog revision -> preview. Watch changed workspace files only after trust. Ignore owned cache/build/output and external symlinks; debounce rapid edits (initial target 150–300ms, tune via measurement), deduplicate and map to affected targets; cancel obsolete queued work, let compiler cancel safely; avoid simultaneous compiler writes to same build output.

Each build has generation *g*, workspace/target IDs, exact toolchain and adapter version, build inputs, artifact identity and timestamps. Publish ready only after host responds with expected generation, story and schema. Never accept older build completion, old frames, or a stale event as current. Accept new catalog transactionally: preserve IDs where unchanged, flag removed stories and changed schemas; invalid previously saved args reset or present warning. Rebuild only the target affected, not every engine. Keep independent preview host sessions so failure in one does not break the others.

## Algorithms and state

- `classifyChange`: prop only -> no compile; asset/config/source -> adapter decides true hot reload, incremental build/restart, full rebuild or unsupported.
- On reload, capture serializable args, declared sandbox fixture state, viewport/theme/locale and story selection. Avoid serializing native handles, sensitive data, arbitrary process memory or secrets.
- On state restore, validate against new schema; report fields restored/reset/unsupported. Never replay side-effecting actions automatically. User can choose clean restart.
- On failure, stale indicator + compiler diagnostics with clickable relative location, last good generation and explicit Retry. No infinite retry loop.
- Debug-only lifecycle: host is separate from installed/production apps, permissions no broader than necessary. Kill process tree on session close and clean only owned scratch. Preserve caches by policy/reuse and cite lock file for reproducibility.

## Acceptance measurements

Record cold install/build/first-frame versus warm start, args-to-frame p50/p95, file edit to native frame (true reload vs restart separate), memory/CPU of workbench, broker and host. Pin hardware/OS, toolchain, fixture/source revision and trial count. Include failed/aborted trials; no invented timings. Initial goals: reliably live property edits without compile; one incremental change recovery in each enabled engine; no stale frames or data loss, honest reload classification. Performance thresholds set after baseline; regression requires recorded investigation instead of silently sacrificing correctness.
