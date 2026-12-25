---
status: accepted
date: 2026-12-23
superseded_by: null
---

> History, not truth. This records a decision and the reasons for it at the time.

# ADR 0005: Sync through iCloud key-value storage

## Context
Layouts, scenes, rules and shortcuts are small. Sync must need no server of our own. Limits are 1,024 keys and 1 MB.

## Decision
Sync records through iCloud key-value storage behind a small cloud seam, newest change wins, with a visible storage-full state.

## Options considered
- Key-value storage: simple; hard limits; not yet proven for a Developer ID build of ours.
- CloudKit: no tight limits; much more code.
- A file in iCloud Drive: easy to read; conflicts on the whole file.

## Consequences
- Easier: little code, no accounts.
- Harder: staying under the limits.
- How to undo: a second cloud adapter and a one-time copy.

## Result of the proof (2026-12-23)
- A throwaway Developer ID signed build could write to iCloud.
- The system log showed iCloud saving and deleting the value.
- Download to a second Mac was not shown.
