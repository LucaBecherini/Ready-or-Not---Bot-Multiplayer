# Changelog

Format: [Keep a Changelog 1.1.0](https://keepachangelog.com/en/1.1.0/).
Versioning: [SemVer 2.0.0](https://semver.org/spec/v2.0.0.html).
Version `1.0.0` is prepared for the first release; publication is pending.

## [Unreleased]

### Added

- At mission start the host gives the squad the "deploy shield" order when any bot carries a shield (option `AUTO_DEPLOY_SHIELD` in `main.lua`).

- Guests can switch the element (all, Red, Blue) with F6 and call the squad back with Z, because the game does not give guests the mouse-wheel selector or the Z key. Not yet confirmed in a real match.
- A guest's "fall in" order (menu or Z) makes the squad follow that guest instead of the host; the host's own "fall in" (menu or Z) no longer takes the lead back and keeps the current squad leader.
- Option `DIAGNOSTICS` writes extra `diag:` lines about the command menu to `UE4SS.log`.

### Fixed

- Door orders from guests (breach, stack) sent right after another command no longer carry a stale impact point, which left the squad standing at the door without executing.

### Changed

- Diagnostics are off by default and the mod does less background work, to reduce game crashes seen in multiplayer; `UE4SS.log` now has `crumb:` lines showing the last task run, and options `GRENADE_REPLICATION` and `GUEST_ELEMENT_TINT` can turn features off.
- Package sources now use `RoN-Bot-Multiplayer-package/RoN-Bot-Multiplayer`; remove the old `RoNBotMultiplayer` mod folder when upgrading to avoid loading two copies.
- Pushes to `main` automatically increment the stable tag's patch version and publish `RoN-Bot-Multiplayer-X.Y.Z` packages; existing commit tags are reused, and when a commit has several stable tags the highest version is released.

## [1.0.0]

### Added

- Four AI SWAT officers in co-op, spawned by the game's code as in single player.
- Guests can command the bots through the normal command menu.
- The multiplayer locker's member dropdown also lists Alfa, Bravo, Charlie and Delta for Equipment and Customization.
- Bot grenade effects and animations are visible to guests.
- The mission ends correctly when all players are down, and squad leadership transfers automatically.

### Changed

- The mod is active only in multiplayer; single-player behavior remains unchanged.
