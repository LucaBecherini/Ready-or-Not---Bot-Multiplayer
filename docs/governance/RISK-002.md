---
id: RISK-002
title: game updates can break the mod
version: 0.1.0
updated: 2026-11-29
reviewed: 2026-11-29
status: open
owner: project maintainer
target: every game update (date [unknown])
related: [NFR-001, DOC-governance-index]
---

# RISK-002: game updates can break the mod

## Description

The mod uses undocumented internal names: classes (`CoopGM`, `SWATManager`),
functions (`SpawnPolice`, `Give...Command`), the `W_Loadout_UnitSelect` widget
and `CommandType` numbers. An update may change them.

## Impact

Missing bots, incorrect commands, an unchanged dropdown or log errors.
Game crashes are possible.

## Controls

- The README declares the tested game version (1.5.3).
- Native calls are protected and report outcomes in the log
  ([NFR-001](../architecture/NFR-001.md)).
- After an update, repeat [release-and-test](../operations/release-and-test.md).

## Status

`open` as of 2026-11-29: the risk persists while the mod depends on internal
names. Compatibility must be rechecked after each update.
Decide whether to mark it `accepted` ([PROGRESSION.md](../../PROGRESSION.md)).
