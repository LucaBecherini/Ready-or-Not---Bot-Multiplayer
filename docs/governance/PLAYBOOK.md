---
id: DOC-governance-playbook
title: Operational playbook
version: 0.1.0
updated: 2026-11-29
reviewed: 2026-11-29
status: draft
related: [C4-001, SEQ-001, DOC-governance-index]
---

# Operational playbook

Reusable operational knowledge. Examples are illustrative: they are not project
history or verified procedures unless stated otherwise.

## ADR (illustrative example, `proposed`)

Case: add a version field to `!rbm` messages
([chat-protocol](../api/chat-protocol.md)).

```markdown
# ADR-NNN: version field in the chat protocol

Status: proposed

## Context

Host and guests using different mod versions may not understand each other.

## Decision

Change the prefix to `!rbm1`; the host rejects unknown versions and logs them.

## Alternatives

No field (current behavior); version check on the first message.

## Consequences

Incompatible contract change: every player must update the mod.
```

This is not an adopted decision: it remains `proposed` until the user ratifies it.

## Autonomy, ADR and STOP

| Case | Classification |
| ---- | -------------- |
| Correct a comment or user-guide text to match the code | Autonomous |
| Refactor `main.lua` internally without changing behavior or the protocol | Autonomous |
| Change the `!rbm` message format | `proposed` ADR (distributed contract) |
| Extend the mod to single player | `proposed` ADR |
| Add a hook on a game function | Grey area: `proposed` ADR if match behavior changes |
| Publish derived code without the author's permission | STOP: [RISK-001](RISK-001.md) |
| Access game online services or production systems | STOP |

## C4 and SEQ

Canonical views: [C4-001](../architecture/C4-001.md) and
[SEQ-001](../api/SEQ-001.md). Do not duplicate them.
Template for a new flow:

```mermaid
sequenceDiagram
  participant CommandExecutor
  participant ReadyOrNotGame
  CommandExecutor->>ReadyOrNotGame: native call
  ReadyOrNotGame-->>CommandExecutor: outcome in log
```

Participants must match C4-001 components and appear in the sequence's
participant mapping.

## CHANGELOG (examples, not actual history)

```markdown
### Added

- Guests can select the element with the command menu's mouse wheel.

### Changed

- The locker dropdown also lists bots for Customization.

### Fixed

- Orders targeting a double door now use the correct leaf.

### Security

- The host rejects `!rbm` messages containing values outside the allowlist.
```

Add an entry only for user-visible changes; actual history belongs in
[CHANGELOG](../../CHANGELOG.md).

## Progression

Structure for [PROGRESSION.md](../../PROGRESSION.md): milestone checkboxes,
technical debt, roadmap and governance actions with references and targets.
Completed-work details belong in CHANGELOG rather than PROGRESSION.

## Lua code comments (examples)

```lua
-- Why: FindAllOf finds nothing inside native hooks, and writes have crashed the
-- host. The hook enqueues work; a loop executes it on a clean stack.
menuQueue[#menuQueue + 1] = ctype

-- What: element must be 1 (Red), 2 (Blue) or 5 (all); other values crash the game.
if not TEAM_NAMES[team] then team = 5 end
```
