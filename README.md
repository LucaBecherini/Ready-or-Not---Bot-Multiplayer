# RoNBotMultiplayer

UE4SS (Lua) mod for *Ready or Not* that brings the four single-player AI SWAT
officers into co-op, with commands available to every player. It does nothing in
single player.

The end-user guide (manual installation and removal) is in
[RoN-Bot-Multiplayer-package/README.md](RoN-Bot-Multiplayer-package/README.md).
This file describes the project for developers.

## System Context

| Field | Value |
| ----- | ----- |
| Domain | Modding *Ready or Not* (VOID Interactive), Steam version 1.5.3, Unreal Engine 5.3 |
| Purpose | AI SWAT officers in co-op, commanded by host and guests, using equipment and appearance selected in the locker as in single player |
| Stack | Lua 5.4 running in [UE4SS](https://github.com/UE4SS-RE/RE-UE4SS) 4.0.0 (experimental), loaded through `dwmapi.dll` |
| Components | One script, [main.lua](RoN-Bot-Multiplayer-package/RoN-Bot-Multiplayer/Scripts/main.lua); see [C4-001](docs/architecture/C4-001.md) |
| Integrations | Internal game classes and functions (`CoopGM`, `SWATManager`, `W_Loadout_UnitSelect`); the game's chat channel carries guest commands |
| Data | No persistence of its own: uses loadouts saved in the game profile; state exists only in Lua memory |
| Constraints | Multiplayer only; mod required on every player's PC; game version 1.5.3 |
| Stakeholders | Project maintainer; authors of the mods this project derives from (see [RISK-001](docs/governance/RISK-001.md)) |
| Build and verification | No compilation: copy the folder into the game. CI checks Lua syntax and builds the ZIP with the tag version; procedures and tests are in [release-and-test](docs/operations/release-and-test.md) |

Architectural context for agents: [.context/README.md](.context/README.md).
All project documentation, code comments and commit messages are written in English.

## Repository structure

| Path | Contents |
| ---- | -------- |
| [RoN-Bot-Multiplayer-package/](RoN-Bot-Multiplayer-package/) | Release package: mod, UE4SS, user guide and license |
| [docs/](docs/README.md) | Decisions, architecture, contracts, operations, security and governance |
| [.context/](.context/README.md) | Durable knowledge base for agents |
| `_reference/` | Third-party reference sources; excluded from version control |
| `dist/` | Generated ZIP archives; excluded from version control |

## Status

Active work and next steps: [PROGRESSION.md](PROGRESSION.md).
History of user-visible changes: [CHANGELOG.md](CHANGELOG.md).
