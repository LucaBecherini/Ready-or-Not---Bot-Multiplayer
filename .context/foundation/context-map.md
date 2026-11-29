---
id: DOC-context-context-map
title: Context map
version: 0.1.0
updated: 2026-11-29
reviewed: 2026-11-29
status: draft
related: [DOC-context-index]
---

# Context map

## Foundation reading order

1. [vision.md](vision.md)
2. [principles.md](principles.md)
3. [glossary.md](glossary.md)
4. [invariants.md](invariants.md)
5. [conventions.md](conventions.md)
6. This map.

## What to read for each task

| Task | Load | Purpose | Canonical sources |
| ---- | ---- | ------- | ----------------- |
| Architecture, components, dependencies | [C4-001](../../docs/architecture/C4-001.md) | Components and actors | [main.lua](../../RoN-Bot-Multiplayer-package/RoN-Bot-Multiplayer/Scripts/main.lua) |
| Existing decisions | [decisions](../../docs/decisions/README.md) | Reasons behind the design | Decision index |
| Guest commands, protocol | [chat-protocol](../../docs/api/chat-protocol.md), [SEQ-001](../../docs/api/SEQ-001.md) | Message format and flow | `HOST: EXECUTING CLIENT COMMANDS` and `CLIENT: SENDING COMMANDS` sections of `main.lua` |
| Locker and member dropdown | [main.lua](../../RoN-Bot-Multiplayer-package/RoN-Bot-Multiplayer/Scripts/main.lua) | How the member list is replaced | `NATIVE MEMBER DROPDOWN` section |
| Releases, versions, in-game tests | [release-and-test](../../docs/operations/release-and-test.md) | Procedure, tags and log checks | [ci.yml](../../.github/workflows/ci.yml), [package README](../../RoN-Bot-Multiplayer-package/README.md) |
| Security | [security](../../docs/security/README.md) | Trust model and limitations | Invariants 2 and 3 |
| Quality and robustness | [NFR-001](../../docs/architecture/NFR-001.md) | Non-functional requirements | Invariants 4, 5 and 7 |
| Risks and licenses | [governance](../../docs/governance/README.md) | Open risks and playbook | [RISK-001](../../docs/governance/RISK-001.md), [RISK-002](../../docs/governance/RISK-002.md) |
