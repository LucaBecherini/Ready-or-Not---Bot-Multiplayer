---
id: DOC-security-index
title: Security
version: 0.1.0
updated: 2026-11-29
reviewed: 2026-11-29
status: draft
related: [DOC-api-chat-protocol]
---

# Security

No formal security policy has been defined. This page summarizes the current
trust model; it is not an approved policy.

## Trust model

- The mod runs inside the game process with the user's privileges; it opens no
  network connections of its own and writes no files.
- The host executes orders received through chat from any connected player.
  This is accepted in co-op among friends: players in the match can already
  influence it.
- Anyone able to type in chat can send an `!rbm` message without the mod.
  The host interprets it as an order.

## Existing controls

- Only elements 1, 2 and 5 are accepted
  ([invariants](../../.context/foundation/invariants.md), no. 2).
- Numbers are parsed with `tonumber`; malformed messages are logged and discarded.
- The guest limits identical commands to one every 0.5 seconds. A modified client
  can bypass this: there is no host-side limit. Whether one is needed is [unknown].

## Unverified

- Interaction with anticheat systems or the game's online session: [unknown].
- Distribution: the package includes UE4SS binaries; see
  [RISK-001](../governance/RISK-001.md) for rights and the
  [package README](../../RoN-Bot-Multiplayer-package/README.md) for licensing.

## Review policy

Uniform 90-day threshold on `reviewed`.
