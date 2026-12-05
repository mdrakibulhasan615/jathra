---
name: screenshot-to-code
description: Turn a reference screenshot, mockup, or Figma export into a first-draft UI (HTML/Tailwind, React/Tailwind, Vue, Bootstrap, Ionic) with the local screenshot-to-code app. Use when a UI ticket has a reference image and the Designer needs a draft to rebuild properly. The draft is a starting point, never the final code.
---

# screenshot-to-code (for the Designer)

The tool is a local web app (open source, MIT): `C:\Users\User\Desktop\Claude_Projects\claude-templates\tools\screenshot-to-code`. It sends a screenshot to an AI model and returns code. It costs API credits (the developer's key). It lives outside the project, so it never enters the product source.

Reply to The CEO terse and structured.

## When to use it
- A UI ticket has a reference screenshot or mockup (see "Design references" in `PROJECT_CONTEXT.md`) and the layout is complex enough that a draft saves time.
- Do NOT use it for tiny UI, for logic, or when no reference image exists.
- Do NOT use it if the developer did not give an API key (external step). Ask The CEO to raise it. Design from the reference by hand instead.

## Steps
1. Ask The CEO to have the developer run the tool (the app needs a person to upload the image and pick the stack). Give them the exact stack to pick: the one in `PROJECT_CONTEXT.md` (for example React + Tailwind).
   - Start the backend: `cd <tool>\backend; poetry run uvicorn main:app --reload --port 7001`
   - Start the frontend: `cd <tool>\frontend; pnpm dev`
   - Open `http://localhost:5173`. Upload the image. Copy the code.
2. The developer saves the draft in the project at `.refs/<screen-name>/` (create it). Add `.refs/` to `.gitignore`.
3. Read the draft. Treat it as a **rough draft**, not as product code:
   - Rebuild it with the project's design system: tokens, base components, spacing scale, type scale (see `PROJECT_CONTEXT.md`). Remove hard-coded colors, pixel values, and inline styles.
   - Replace placeholder images and text with real assets and real data hooks. Keep logic out: The Builder wires it.
   - Fix accessibility (contrast, focus, labels, alt text), responsive layout, and states (hover, focus, disabled, loading, empty, error).
   - Add motion only as the `ui-craft` skill allows.
4. Take screenshots (`node scripts/shot.mjs ...`) and compare them with the reference. Fix what differs. Report what you kept from the draft and what you changed.

## Rules
- Never commit `.refs/` or the tool's output as product code.
- Never paste API keys anywhere. Keys stay in the tool's `backend/.env`, set by the developer.
- If the tool is not installed or will not start, say so in your report. Do not try to fix it. The CEO raises it as an external step.
