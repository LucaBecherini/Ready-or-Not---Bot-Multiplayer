---
id: DOC-context-vision
title: Vision
version: 0.1.0
updated: 2026-11-29
reviewed: 2026-11-29
status: draft
related: []
---

# Vision

## Purpose

In *Ready or Not*, single player provides four AI SWAT officers; co-op does not,
and only the host can issue orders. RoNBotMultiplayer brings the AI squad into
co-op and lets every player command it, with equipment and appearance selected
in the locker as in single player.

## Users

Groups of friends playing *Ready or Not* co-op on Steam. The maintainer and a
friend are the first users; publication is planned (destination [unknown], see
[PROGRESSION.md](../../PROGRESSION.md)).

## System boundaries

- **Inside:** Lua logic in `ue4ss/Mods/RoN-Bot-Multiplayer`, executed by UE4SS
  inside the game process on every participating PC.
- **Outside:** the game and its files (never modified), UE4SS and other mods.

## Goals

- Four bots in co-op as in single player.
- Guest orders through the native command menu.
- Bot customization through the locker.

## Non-goals

- Changing single-player or PvP behavior.
- Supporting non-Steam editions or other game versions without verification.
- Modifying game files or adding assets.

## Known constraints

- Declared tested versions: game 1.5.3, experimental UE4SS 4.0.0.
- Internal game functions may change with updates
  ([RISK-002](../../docs/governance/RISK-002.md)).
- Some code derives from a third-party mod
  ([RISK-001](../../docs/governance/RISK-001.md)).
