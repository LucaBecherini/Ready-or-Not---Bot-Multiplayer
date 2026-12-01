---
id: DOC-context-invariants
title: Invariants
version: 0.1.0
updated: 2026-11-29
reviewed: 2026-11-29
status: draft
related: [NFR-001]
---

# Invariants

Conditions identified in
[main.lua](../../RoN-Bot-Multiplayer-package/RoN-Bot-Multiplayer/Scripts/main.lua).
None is covered by automated tests: all are **unenforced by tests**
(see [PROGRESSION.md](../../PROGRESSION.md)).

| # | Invariant | Code evidence |
| - | --------- | ------------- |
| 1 | In single player, the mod does not create bots, alter the locker or replicate grenades | `IsMultiplayerSession`; standalone branch of the `PlayerCharacter` hook |
| 2 | The element passed to native commands is always 1, 2 or 5 | `TEAM_NAMES` table and normalization in `ExecuteClientCommand` |
| 3 | A chat message is an order only when it starts with `!rbm` | `CHAT_PREFIX` in the `Server_SendChatMessage` hook |
| 4 | Native hooks do not write or perform heavy work: they enqueue it | `commandQueue`, `menuQueue` |
| 5 | Fallback-loadout actor creation is staggered (one unit every 250 ms) | `FB_QUEUE` |
| 6 | The mod does not modify game files | No disk writes in the code |
| 7 | World-object caches are cleared on map changes | `ResetWorldCaches` on a new `ReadyOrNotPlayerController` |
| 8 | The dropdown list is replaced only in multiplayer | `SwapToSquadList`, `IsMultiplayerSession` check |
| 9 | Guest keys (F6, Z) act only for a guest in multiplayer; no polling of input state from timers (wheel polling crashed a map change) | `GuestActive()` in the "GUEST INPUT" section |
