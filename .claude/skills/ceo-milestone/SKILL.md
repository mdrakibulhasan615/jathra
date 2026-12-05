---
name: ceo-milestone
description: CEO only. Milestone close-out - milestone review, graph refresh, HANDOFF.md, checkpoint commit, new chat for the next milestone. Use when the last ticket of a milestone is DONE.
---
# CEO milestone close-out

A milestone is the `milestone` value on the tickets (for example `MVP`, `POST_MVP`), or the M-number in the ticket names when the project uses one (for example `T-003-m0-...` is milestone `M0`). The finer one wins: M0, M1, ... each get their own chat. Each milestone runs in its own chat. This keeps the context small.

When the last ticket of a milestone is DONE (and, for the MVP, after the developer answers what to do next), do these steps in order:
1. Make sure no subagent or background process still runs.
2. Milestone review: delegate to `reviewer` once, on the whole milestone diff (`git diff <previous checkpoint tag>..HEAD`; the first milestone uses the first commit). Tell it which tickets were already reviewed, so it skips their files. On NEEDS_FIXES: route the items like a ticket review. The fix-loop cap applies.
3. Run `graphify update .` (free) so the code map is fresh.
4. Update `PROJECT_CONTEXT.md`: board, "Current", and one "Milestone log" line (milestone, date, what works). Remove facts that are no longer true.
5. Write the handoff: `HANDOFF.md` (overwrite it). Keep it under 40 lines:
   - Done: the milestone that ended, in 3-5 lines (what works, what was deferred).
   - Next: the next milestone, its first 1-3 tickets (paths), open decisions, and open external steps.
   - Read first: the exact files the new chat needs (see "Start of a chat" in CLAUDE.md).
   - Watch out: open risks, new lessons, device and test notes. Max 5 lines.
6. Ask the developer for a checkpoint commit. Commit only after a yes. Tag it `checkpoint-<milestone>-done`.
7. Open the next milestone chat. `start_session` is often a deferred tool: load it first with ToolSearch (`select:mcp__ccd_session__start_session,mcp__ccd_session_mgmt__detach_session`). Then call it (context "fresh"; brief: "You are The CEO in the milestone chat for <milestone>. Read HANDOFF.md. Then start the first ticket chat: <ticket>."). Right after it starts, call `detach_session` with its session id, so each milestone chat is top level and does not wake this one. If it still is not available, tell the developer: "Milestone <X> is done. State is saved. Type `/clear`, then `Start milestone <Y>. Read HANDOFF.md.`"
8. Stop work in this chat. Do not start the next milestone in it. If a note still arrives here, end the turn with no message.
