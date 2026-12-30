# Repository instructions

Before changes, read the current
[Pyrlyn organization policy](https://github.com/pyrlyn/.github/blob/main/docs/Home.md),
including the Markdown filename rule. Apply only
[engineering profiles](https://github.com/pyrlyn/.github/blob/main/docs/profiles/index.md)
relevant to this repository.

Follow more-specific project and nested agent instructions without silently waiving
mandatory organization safety or owner-approval rules. If applicable instructions conflict
or the canonical policy is unavailable for a policy-sensitive change, ask the maintainer.

This repository currently contains an architecture and implementation plan only. Do not infer that the planned modules or engines already exist.

- Read README.md and the relevant design pages before implementation. Implement one milestone at a time, with a small reproducible fixture and independent tests.
- The Flutter workbench is intentionally identical across desktop/Web, except native window chrome. Do not render stand-in native controls as a substitute for the target UI. Do not add engine-specific logic to the shell.
- Use public, supported framework/compiler APIs. Record engine/version/platform capabilities and distinguish true in-process hot reload, rebuild/restart with state replay, and unsupported change. Never label a restart a true hot reload.
- Open Folder may discover files safely, but must not execute arbitrary project code or build commands before scoped workspace trust. Preserve the source folder; generated bootstrap/build/cache files live in an isolated Viewlith-owned work area unless the user approves a project change.
- Changes must update affected architecture and acceptance documentation in the same PR. Keep the linked Markdown vault current, and check internal links.
- Actual native rendering and input/visual acceptance must run on the corresponding OS, with synthetic fixture projects; Web remote/paired sessions must be tested separately. Do not substitute mocked controls for native acceptance or silently skip missing prerequisites.
- The owner has approved public source availability under PolyForm Noncommercial 1.0.0. Preserve the license and commercial licensing notice; do not add GPL or promise commercial rights. No release, live deployment, paid CI, signing credentials, or further permission expansion without separate approval. Do not change another workspace or user's installed tooling.
- Follow ordinary reviewed PR workflow; no force-push, direct main changes after the architecture bootstrap, or test bypass.
