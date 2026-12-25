---
status: accepted
date: 2026-12-23
superseded_by: null
---

> History, not truth. This records a decision and the reasons for it at the time.

# ADR 0003: Private functions for Spaces and window ids

## Context
Per-Space layouts are in scope. macOS has no public way to tell Spaces apart. The app is not sandboxed and not sold in the App Store.

## Decision
Use private read-only window server functions, looked up at run time. If the Spaces function is missing, hide per-Space features; if the window-id function is missing, match windows by owner and frame. Save a Space's UUID, not its run-time number.

## Options considered
- Private functions: full feature; may break with a macOS update.
- No per-Space layouts: safe; drops a required feature.

## Consequences
- Easier: per-Space layouts.
- Harder: retest on every macOS release.
- How to undo: remove the feature; saved Space choices are ignored.
