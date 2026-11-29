---
id: DOC-api-chat-protocol
title: Guest-host chat protocol
version: 0.1.0
updated: 2026-11-29
reviewed: 2026-11-29
status: draft
related: [SEQ-001, C4-001]
---

# Guest-host chat protocol

Contract between `CommandRelay` (guest) and `CommandExecutor` (host). Source:
[main.lua](../../RoN-Bot-Multiplayer-package/RoN-Bot-Multiplayer/Scripts/main.lua),
sections `HOST: EXECUTING CLIENT COMMANDS` and `CLIENT: SENDING COMMANDS`.

**Protocol version:** there is no version field. Host and guests must use the
same mod version.

## Transport

The guest calls `ReadyOrNotPlayerController:Server_SendChatMessage` with
`SenderName = "RBM"`, `bCommand = true`, `bLocal = false`, `TargetTeam = 3`
(no players in that team: guests do not see the line, while the host briefly does).
The host hooks the same function, reads the text and enqueues messages starting
with `!rbm`.

Rate limit: the same verb with the same `CommandType` is sent at most once
every 0.5 seconds.

## Messages

| Message | Fields |
| ------- | ------ |
| `!rbm menucmd <type> <element> [x y z]` | type = `CommandType`; element = 1, 2 or 5; x y z = aim point in cm (omitted for commands without a position) |
| `!rbm doorcmd <type> <element> <doorX> <doorY> <doorZ> <impX> <impY> <impZ> <nx> <ny>` | Position of the door selected by the game, impact point on its face, and face-normal x and y multiplied by 100 |

`element`: 1 = Red, 2 = Blue, 5 = all. The host normalizes other values to 5.

## `CommandType` mapping

Inferred from in-game tests rather than official documentation: it can change
with game updates ([RISK-002](../governance/RISK-002.md)).

| Message | Type | Host action |
| ------- | ---- | ----------- |
| `menucmd` | 1 | Move (`GiveMoveCommand`) |
| `menucmd` | 2 | Fall in |
| `menucmd` | 7 | Cover area |
| `menucmd` | 8 | Hold position |
| `menucmd` | 13 | Drop chemlight |
| `menucmd` | 34 | Search and secure |
| `menucmd` | 104 | Deploy shield |
| `menucmd` | 10, 11, 12, 136 | Deploy flashbang, stinger, CS gas, 9-bang |
| `doorcmd` | 19-22 | Stack (styles 0-3: auto, split, left, right) |
| `doorcmd` | 23, 24, 26 | Pick lock, remove wedge, wedge |
| `doorcmd` | 29, 30 | Open, close |
| `doorcmd` | 31, 32, 33 | Scan: slide, pie, peek |
| `doorcmd` | 25 | Mirror: ignored (host only) |
| `doorcmd` | 37-78, 137-143 | Breach and clear, grouped by method and grenade |

An unmapped type produces `unmapped CommandType=N` or `not wired` in the host log.
