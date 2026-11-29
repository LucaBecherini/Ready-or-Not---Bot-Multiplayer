# Progression

Operational list of open work. Detailed history is in [CHANGELOG.md](CHANGELOG.md).

## Active milestone: first playable version (0.4.0)

- [ ] Two-player co-op test: bots present, guest commands executed, logs from both PCs.
- [ ] Verify in a mission that bots use the weapons and appearance selected in the locker.
- [ ] Verify whether the guest's mouse wheel actually selects the element
      (log: `menucmd <command> <element>`, 5 = all, 1 = Red, 2 = Blue).
- [ ] Verify that the mod leaves single player unchanged.

## Next actions

- If bot appearance is not applied, add customization to the fallback loadout.
- Align the log label "ALPHA" with the game's "ALFA" if needed.

## Technical debt

- No tests or documentation lint: choose a runtime for documentation checks
  (no Lua runtime installed; no `package.json`). See
  [conventions](.context/foundation/conventions.md).
- The chat protocol has no version field: different mod versions on host and
  guests may not understand each other ([chat-protocol](docs/api/chat-protocol.md)).
- Grenade fixes, chat transport and command mapping derive from SwatAICoop:
  see [RISK-001](docs/governance/RISK-001.md).
- CI has only been checked locally (version resolution and placeholder replacement):
  inspect its first real GitHub run. Actions are pinned to a major version
  (`@v4`), rather than a commit hash.
- The package includes `UE4SS.dll` (about 20 MB) in the repository: consider
  downloading it in CI if repository size becomes a problem.

## Roadmap

- Publish the repository on GitHub, then Nexus Mods, after resolving
  [RISK-001](docs/governance/RISK-001.md) and completing `LICENSE`.

## Open governance actions

| Action | Reference | Target |
| ------ | --------- | ------ |
| Obtain permission from the SwatAICoop author or rewrite the derived portions; still pending as of 2026-11-29 | [RISK-001](docs/governance/RISK-001.md) | Before publication |
| Update `LICENSE` with the copyright holder and license for original work | [RISK-001](docs/governance/RISK-001.md) | Before publication |
| Before publishing on GitHub, set the commit email to GitHub's `noreply` address and create the repository | [release-and-test](docs/operations/release-and-test.md) | Before publication |
| Assign a target date to open risks; owners are recorded as the project maintainer | [RISK-001](docs/governance/RISK-001.md), [RISK-002](docs/governance/RISK-002.md) | [unknown] |
| Recheck compatibility after every game update; risk remains open as of 2026-11-29 | [RISK-002](docs/governance/RISK-002.md) | Every game update |
| Ratify or reject any future proposed ADRs | [docs/decisions/](docs/decisions/README.md) | When a proposal is added |
