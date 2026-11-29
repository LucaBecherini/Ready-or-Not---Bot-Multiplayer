---
id: RISK-001
title: code derived from a third-party mod
version: 0.1.0
updated: 2026-11-29
reviewed: 2026-11-29
status: open
owner: project maintainer
target: before publication (date [unknown])
related: [DOC-governance-index]
---

# RISK-001: code derived from a third-party mod

## Description

Parts of [main.lua](../../RoN-Bot-Multiplayer-package/RoN-Bot-Multiplayer/Scripts/main.lua)
derive from SwatAICoop, cryptaudio's mod published on
[Nexus Mods](https://www.nexusmods.com/readyornot/mods/8232): the command chat
channel, `CommandType` mapping, guest grenade fixes and fallback-loadout logic.
According to a summary that has not been verified directly (Nexus rejected
automated access), the page prohibits modification and redistribution.
The source file has no license or author notice.

## Impact

Publishing the project without permission may violate the author's terms,
leading to removal or disputes.

## Controls

- The original source remains only in `_reference/` (excluded from version control).
- The user guide credits the author with a link.
- Before publication, obtain written permission from the author or rewrite the
  derived portions from scratch.

## Status

`open`. Permission or a rewrite is still pending as of 2026-11-29.
Complete the control before publication; see [PROGRESSION.md](../../PROGRESSION.md).
