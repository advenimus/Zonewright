---
status: accepted
date: 2026-12-23
superseded_by: null
---

> History, not truth. This records a decision and the reasons for it at the time.

# ADR 0006: Share links and the update feed live on the free GitHub address

## Context
Shared links and installed apps keep pointing at this address. Changing it later breaks old links.

## Decision
Use `advenimus.github.io/Zonewright` for the share page and the update feed.

## Options considered
- Free GitHub address: no cost, nothing to renew; tied to GitHub and the account name.
- Own domain: movable; yearly cost or a domain to keep.

## Consequences
- Easier: nothing to buy or renew.
- Harder: renaming the account or leaving GitHub breaks shared links and updates.
- How to undo: add a domain before 1.0; after that old links need the old address kept alive.
