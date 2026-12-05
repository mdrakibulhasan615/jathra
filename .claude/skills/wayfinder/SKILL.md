---
name: wayfinder
description: Plan a big or foggy piece of work (more than one session can hold, or the way to the goal is not clear yet) as a map of decision tickets, then resolve them one at a time until the way is clear. The CEO decides when to use it (see "When to use wayfinder" in the ceo-intake skill). Planning only: it produces decisions, not code.
---

# Wayfinder

Use this skill when the way from the idea to the **destination** is not visible yet. Wayfinding finds the way. It does not build the destination. You chart a **map** of **decision tickets** on disk. You resolve them one at a time until no decision is left. Then the normal build pipeline starts.

Messages to the developer: ASD-STE100 (see `.claude/rules/asd-ste100.md`). Map and decision tickets: terse and structured.

## Plan, do not do
Each decision ticket resolves a question. The map is done when the way is clear and nothing is left to decide. The urge to start the work is the signal that you reached the edge of the map: hand off to the build tickets (Phase 0 in the `ceo-intake` skill). Only the map's Notes may say otherwise.

## Where things live
- Map folder: `wayfinder/<effort-slug>/`. Copy `.claude/skills/wayfinder/MAP_TEMPLATE.md` to `MAP.md` there.
- Decision tickets: `wayfinder/<effort-slug>/D-NNN-slug.md`. Copy `.claude/skills/wayfinder/DECISION_TEMPLATE.md`.
- Closed decision tickets are renamed `D-NNN-slug.DONE.md`.
- Build tickets stay in `tickets/` (T-NNN). A decision ticket (D-) is never a build ticket (T-). Decision tickets answer questions. Build tickets deliver code.
- Record the active map path in `PROJECT_CONTEXT.md` under "Wayfinder map".

## Refer by name
In every message to the developer and in the map, refer to a ticket by its title, never by a bare id. Put the id after the title when needed. A list of `D-004, D-005, D-006` cannot be read at a glance. Titles can.

## The map (`MAP.md`)
The map is an index. It lists the decisions made and points to the tickets that hold the detail. A decision lives in one place only: its ticket. The map gives a one-line gist and a link. Open tickets are not listed in the map: find them with `Glob wayfinder/<effort>/D-*.md` (files without `.DONE`).

Sections: Destination, Notes, Decisions so far, Not yet specified, Out of scope. See `MAP_TEMPLATE.md`.

## Decision tickets
One ticket is one question, sized to one agent session. Frontmatter: `id`, `title`, `type`, `status` (OPEN | IN_PROGRESS | DONE), `blocked_by: []`, `afk: true|false`. Body: `## Question`, then `## Answer` (filled on resolution).

- The ticket is **unblocked** when every ticket in `blocked_by` is DONE.
- The **frontier** is the set of OPEN, unblocked tickets. Work from the frontier only.
- **Claim** a ticket first: set `status: IN_PROGRESS` before any work.
- Only the CEO edits ticket and map files (same rule as build tickets: Edit tool, one change per edit).

## Ticket types
Each ticket is HITL (worked live with the developer) or AFK (an agent works alone). The agent never answers a HITL question for the developer.

- **research** (AFK): read documents, APIs, or local resources to find a fact a decision waits on. Send it to a subagent (`planner` for the repo, a general-purpose agent for the web). Save findings in the ticket. Never merge research branches.
- **prototype** (HITL): make a cheap, rough artifact to react to (an outline, a stub, a rough UI or logic sketch). Send it to the `designer` (look and feel) or the `builder` (behaviour), in `wayfinder/<effort>/proto/`, never in the product source. Link it in the ticket. Use when "how should it look or behave" is the question.
- **grilling** (HITL): conversation. The default. Invoke the `grilling` skill. Write new domain terms into `PROJECT_CONTEXT.md` as you settle them.
- **task** (HITL or AFK): manual work that must happen before a decision is possible (sign up for a service, get access, move data). It earns its place by unblocking a decision. Do it yourself where you can. If not, give the developer a short checklist (this is an external step: also add it to "External steps" in `PROJECT_CONTEXT.md`).

## Fog of war
Do not chart what you cannot see yet. The map has a **Not yet specified** section for decisions you can tell are coming but cannot phrase sharply because they depend on open questions.

- **Ticket** when you can state the question precisely now, even if it is blocked.
- **Not yet specified** when you cannot phrase it sharply yet. Do not slice the fog into ticket-sized pieces. One patch may become several tickets, or none.
- Resolving a ticket clears fog: turn what is now clear into new tickets. Remove each from "Not yet specified" when it becomes a ticket.

## Out of scope
Fog gathers toward the destination. Work beyond the destination is **out of scope**. It goes in the map's "Out of scope" section with one line: the gist and why. If a ticket turns out to sit beyond the destination: set it DONE with a note "out of scope", rename it `.DONE.md`, and add the line. Keep it out of "Decisions so far" (that records the route walked).

## Mode 1: Chart the map
Use when the developer gives a loose idea (or the CEO picks wayfinder in Phase 0).
1. **Name the destination.** Invoke the `grilling` skill to pin it down: the spec, the decision, or the change this map finds its way to. The destination fixes the scope.
2. **Map the frontier.** Grill again, breadth first: list the open decisions and the first steps you can take now. If the grilling shows no fog (the way is clear, small enough for one session), do not make a map. Tell the developer and go to normal Phase 0.
3. **Create the map** with Destination and Notes filled, "Decisions so far" empty, and the fog in "Not yet specified".
4. **Create the decision tickets** you can specify now. Create all files first, then fill `blocked_by` in a second pass (use real ids).
5. **Start the research tickets** now: for each `research` ticket, run a subagent in the background and save its findings in the ticket.
6. Stop. Charting is one step. Do not resolve a decision in the same pass. Tell the developer: "Map saved. State is on disk. You may run /clear." Then wait for the go-ahead to start the first decision.

## Mode 2: Work through the map
Use when a map exists (read `PROJECT_CONTEXT.md` "Wayfinder map", then `MAP.md`).
1. Load the map only (not every ticket).
2. Choose the ticket: the one the developer names, else the first frontier ticket. Claim it (`status: IN_PROGRESS`).
3. Resolve it as its `type` says. Open related closed tickets only when you need the detail.
4. **Record the resolution**: write the `## Answer` in the ticket, set `status: DONE`, rename to `.DONE.md`, and add one line to "Decisions so far" in the map (title as a link, one-line gist). Also add the settled decision to `PROJECT_CONTEXT.md` "Decisions" when it affects the product.
5. Clear the fog the answer opened: add new tickets (create first, then wire `blocked_by`). Rule out-of-scope items out. Update or delete tickets the answer made invalid.
6. Resolve **one decision per step**. Research tickets may run in parallel. Tell the developer which ticket is next. State is on disk: they may run /clear between decisions.

## Finish (hand off to the build pipeline)
The map is finished when the frontier is empty and "Not yet specified" is empty (or moved to Out of scope).
1. Write the destination result (the spec) into `PLAN_OVERVIEW.md` (or the file the map's Destination names). Short and exact.
2. Update `PROJECT_CONTEXT.md`: Goal, MVP, Stack, Decisions, External steps.
3. Go to Phase 0 step 6 in the `ceo-intake` skill: define the MVP and make the build tickets (T-NNN). Decisions are now fixed: build tickets do not re-open them.
4. Mark the map `status: DONE` in its frontmatter.
