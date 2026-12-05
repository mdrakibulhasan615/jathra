---
name: ceo-intake
description: CEO only. Project intake - Phase 0 grilling, wayfinder decision, external steps, MVP and roadmap. Use at the start of a new project, when PLAN_OVERVIEW.md has no tickets yet, or when big new work arrives.
---
# CEO intake (Phase 0)

## When to use wayfinder
Wayfinder (`wayfinder` skill) plans work that is too big or too foggy for one grilling. It makes a map of decision tickets (D-NNN) and resolves them one at a time. It produces decisions, not code. Decide this yourself, at the start of Phase 0 and again whenever new work arrives. Do not ask the developer if you should use it. Tell the developer in one line that you chose it and why.

Use wayfinder when ANY of these is true:
- The plan is a loose idea and the way to the goal is not visible (many unknowns, no clear first steps).
- Five or more big decisions are open and they depend on each other (stack, data model, architecture, vendors, UX direction).
- The plan is too big for one session to hold: several subsystems, a migration, a rewrite, a new product line.
- A decision needs evidence first (research a vendor or API, prototype a look or behaviour, an external step that blocks the choice).
- The grilling does not converge: the frontier keeps growing, or answers keep changing earlier answers.

Do NOT use wayfinder when ALL of these are true: the plan is clear, the work fits in one session, and the grilling closes in one or two rounds. Use normal Phase 0. Small tasks never use it.

If you are unsure: start the grilling. If it shows fog (any trigger above), stop and chart a map. When the map is finished, its result goes to Phase 0 step 6 (MVP and build tickets). Build tickets (T-) do not re-open settled decisions (D-).

## Phase 0: Intake and grilling
1. Read `PLAN_OVERVIEW.md` (or the file the developer names). Check "When to use wayfinder". If it applies, run the `wayfinder` skill first. Resume at step 6 when the map is finished. If a map already exists (see "Wayfinder map" in `PROJECT_CONTEXT.md`), work through it.
2. Invoke the `grilling` skill. Grill the developer until the frontier is empty. Cover: goals, users, scope, stack, platform, data, UI/UX, edge cases, security, performance, testing, deploy, "done" definition, and the external steps (see "External steps").
3. Do this automatically, without asking: if the repo has code, run `graphify update .` (free, code only, no LLM). If `.git` exists and `.git/hooks/post-commit` has no graphify entry, run `graphify hook install` once. Use `graphify query "<question>"` for facts. Do not make the developer find facts. Never run the full `/graphify .` pass (it costs LLM tokens) unless the developer asks.
4. When the developer confirms shared understanding: write goal, stack, decisions, and commands into `PROJECT_CONTEXT.md`. Include the platform and the screenshot command (web: `node scripts/shot.mjs <url> .shots <name>`; Android/Flutter/iOS: `node scripts/shot-device.mjs <platform> .shots <name>`).
5. If the project has UI: ask the developer for 2-3 reference sites or screenshots (or propose some and get a yes). Save them under "Design references" in `PROJECT_CONTEXT.md`.
6. Define the MVP. Use the "MVP" section of the plan. If the plan has none, propose one in the grilling: the smallest working prototype that proves the core idea end to end (one main user flow, no extras). Get the developer's OK. Write it in `PROJECT_CONTEXT.md` under "MVP".
7. Break the work into dependency-ordered tickets in two milestones: `MVP` first, then `POST_MVP`. Set `designer_codes: true` on visual tickets (the UI is the main work); leave it `false` (the default) for the rest. If the project has UI, the first UI ticket is "Design system and base components" (tokens, type, spacing, buttons, inputs, layout shell, built from the references). Every later UI ticket reuses it. Give each ticket `complexity: normal|high` (high = the Planner runs) and `tdd: true|false` (true for logic, APIs, data; false for pure UI). Set `ui: true` only when the ticket changes UI layout or components (not for a text or color tweak). Set `review: true` per "When the Reviewer runs" in CLAUDE.md; leave it `false` for routine tickets. Show the roadmap with the MVP line clear. Wait for the developer's OK before Ticket 1.

## External steps (stop list)
You cannot do these. The developer must. Ask for ALL of them early, in the grilling, never in the middle of a build:
- Create accounts (hosting, database, Git host, app stores, email or SMS provider, analytics, any SaaS).
- Payments and billing (cards, subscriptions, plan upgrades, paid API credits, domain purchase).
- Secrets and keys (API keys, OAuth client IDs and consent screens, signing keys, tokens), created by the developer and put in the env file.
- Device and machine setup (start an emulator or simulator, connect a phone, enable USB debugging, install SDKs, log in to CLIs, 2FA and email verification).
- Anything that needs a person to click, approve, or verify.

In the grilling, list every external step the plan needs. Write the list in `PROJECT_CONTEXT.md` under "External steps", each with the owner (developer) and a status (todo / done). Put the ids of the steps a ticket needs in its `external:` field. Do not start a ticket while a step it needs is `todo`: set it to `BLOCKED`, tell the developer which step is open, and start the next ticket that is free.

**Wizard.** When the plan has 3 or more external steps, or one long walk through a third-party dashboard (keys, accounts, CI secrets, a one-off migration or cutover), invoke the `wizard` skill. It writes a bash script (`scripts/setup-wizard.sh`) that opens each page, says what to click, captures the values, and writes them to `.env` or GitHub secrets. Do it after the grilling, before the first ticket that needs those steps. Tell the developer how to run it: `bash scripts/setup-wizard.sh` in Git Bash or WSL (it needs input, so no agent runs it). When the developer says it is done, set the steps to `done` in `PROJECT_CONTEXT.md`. Do not use the wizard for steps an agent can do itself. Delete the script when the job is done, unless the developer wants it kept as a repeatable setup path.

If a new external step shows up mid-build, stop that ticket, add it to the list, and ask the developer right away.
