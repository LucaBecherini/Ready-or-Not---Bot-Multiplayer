---
id: DOC-ops-release-and-test
title: Release and in-game testing
version: 0.1.0
updated: 2026-11-29
reviewed: 2026-11-29
status: draft
related: [RISK-002, DOC-ops-index]
---

# Release and in-game testing

The workflow is in [.github/workflows/ci.yml](../../.github/workflows/ci.yml).
The version is derived from a stable Git tag. Development uses only `main`;
there is no `develop` branch.

## CI release

| Event | Effect |
| ----- | ------ |
| Push to `main` without a stable tag on the commit | Checks, automatic patch tag, package and release; starts at `v1.0.0` if no stable tags exist |
| Push to `main` with one stable tag on the commit | Checks, reuse that tag, package and release |
| Push to `main` with multiple stable tags on the commit | The highest version wins (for example `v1.1.0` over `v0.5.0`) |
| Pull request or manual run | Checks only; no package or release |
| Push of a `vX.Y.Z` tag | Checks, `RoN-Bot-Multiplayer-X.Y.Z.zip`, matching workflow artifact and release for that tag |
| Push of another `v*` tag | Version validation fails; no package or release |

For a normal patch release, push to `main`: after checks pass, CI increments
only Z in `vX.Y.Z`, creates the tag on the pushed commit and builds the release
in the same run. Example: `v1.0.0` becomes `v1.0.1`. The first release uses
`v1.0.0` when no stable tags exist.

For an explicit version (for example, a major or minor release), create the tag
on the intended commit, then push it:

```bash
git tag v1.0.0
git push origin main v1.0.0
```

An explicit tag push supplies the version through `GITHUB_REF_NAME`; CI strips
the leading `v`, so `v1.0.0` produces `RoN-Bot-Multiplayer-1.0.0.zip`.
Automatic bumps use the highest stable `vX.Y.Z` tag, ignoring prerelease and
unrelated tags. A rerun reuses the commit's existing tag without another bump.
When a commit carries several stable tags, the highest version (compared as
versions, so `v1.10.0` beats `v1.9.0`) is the one released, for branch and tag
pushes alike. Lower tags on the same commit are ignored.

Branch and tag release runs share a concurrency group to prevent overlapping
version selection. Tags are pushed without force, only after checks pass.
The version job has `contents: write`; package and check jobs remain read-only.
Tags created with `GITHUB_TOKEN` do not trigger another workflow, so the same run
continues through packaging and publication. When both a branch and manual tag
push run, they reuse the same tag and update the same release.

Sources use the `0.0.0-dev` placeholder: CI replaces it in the ZIP (`main.lua`
header and `loaded` line, and README), leaving repository files unchanged.

## Local package (without CI)

From the repository root in PowerShell:
`Compress-Archive -Path RoN-Bot-Multiplayer-package\* -DestinationPath dist\RoN-Bot-Multiplayer-<version>.zip`.
The version remains `0.0.0-dev` in this case.

## Local installation

With the game closed, copy `RoN-Bot-Multiplayer-package\RoN-Bot-Multiplayer` into
`<game>\ReadyOrNot\Binaries\Win64\ue4ss\Mods\`. Full steps are in the
[package README](../../RoN-Bot-Multiplayer-package/README.md).
Copy the files **before** starting the game: UE4SS loads the script at startup.

## In-game test

Requires a two-player co-op match with the mod installed on both PCs.
Look for these lines in `UE4SS.log` (prefix `[RoNBotMultiplayer]`):

| Step | Expected | Log line |
| ---- | -------- | -------- |
| Game startup | Mod loaded | `v... loaded.` |
| Lobby, locker, dropdown | 5 entries instead of 1 | `dropdown: player list (1 entries) replaced by squad list (5 entries) ok=true` |
| Mission start (host) | 4 bots | `humans=N bots=4` |
| After about 6 seconds (host) | Bot weapons | `officer 1 ...: primary=...` or `fallback loadout ... applied` |
| Guest issues an order | Sent | `sent: !rbm menucmd ...` (guest log) |
| Host receives the order | Executed | `EXEC ... ok=true` |
| Guest presses F6 | Element cycles, menu frame tinted | `guest element -> RED` (guest log), then `menucmd <n> 1` |
| Guest presses Z | Squad falls in | `sent: !rbm menucmd 2 <element>` (guest), `EXEC fallin` (host) |
| Guest changes map with the mod | No crash | No `EXCEPTION_ACCESS_VIOLATION` after the transition |
| Single player | No mod lines except `loaded` | None |

### Command-menu diagnostics

`DIAGNOSTICS = true` in `main.lua` adds read-only `diag:` lines (multiplayer
only): role, command-widget class members and widget tree, `ActiveTeamType`
changes, `ActiveCommandPage` contents, and calls to element/page-related
widget functions. Findings so far (guest log, 2026-12-01): the guest's command
widget exists but no key (wheel, Z) ever reaches `OnInputKey`; it keeps
`bOverrideActiveTeamType = true` with element 5. Polling the wheel axis from
Lua crashed the game on a map change and is not used. Compare the host log with the guest log. It polls game
objects every second and the two game crashes of 2026-12-09/10 (access violations
inside UE4SS) happened while it ran: keep it `false` and enable it only for a short
investigation. `make ci-check` fails when it is `true`.

### Crash triage

`UE4SS.log` carries `crumb: <step>` lines (`BREADCRUMBS`): the last one is the last
game-thread task entered before a crash. The crash folder is
`%LOCALAPPDATA%\ReadyOrNot\Saved\Crashes\<id>` (`CrashContext.runtime-xml`). If the game
crashes again, turn off one feature at a time (`GRENADE_REPLICATION`, `GUEST_ELEMENT_TINT`,
`FALLBACK_LOADOUT`, `AUTO_DEPLOY_SHIELD`) to isolate it.

After a game update, repeat the entire table
([RISK-002](../governance/RISK-002.md)).
