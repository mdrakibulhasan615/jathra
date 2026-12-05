---
id: T-013
title: m1-export-and-delete
status: BACKLOG
milestone: MVP
complexity: normal
tdd: true
ui: true
designer_codes: true
depends_on: [T-011, T-012]
completed:
fix_loops: 0
---

# T-013 m1-export-and-delete

## Goal
SAFE-03 and SAFE-04: free data export and in-app account deletion. Tell the user that deletion does not cancel a store subscription.
Spec: PLAN_OVERVIEW.md. Context: PROJECT_CONTEXT.md.
Note from T-020 (2026-12-03): `repo.deleteAll()` hard-deletes local rows. After T-011 sync, server rows stay. Change it to soft delete + dirty, or add a server delete.
Note from T-012 (2026-12-05): account deletion must also remove storage objects in bucket 'photos' (folder = user id). Row cascade does not delete files; photos_delete policy blocks row delete while objects exist. Export should include photos (or say they are not included).

## Acceptance criteria
- [ ] Export file holds all user data.
- [ ] Deletion removes data and photos.
- [ ] Message about store subscription is shown.

## Plan (Planner)
## Design (Designer)
## Build notes (Builder)
## Test report (Tester)
## Review verdict (Reviewer)

## Developer sign-off
- [ ] Approved on:

