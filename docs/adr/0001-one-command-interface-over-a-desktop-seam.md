---
status: accepted
date: 2026-12-23
superseded_by: null
---

> History, not truth. This records a decision and the reasons for it at the time.

# ADR 0001: One command interface over a deep desktop seam

## Context
Menu, shortcuts, drag, links, Shortcuts actions, scenes and app rules all move windows. macOS window control is slow, can fail partway, and differs per app. Two designs were drawn independently.

## Decision
Every feature sends commands to one Arranger. Only the Desktop module touches macOS, behind a protocol with a simulator. Drag is a pure state machine inside the Arranger.

## Options considered
- Command interface over a desktop seam: small interface, quirks in one place; the simulator can drift.
- One pure reducer for everything: replayable; wide event and effect lists, hand-written state machines.
- Features call accessibility directly: quick; untestable.

## Consequences
- Easier: new commands and new triggers, testing without a screen.
- Harder: the simulator needs a contract suite against real macOS.
- How to undo: costly once most features exist.
