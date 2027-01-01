---
title: P0 contract decisions
tags:
  - viewlith
  - adr
---

# P0 contract decisions

Short decisions for phase P0 of the [roadmap](../roadmap.md). Each one says where it comes from:

- **Settled**: the approved architecture already says it. It is repeated here in one place.
- **Proposed**: chosen here so that P1 can start; it holds until the owner or a spike says otherwise.

A decision is changed by a pull request that edits this note and the design page it points to.

| Contract | Decision | State | Where |
|---|---|---|---|
| Broker language | Dart on the Dart VM, one standalone program | Settled | [modules](../architecture/modules.md) |
| Wire schema | JSON messages, one canonical JSON Schema per protocol version | Settled, details proposed | [protocol](../architecture/protocol.md) |
| Preview media | PNG of the story surface for the first proof, input as separate messages | Settled | [preview](../architecture/preview.md) |
| Capabilities | Each side says what it supports; absent means unsupported | Settled, details proposed | [protocol](../architecture/protocol.md) |
| Generated wrappers | In a work area the broker owns, never in the source folder | Settled | [integration](../architecture/workspace-and-integration.md) |
| Consent | Per workspace and target, before the first build | Settled | [security](../architecture/security.md) |
| Build cache | Keyed by toolchain, adapter, target, options, sources and environment | Settled | [renderers](../architecture/renderers.md) |
| Renderer states | The state list of the renderer page, a new generation per build or reload | Settled | [renderers](../architecture/renderers.md) |
| Flutter version | 3.50.4 with Dart 3.14.4 | Proposed | below |
| Hosts of the first spikes | macOS on Apple Silicon for SwiftUI, any desktop browser for the DOM | Settled | [roadmap](../roadmap.md) |

## Broker language

Dart, because the broker then shares the domain and protocol packages with the workbench and there
is one implementation of the rules to test. It costs nothing in the adapters: they talk to the
broker over the wire schema and stay in the language of their framework.

To look at again if a spike shows that the Dart VM cannot stop a whole process tree on one of the
desktop systems. That part may then become a small native helper; the broker stays.

On Linux it can: a detached start gives the adapter a process group, and the broker signals the
group. The same code is meant for macOS but has not run there. Windows has no such groups, so the
broker refuses to start anything there until that is solved.

## Wire schema

- JSON Schema draft 2020-12 in `schemas/`; the first messages are
  [written down](../architecture/protocol.md#the-schema-so-far).
- An object names every field it allows. A field the schema does not know refuses the message, and
  so does a missing required one: nothing is applied in part. This is for messages a side acts on.
- New optional fields need a new minor version. Both sides use the highest version they share, so a
  side never receives a field it has not agreed to.
- Images do not travel inside JSON. A frame message names the frame, and its bytes follow on their own.

The DOM fixture in `fixtures/dom/button` already works by these rules on a small scale: version,
session and generation are checked before the content.

## Preview media

A native host sends PNG frames and receives pointer and key messages. A DOM story is the exception:
it is shown live in an iframe, so the browser delivers the input and there is no frame to send.

PNG is for correctness, not speed: it is lossless, so a baseline compares exactly. Anything faster
waits for a measurement, as the [preview page](../architecture/preview.md) says.

## Capabilities

A capability is a name with a yes, or with limits such as a largest frame. It is stated for one
engine version on one host. What is not stated is unsupported and is shown as such; the workbench
never offers a stand-in. Input has separate entries for pointer, keyboard and text composition,
because the Web already differs there (see [Web limits](../architecture/web-limits.md)).

## Flutter version

3.50.4 (Dart 3.14.4), the newest stable release on 2027-01-01 by the
[official release list](https://docs.flutter.dev/install/archive). One stable release covers macOS,
Windows, Linux and Web, and no code exists yet that would hold an older one. It is pinned exactly
when the first package is added, and raised in a pull request of its own.

The broker library has no Flutter in it. It asks for Dart 3.14.4 or a newer 3.x, the version its tests
ran on; the exact pin waits for question 2 below.

Not verified here: that the release builds the empty shell on all four targets. P1 starts with that.

## Questions for the owner

These are product choices. Nothing in the repository assumes an answer.

1. **Oldest systems.** Which macOS, Windows and Linux versions must the workbench run on? This also
   decides which SwiftUI the first engine may use.
2. **Flutter pin.** Is the proposed version fine, or must it match another product?
3. **UILens and Figma.** May the implementer look at UILens Swift and the Figma concepts? The
   roadmap asks for an explicit yes.
4. **Web pairing.** Must the hosted Web workbench reach a broker on the same computer in the first
   version, or is the desktop workbench enough? [Web limits](../architecture/web-limits.md) says
   what that costs.
5. **Browsers.** Which browsers must the Web workbench support?
