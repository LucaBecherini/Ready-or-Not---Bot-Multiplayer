---
id: DOC-api-index
title: Contracts and flows
version: 0.1.0
updated: 2026-11-29
reviewed: 2026-11-29
status: draft
related: [DOC-api-chat-protocol, SEQ-001]
---

# Contracts and flows

The mod exposes no network API of its own: it uses the game's chat channel.
The message format is the contract between a guest's mod and the host's mod.

## Index

| Document | Contents |
| -------- | -------- |
| [chat-protocol](chat-protocol.md) | `!rbm` message format, allowed values and command mapping |
| [SEQ-001](SEQ-001.md) | Flow of an order from a guest to the bots |

## Review policy

Uniform 90-day threshold on `reviewed`. Record incompatible format changes in
[chat-protocol](chat-protocol.md) and [CHANGELOG](../../CHANGELOG.md).
