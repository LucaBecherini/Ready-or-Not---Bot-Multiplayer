# AGENTS.md

This file supplements the applicable global and ancestor `AGENTS.md`
instructions. Its English-language requirement applies only to this repository;
the global Italian-language defaults remain unchanged for other projects.
It does not relax any inherited rule on autonomy, approval, security or STOP
conditions.

## Context

- All repository documentation, code comments, docblocks and commit messages
  MUST be in English, including `.context/`, `docs/` and examples. This follows
  the user's explicit instruction of 2026-11-29 for the public repository and
  overrides inherited Italian-language defaults for repository content.
- Preserve third-party material, license notices, code identifiers and protocol
  tokens when translating.

- RoNBotMultiplayer: UE4SS Lua mod for Ready or Not (Steam, 1.5.3). See
  [README.md](README.md) for the System Context.
- Read [.context/README.md](.context/README.md) first. Canonical principles:
  [.context/foundation/principles.md](.context/foundation/principles.md).
- Source of truth for behavior:
  [main.lua](RoN-Bot-Multiplayer-package/RoN-Bot-Multiplayer/Scripts/main.lua).
  End-user text: [package README](RoN-Bot-Multiplayer-package/README.md) (English,
  intended for publication).

## Project constraints

- The mod MUST stay inert outside multiplayer. Any new feature MUST be gated by the
  multiplayer check.
- Everything under `_reference/` is third-party material for reading only. Do not
  edit it and do not copy code from it into the package without checking
  [RISK-001](docs/governance/RISK-001.md).
- The game cannot be run by an agent. Never claim an in-game behavior as verified
  unless it appears in a `UE4SS.log` the user provided.
- Hooks run inside native game code: keep them read-only and enqueue work
  (see [conventions](.context/foundation/conventions.md)).

## Commands

| Task | Command |
| ---- | ------- |
| Package a release | CI workflow [ci.yml](.github/workflows/ci.yml) (tag-driven); locally `Compress-Archive -Path RoN-Bot-Multiplayer-package\* -DestinationPath dist\RoN-Bot-Multiplayer-<version>.zip` |
| Install locally | Copy `RoN-Bot-Multiplayer-package\RoN-Bot-Multiplayer` into `<game>\ReadyOrNot\Binaries\Win64\ue4ss\Mods\` with the game closed |
| CI gate | `make ci-check` (Lua 5.4 syntax + package files and placeholders; needs `luac5.4`) |
| Full local gate | `make check` (`ci-check` + whitespace + DIAGNOSTICS reminder); `make help` lists targets; run in Git Bash on Windows |
| Verify | In-game test and `UE4SS.log` lines listed in [release-and-test](docs/operations/release-and-test.md) |

Sources carry the version placeholder `0.0.0-dev`: never hard-code a release version.
Development uses only `main`. After checks, main pushes reuse an existing stable
commit tag or bump the latest patch; with several stable tags on one commit the
highest wins.
CI runs `make ci-check` (Lua syntax, package files and version placeholders); no
documentation lint or automated tests exist yet. `PROGRESSION.md` is intentionally empty.
