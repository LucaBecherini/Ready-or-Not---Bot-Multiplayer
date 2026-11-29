---
id: DOC-context-glossary
title: Glossary
version: 0.1.0
updated: 2026-11-29
reviewed: 2026-11-29
status: draft
related: [C4-001]
---

# Glossary

| Term | Meaning |
| ---- | ------- |
| UE4SS | Framework that loads Lua scripts inside an Unreal Engine game; distributed as `dwmapi.dll` and the `ue4ss` folder |
| Host | Player hosting the match; owns the GameMode and therefore creates and manages bots |
| Guest | Player connected to a host; needs the mod to command bots |
| Bot / officer | AI SWAT character (`SWATCharacter`); four in co-op: Alfa, Bravo, Charlie, Delta |
| Element | Command group: 1 = Red, 2 = Blue, 5 = Gold (all). Other values are invalid |
| `CommandType` | Number of the selected game command-menu entry; mapping in [chat-protocol](../../docs/api/chat-protocol.md) |
| `CoopGM` | GameMode class for co-op missions |
| `SWATManager` | Game object that receives bot orders (`Give...Command`) |
| `SpawnPolice` | Game function that creates the AI squad; reads `a.RonSpawnSwatInIncompatibleMode` |
| Standalone | Session without networking: single player and offline missions. The mod remains inactive |
| Locker | Equipment and customization screen |
| `W_Loadout_UnitSelect` | Locker member-dropdown widget (You, Alfa, ...) |
| `SoloLobby` | Widget flag: true in single player, false in multiplayer |
| Fallback loadout | Manual application of the profile loadout when the game fails to equip a bot |
| `!rbm` | Prefix for chat messages carrying guest orders to the host |
