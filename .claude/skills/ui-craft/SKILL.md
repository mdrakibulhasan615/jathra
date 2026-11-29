---
name: ui-craft
description: Rules for good-looking, restrained UI and motion. Covers the design process, GSAP, Lenis smooth scroll (moderation), and React Bits components. Use for every UI ticket.
---

# UI craft

## 1. Process (do in order, never skip)
1. **Brief first.** Write 5 lines before any code: product type, audience, mood (3 words), one reference point, the single most important action on each screen.
2. **Pick the system with ui-ux-pro-max.** Run its design-system search for the product type. Choose ONE style, ONE palette, ONE font pair. Write them into the Design section of the ticket and report them so the CEO records them in PROJECT_CONTEXT.md. Do not mix styles.
3. **Tokens before components.** Define color, type scale, spacing scale (4/8 px steps), radius, shadow as CSS variables or Tailwind theme. Use only tokens in components. No raw hex or magic numbers.
4. **Layout and hierarchy.** One clear focal point per screen. Max 2 font weights per view. Generous whitespace: when unsure, add space. Align to a grid. Body text 16 px minimum, line length 45-75 characters.
5. **Real content.** Use realistic text and data, never "Lorem ipsum" or "Item 1".
6. **Every state.** Default, hover, focus-visible, active, disabled, loading, empty, error.
7. **Self-critique before you report.** Run the app if you can. Check at 375 px and 1440 px widths. List 3 things that look weak (spacing, contrast, alignment, hierarchy) and fix them. Then report.

## 2. Motion budget (restraint is the rule)
- Default is calm. Motion must explain something: entrance, feedback, state change, or one signature moment.
- Per page: maximum ONE signature scroll effect, and at most 3 kinds of animation in total.
- Durations: micro-feedback 120-200 ms, entrances 250-500 ms. Ease out for entrances. No bounce on serious UI.
- Animate only `transform` and `opacity`. Never animate layout properties.
- Honor `prefers-reduced-motion`: turn off or reduce all non-essential motion (use `gsap.matchMedia()`).
- Do not animate everything on scroll. Do not pin more than one section per page. No scroll-jacking.

## 3. GSAP
- Install `gsap` and, for React, `@gsap/react` (`useGSAP` hook, with a scope ref and automatic cleanup).
- Load the official skills on demand with the Skill tool: `gsap-core`, `gsap-react`, `gsap-scrolltrigger`, `gsap-timeline`; others only when needed (`gsap-plugins` for SplitText/Flip, `gsap-performance` for jank).
- Register plugins once. Kill or revert ScrollTriggers on unmount.

## 4. Lenis smooth scroll (use sparingly)
- Default OFF. Use only on long marketing, landing, or storytelling pages. Never in dashboards, forms, tools, or apps with inner scroll areas.
- Package: `lenis` (React: `lenis/react`). Keep default feel (lerp about 0.1). Do not slow scroll down.
- Skip it entirely when `prefers-reduced-motion` is set.
- With GSAP ScrollTrigger: `lenis.on('scroll', ScrollTrigger.update)`, drive `lenis.raf` from `gsap.ticker.add`, and call `gsap.ticker.lagSmoothing(0)`.
- Add `data-lenis-prevent` to nested scrollable areas (modals, code boxes, menus).
- Destroy the instance on unmount.

## 5. React Bits (animated components)
- Use for ONE or TWO accent pieces (hero text effect, background, cursor effect, a card). Not on every section.
- Pick the TypeScript + Tailwind flavor when the project uses Tailwind, else the CSS flavor.
- Needs shadcn set up. Add the registry to `components.json`: `"registries": { "@react-bits": "https://reactbits.dev/r/{name}.json" }`.
- Add a component: `npx shadcn@latest add @react-bits/<Name>-TS-TW` (flavors: `JS` or `TS`, then `CSS` or `TW`). Example: `SplitText-TS-TW`.
- Browse categories at reactbits.dev (Text Animations, Animations, Components, Backgrounds). Check each component's props, then restyle it with the project tokens so it matches. Test performance: heavy WebGL backgrounds need a static fallback for mobile and reduced motion.
- Components are code you own. Read the file after install. Remove unused effects.

## 6. Never
- Rainbow gradients, glow on everything, more than one accent color, centered-everything layouts, tiny low-contrast gray text, emoji as icons (use one icon set), stock "AI-looking" purple gradients.
