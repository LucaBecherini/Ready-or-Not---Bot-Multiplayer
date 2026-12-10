---
id: DOC-context-conventions
title: Conventions
version: 0.1.0
updated: 2026-11-29
reviewed: 2026-11-29
status: draft
related: [DOC-ops-release-and-test]
---

# Conventions

## Language

- All repository documentation, code comments, docblocks and commit messages:
  English, including internal context, governance records and examples.
- Log messages: English, with the `[RoNBotMultiplayer]` prefix.
- Preserve third-party material and licenses, code identifiers and protocol tokens.
- This project language rule follows the user's explicit instruction on
  2026-11-29 to make the entire public repository English.

## Lua code

- Every native call that can fail is wrapped in `pcall`; logging never throws.
- Hooks on game functions enqueue work and return: a loop (`LoopAsync`) performs
  the work through `ExecuteInGameThread`. Writes and searches inside native hooks
  have caused crashes.
- Heavy operations (actor creation and `FindAllOf` searches) are staggered or
  limited to once per map.
- Every new feature must be guarded by `IsMultiplayerSession`.
- Values discovered through trial and error (command numbers, scan methods)
  carry a comment stating that origin.

## Versions

SemVer with `main` as the only development branch; no `develop` branch or dev tags.
After checks pass, a push to `main` reuses the commit's stable `vX.Y.Z` tag or
increments the patch of the highest stable version (for example, `v1.2.3` becomes
`v1.2.4`). With no stable tags, the initial version is `v1.0.0`.
A tag push uses its tag. When a commit carries several stable tags (branch or tag
push), the highest version wins. CI never overwrites tags; retries reuse the existing tag.
Pull requests and manual runs perform checks only. Every release creates
`RoN-Bot-Multiplayer-X.Y.Z.zip` and a matching workflow artifact from the resolved
tag. Branch and tag release runs share a concurrency group.
Sources use the `0.0.0-dev` placeholder (`main.lua` header and `loaded` log line,
and the user guide's verification step): CI replaces it in the ZIP.

## Actual commands

| Task | Command |
| ---- | ------- |
| Create the ZIP | CI ([ci.yml](../../.github/workflows/ci.yml)); locally `Compress-Archive -Path RoN-Bot-Multiplayer-package\* -DestinationPath dist\RoN-Bot-Multiplayer-<version>.zip` |
| Install locally | Copy `RoN-Bot-Multiplayer-package\RoN-Bot-Multiplayer` into `<game>\ReadyOrNot\Binaries\Win64\ue4ss\Mods\` with the game closed |
| Verify | In-game test and log lines; see [release-and-test](../../docs/operations/release-and-test.md) |

## Automated checks

The [Makefile](../../Makefile) is the single entry point, shared by CI and local runs:
`make ci-check` (Lua syntax with `luac5.4 -p`, required package files and version
placeholders via [check-package.sh](../../scripts/check-package.sh), and a failure when
`DIAGNOSTICS = true`) is what [ci.yml](../../.github/workflows/ci.yml) runs; `make check`
adds a whitespace check. Recipes are POSIX sh: on Windows use Git Bash.
No documentation lint scripts or tests exist: the repository has no established
runtime for them (Lua runs in UE4SS; no installed Lua interpreter or
`package.json`). The `staleness`, `links`, `headers`, `adr-fields`,
`taxonomy`, `seq-orphans` and `markdownlint` checks are not implemented.
Open action in [PROGRESSION.md](../../PROGRESSION.md).

## Contracts

The chat protocol is described in [chat-protocol](../../docs/api/chat-protocol.md).
It has no version field: incompatible changes require every player to update
the mod.
