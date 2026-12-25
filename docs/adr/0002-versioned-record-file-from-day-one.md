---
status: accepted
date: 2026-12-23
superseded_by: null
---

> History, not truth. This records a decision and the reasons for it at the time.

# ADR 0002: Versioned record file with delete markers from day one

## Context
iCloud sync needs stamps and delete markers. Users' layouts must survive every update.

## Decision
The library file is a versioned list of records (id, kind, record version, modified, device, deleted, value), split into a syncable file and a machine-only file. Records a build does not understand are kept untouched. Zones have stable ids. Delete markers expire after 90 days. Sync stores one key per record and breaks ties by device id.

## Options considered
- Records from day one: sync needs no migration; slightly more code early.
- Plain nested objects, convert later: simple now; a migration of real user data later.

## Consequences
- Easier: sync, merging, forward compatibility.
- Harder: every reader goes through the record layer.
- How to undo: a schema migration.
