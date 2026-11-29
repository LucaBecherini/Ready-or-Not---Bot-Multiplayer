---
id: DOC-context-principles
title: Architectural principles
version: 0.1.0
updated: 2026-11-29
reviewed: 2026-11-29
status: draft
related: []
---

# Architectural principles

Canonical source for this project. The global P-01...P-08 defaults apply, with
precedence P-05 > P-02 > P-03 > others. A decision that contradicts them requires
a `proposed` ADR first
([decisions](../../docs/decisions/README.md)).

| Principle | Project interpretation |
| --------- | ---------------------- |
| P-01 API-first | The guest-host chat protocol is a contract: [chat-protocol](../../docs/api/chat-protocol.md) |
| P-02 Fail fast | Errors are not hidden: native calls are protected and report outcomes in the log (`EXEC ... ok=false`) rather than ignoring them |
| P-03 Stateless | No persistence of its own; only map-scoped memory caches, cleared on map changes |
| P-04 Observability | `[RoNBotMultiplayer]` lines in `UE4SS.log` for spawning, loadouts and commands sent and executed |
| P-05 Security by default | Inactive by default: the mod acts only in multiplayer; the host accepts only known element values (1, 2, 5) |
| P-06 Immutable infrastructure | Not applicable to a mod package; releases are versioned archives |
| P-07 Evolutionary architecture | Automatic controls are tracked in [PROGRESSION.md](../../PROGRESSION.md) |
| P-08 Docs as code | Documentation lives in the repository and is updated with every technical change |

## Project exceptions

- No ratified exceptions.
