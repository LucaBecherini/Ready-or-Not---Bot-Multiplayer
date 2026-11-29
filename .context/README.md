---
id: DOC-context-index
title: Architectural context
version: 0.1.0
updated: 2026-11-29
reviewed: 2026-11-29
status: draft
related: [DOC-context-context-map]
---

# Architectural context

Durable knowledge base for agents working on RoNBotMultiplayer.
Contains summaries and pointers; it does not replace
[decisions](../docs/decisions/README.md),
[contracts](../docs/api/README.md) or the tracker in
[PROGRESSION.md](../PROGRESSION.md).

- **Owner:** project maintainer.
- **Entry point:** [foundation/context-map.md](foundation/context-map.md).
- **Reading order:** `vision.md`, `principles.md`, `glossary.md`,
  `invariants.md`, `conventions.md`, then `context-map.md`.

## Files

| File | Contents |
| ---- | -------- |
| [foundation/vision.md](foundation/vision.md) | Purpose, users, boundaries and non-goals |
| [foundation/principles.md](foundation/principles.md) | Canonical architectural principles |
| [foundation/glossary.md](foundation/glossary.md) | Domain and code terminology |
| [foundation/invariants.md](foundation/invariants.md) | Conditions that must remain true |
| [foundation/conventions.md](foundation/conventions.md) | Conventions and actual commands |
| [foundation/context-map.md](foundation/context-map.md) | What to read for each task |

## Review policy

Uniform 90-day threshold on `reviewed`. Update these files in the same change
that affects architecture, conventions, contracts or operations.
Do not store secrets, chat history or task lists here.
