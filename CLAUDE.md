# Ivies website — instructions for Claude

This repo is the marketing website for **Ivies** (formerly "theBlume"), an AI
development and software company. Live at <https://www.theivies.in/>.

**Read `docs/HANDOFF.md` before making non-trivial changes.** It has the full
history, every decision and why, the AWS/DNS setup, and how to get a new laptop
ready. This file is the short version that must always be followed.

## Rules the owner has set (do not break these)

- **Brand name is "Ivies"**, shown as one word in **white**. Green belongs to the
  logo only — never make the company name green. Green is fine for other UI
  accents (buttons, highlights). The logo (leaf + circuit traces) stays.
- **Never mention FinHance** anywhere on the site. It was removed on request.
- **Via is the main product** and has its own page at `/via/`. It is **not** part
  of the "Apps" section. Via is a **web app only**: never show phone / mobile
  mock-ups for it — use real desktop screenshots in browser frames
  (`public/via/*.webp`, `src/components/ViaShots.jsx`).
- **Keep the site's AWS resources isolated.** The AWS account also hosts other
  projects (finhance.ai, thefairly.in, Via, an `lms.internal` zone, a shared
  GitHub OIDC provider). Never modify, reuse or delete anything not named
  `theblume-*` / tagged `Project=theblume`.
- **DNS stays at GoDaddy** (no Route 53). The owner makes DNS changes; give them
  exact records to add.
- **Only state facts that come from real sources** (the owner's project folders,
  their live sites). Don't invent stats, clients, testimonials or features.
  Mark example content in mock-ups as illustrative.
- Use the **`ui-ux-pro-max` skill** (`.claude/skills/`) for UI work, and the
  **`seo` skill** (user-level, reinstall on a new machine — see HANDOFF) for SEO.
- After changes the owner expects: build → check in the browser → commit →
  push (push to `main` deploys automatically) → verify the live site.

## How the code is organised

| What | Where |
|---|---|
| Home page copy, FAQ, apps list, contact email, form endpoint | `src/content.js` |
| 11 service pages + services hub copy | `src/services-data.js` |
| Via product page copy and prices | `src/via-data.js` |
| Per-page `<title>`, meta, Open Graph, JSON-LD | `src/seo.js` |
| Routing (home / via / services / service pages) | `src/routes.js` |
| Build-time prerender, sitemap, robots.txt, llms.txt | `scripts/prerender.mjs` |
| Scroll-morphing WebGL particle field | `src/three/` |
| Shared motion tokens | `src/motion.js` |
| CloudFront function source (redirect + clean URLs) | `infra/cloudfront-function.js` |
| Site URL used everywhere | `.env` → `VITE_SITE_URL` |

Commands: `npm run dev` (http://localhost:5173), `npm run build`
(prerenders 14 pages into `dist/`), `npm run preview`.

## Quality bars that are already met — keep them

- Every page is prerendered to static HTML; components must stay SSR-safe
  (browser-only code goes in `useEffect`).
- Service pages: ≥ 800 words of unique content, title 30–60 chars, meta
  description ≤ 155 chars, one `<h1>`.
- Respect `prefers-reduced-motion`; animate transform/opacity only; visible focus;
  4.5:1 contrast.
