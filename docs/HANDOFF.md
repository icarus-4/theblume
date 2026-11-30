# Ivies website — full handoff

Everything needed to continue this project on a new machine: what was built,
every decision and why, how it is hosted, how to deploy, what is still open.
Written 2026-11-30. The repo is **public**, so nothing secret or private is in
here (no keys, passwords, personal email or AWS account number) — those are
found after signing in (see §1).

> New Claude session? Read this file top to bottom, then `CLAUDE.md` rules apply.

---

## 0. Status snapshot (2026-11-30)

| Item | State |
|---|---|
| Website | Live at **https://www.theivies.in/** (14 prerendered pages) |
| Old domain | `www.theblume.in/*` and `theblume.in` 301-redirect to www.theivies.in |
| Last deploy | 2026-10-18, commit `957dfab` "Show real Via screenshots instead of mobile mock-ups" |
| Hosting | AWS S3 + CloudFront, deployed by GitHub Actions on every push to `main` |
| ⚠️ Via app | **https://via.theivies.in is DOWN.** Its DNS is a CNAME to `d3112utkgwp4cl.cloudfront.net`, which no longer resolves (the CloudFront distribution behind Via appears deleted/disabled). Via is a separate project — do not "fix" it from this repo; tell the owner. The Ivies site links to Via in many places. |
| Contact email | Site shows `hello@theivies.in` — **no mailbox exists yet** (mail bounces) |
| Project form | "Start a project" opens the visitor's email app (no form service connected yet) |

---

## 1. Setting up a new laptop

**Quick way (setup zip + script).** The repo's GitHub Releases page has
`ivies-website-setup.zip`, the whole project in one download:
<https://github.com/icarus-4/theblume/releases/latest/download/ivies-website-setup.zip>

1. Download it, right-click → Properties → tick **Unblock** → OK.
2. Extract it **outside OneDrive** (e.g. `C:\dev\`), giving `C:\dev\theblume`.
3. Double-click **`setup.cmd`** in that folder (it runs `scripts/setup.ps1`).
   - It checks Git, Node, `gh`, AWS CLI and Python, and offers winget installs.
   - It turns the folder into a git checkout of `origin/main`, updated to the
     latest commit, so an older zip is fine.
   - It sets the git identity, runs `npm ci` and a test build, and offers
     `gh auth login`, the claude-seo install and `aws login`.
   - It is safe to re-run.
4. Open the folder in Claude and say *"Read docs/HANDOFF.md and continue."*

`git clone` + `scripts/setup.ps1` does the same thing. The manual steps are below.

**On a Mac:** `setup.cmd` / `setup.ps1` are Windows-only. Use
**`scripts/setup.sh`** instead: it does the same steps with Homebrew, adds
Homebrew, Node 24 and the claude-seo Python to `~/.zprofile`, and is safe to
re-run. Install the Command Line Tools (`xcode-select --install`), clone the
repo to `~/dev/theblume` (not Desktop/Documents, which iCloud may sync), then
run `bash scripts/setup.sh` in Terminal. Or paste the prompt in
[`docs/NEW-MAC-SETUP.md`](NEW-MAC-SETUP.md) into Claude and it does the setup
step by step.

**Manual way**

1. Install: **Git**, **Node.js 24** (≥ 22.12 works), **Python 3.10+** (for Claude
   skills), **GitHub CLI** (`gh`), **AWS CLI v2**, and the **Claude desktop app**.
2. Sign in to GitHub: `gh auth login` (account **icarus-4**).
3. Clone **outside OneDrive** (OneDrive sync can corrupt `.git`):
   ```bash
   git clone https://github.com/icarus-4/theblume.git
   cd theblume
   git config user.name "icarus-4"
   git config user.email "153011853+icarus-4@users.noreply.github.com"
   npm ci
   npm run dev
   ```
   The email is GitHub's private no-reply address, so the owner's real email
   never appears in commits.
4. **AWS** (only needed for infrastructure changes — normal deploys run on
   GitHub and need nothing locally):
   ```bash
   aws configure set region ap-south-1 --profile welikethisone
   aws login --profile welikethisone
   aws sts get-caller-identity --profile welikethisone
   ```
   Sessions expire after a while; when a command says "session has expired",
   run `aws login --profile welikethisone` again. (Recommendation: sign this
   profile in with an IAM / Identity Center admin user.)
5. **Claude skills**
   - `ui-ux-pro-max` — already in this repo under `.claude/skills/`, loads
     automatically.
   - `seo` (claude-seo by AgriciDaniel, v2.4.2) — user-level, must be
     reinstalled. Review it, then run its installer (Windows):
     ```bash
     git clone --depth 1 --branch v2.4.2 https://github.com/AgriciDaniel/claude-seo
     powershell -ExecutionPolicy Bypass -File claude-seo/install.ps1
     ```
     It installs ~33 skills + 20 subagents into `~/.claude`, a private Python
     venv and Chromium. Check with `~/.claude/skills/seo/scripts/claude-seo doctor`.
     Its `capture_screenshot.py` is what produced the Via screenshots.
     On a Mac: `CLAUDE_SEO_PYTHON=/opt/homebrew/bin/python3.13 bash claude-seo/install.sh`,
     and keep `export CLAUDE_SEO_PYTHON=/opt/homebrew/bin/python3.13` in
     `~/.zprofile`: the skill's Python environment only works with the Python
     version that built it (`scripts/setup.sh` does both). It takes about 1.2 GB.
6. Open the folder in Claude and say: *"Read docs/HANDOFF.md and continue."*

---

## 2. The business and brand

- **Ivies** — AI development and software company: AI development & integration
  (the emphasis), custom software, web, Android/iOS apps, cloud/DevOps, UI/UX,
  and every kind of tech support, for any industry.
- **Renamed** from **theBlume** to **Ivies** on 2026-10-18. Domain moved from
  theblume.in to **theivies.in** (both owned by the owner at GoDaddy).
- **Wordmark:** "Ivies", bold, **white**. Rule from the owner: *green belongs to
  the logo only*. (Before the rename the rule was a small "the" + highlighted
  "Blume"; that no longer applies.)
- **Logo:** white leaf with a green inner leaf, a green-tinted stem and three
  white circuit traces ending in hollow nodes, on black.
  - `public/logo.png` — original (black background)
  - `public/logo-mark.png` — transparent, cropped (nav, footer, favicon)
  - `public/apple-touch-icon.png`, `public/og-image.png` (1200×630 share image)
- **Palette:** near-black `#050807`, white `#f2f7f3`, greens `#c8f5b8 → #7fd66b → #1e8c3a`.
  Fonts: Space Grotesk (display), DM Sans (body), JetBrains Mono (labels).

---

## 3. Products and apps (facts and where they came from)

Only facts from these sources are used on the site.

| Product | Status | Source of truth | Notes |
|---|---|---|---|
| **Via by Ivies** — main product | Was live (⚠️ down since ~Nov 2026, see §0) | https://via.theivies.in (home, /pricing, /recruiters) | Hiring web app. Candidates verify résumé skills in a **spoken AI interview** (₹50); only candidates matching **≥ 65%** of a job's skill checklist can apply; employers must answer every applicant and give a reason when they decline. Recruiters pay per post: **Standard ₹100 / 30 days**, **Featured ₹200 / 45 days**. Also lists "linked jobs" from across the web, checked for ghost/scam listings. **Web only.** |
| **welikethisone: Communities** | Live on Google Play | Play listing `com.welikethisone.app`; site https://www.welikethisone.com/ | Social app governed by community votes; boards Panels (comic/film theories) and Strays (animal rescue). |
| **Fairly** | Coming soon | Local project `Desktop/Fairly` (README, app.json); site https://www.thefairly.in/ | Shared-expense tracker for households/trips. Line-item receipt splitting, on-device ML Kit OCR, multi-currency, recurring bills, 500+ automated tests. "Never capped, never subscription, never ads." Expo app, Android + iOS. Its `.env` files were deliberately never read. |
| **dashtr** | Coming soon | GitHub repo `icarus-4/dashtr-site`, site https://icarus-4.github.io/dashtr-site/ (the `Desktop/dashtr` folder is only an empty placeholder) | Offline Android vehicle logbook: tank-to-tank fuel economy, running costs, insurance/road-tax/emissions reminders, imports from Fuelio/Drivvo/aCar, pay once. Official gold wordmark icon used. |
| **LANClip** | In development | Local project `D:/lanclip` (README, CLAUDE.md brief) | Encrypted shared clipboard over local Wi-Fi, Windows + Android, no cloud/accounts. Its icon is still Expo's placeholder, so the site draws its own icon. |
| ~~FinHance~~ | **Removed** | — | The owner asked to remove FinHance entirely (2026-10-11). Never re-add. |

When an app launches, set `status: 'live'` and its store `url` in `APPS` in
`src/content.js`.

---

## 4. What is on the website

**Home** (`/`): intro loader (home only) → hero ("AI development & software
company — Ideas, grown into intelligent software.") → services ticker → services
bento (links to service pages) → AI story (sticky, scroll-driven chat console) →
"AI development services" grid (8 cards) → **"Our product: Via"** feature →
"Apps we've built" (welikethisone, Fairly, dashtr, LANClip with phone mock-ups)
→ process ("From seed to bloom") → industries → FAQ → contact → footer.

**`/via/`** — Via product page: hero with a real screenshot in a browser frame,
the problem (stats as cited by Via), "Inside Via" screenshot tour (Home / How it
works / For recruiters / Pricing), candidate steps, recruiter features, pricing,
linked jobs, "The AI behind Via" (links to Ivies AI service pages), Via FAQ, CTA.

**`/services/`** hub + **11 service pages**: `ai-development`,
`generative-ai-development`, `ai-agent-development`, `ai-integration`,
`ai-chatbot-development`, `machine-learning-development`, `app-development`,
`software-development`, `cloud-devops`, `ui-ux-design`, `tech-support`. Each has
an overview, 6 offerings, 4 use cases, a 4-step process, deliverables, tech
stack, a proof point (only the owner's own products), 4–6 FAQs and related links.

**Global:** nav (Via, Services, AI Development, Apps, Process, Industries),
"Start a project" modal form, footer with links to every service page.

---

## 5. Architecture and technical decisions

- **Stack:** Vite 8 + React 19, framer-motion, three.js (raw, no R3F), Lenis
  smooth scroll, lucide-react icons. Plain CSS files with design tokens.
- **Signature effect:** one fixed WebGL point cloud (`src/three/`) that morphs
  between shapes as you scroll: 0 tree with ripples · 1 neural sphere · 2 cube ·
  3 wave · 4 helix · 5 the Ivies logo sampled from `logo.png`. Sections opt in
  with `data-shape` / `data-dim`. Shape 4 (helix) sits on the left on desktop,
  so service pages avoid it. Inspired by motionsites.ai "Anchor AI".
- **Routing:** no router library. `src/routes.js` maps the URL to home / product
  (`via`) / hub / service; links are plain `<a href>` so crawlers follow them.
- **Prerendering:** `npm run build` = client build → SSR build of
  `src/entry-server.jsx` → `scripts/prerender.mjs`, which renders each route to
  `dist/<slug>/index.html`, injects per-page `<head>` from `src/seo.js` between
  `<!-- seo:start -->` / `<!-- seo:end -->` in `index.html`, and writes
  `sitemap.xml`, `robots.txt`, `llms.txt`. The client hydrates. **All components
  must be SSR/hydration-safe** — browser-only values (window, matchMedia, the
  WebGL canvas, cursor) are set in effects after mount.
- **Base path:** `vite.config.js` derives `base` from `VITE_SITE_URL` for build
  and preview (`/` on the custom domain); dev always uses `/`.
- **Motion rules (from ui-ux-pro-max):** transform/opacity only, 30–50 ms
  staggers, exits faster than entries, reduced-motion shows the final state,
  auto-moving things pause on hover/focus, no horizontal scroll, 44 px targets.
- **Scroll reveals** use `viewport = { once: true, margin: '0px 0px -12% 0px' }`
  in `src/motion.js` — a fractional `amount` never triggered for very tall lists.
- **Forms:** `src/components/ProjectModal.jsx` — validation on blur, error
  summary, draft autosave (`localStorage` key `ivies:project-draft`), focus trap.
  If `FORM_ENDPOINT` in `src/content.js` is set (e.g. Formspree), it POSTs JSON;
  if empty it opens a pre-filled `mailto:` to `CONTACT_EMAIL`.

---

## 6. SEO decisions

- Research basis (Google Search Central): no special markup is needed for AI
  Overviews; content must be indexable, as text, helpful and first-hand; structured
  data must match visible content. Most AI crawlers (GPTBot, ClaudeBot,
  PerplexityBot) don't run JavaScript → that is why every page is prerendered.
- Titles 30–60 chars, unique; meta descriptions ≤ 155; one `<h1>` per page.
- JSON-LD: Organization (with offer catalog of all services), WebSite, WebPage,
  Service + BreadcrumbList on service pages, CollectionPage on the hub,
  WebApplication (with the three prices) on `/via/`, MobileApplication for
  welikethisone on the home page.
- **No FAQPage schema** — Google retired FAQ rich results (May 2026); FAQs are
  visible text instead.
- `robots.txt` allows all crawlers (incl. AI). `llms.txt` summarises services,
  Via, apps and FAQ.
- Service pages each have ≥ 800 unique words (seo skill quality gate).

---

## 7. Hosting and infrastructure (AWS)

All in the AWS account behind CLI profile `welikethisone`. Everything for this
site is named `theblume-*` and tagged `Project=theblume` (original name kept —
S3 buckets can't be renamed and visitors never see these names).

| Resource | Name / ID | Notes |
|---|---|---|
| S3 bucket | `theblume-in-website` (ap-south-1) | Private, AES-256, readable only by the CloudFront distribution (Origin Access Control `theblume-oac`) |
| CloudFront distribution | `E1Z0PRVKRFFOIU` → `d1jukbwg07mpmm.cloudfront.net` | Aliases `www.theivies.in` + `www.theblume.in`; HTTPS only; managed security headers; 403/404 → `/index.html` with 404 status; PriceClass_200 |
| CloudFront Function | `theblume-index-rewrite` | Source in `infra/cloudfront-function.js`: 301 `www.theblume.in/*` → `www.theivies.in/*` (keeps path + query), `/path/` → `/path/index.html`, `/path` → `/path/` |
| ACM certificate (us-east-1) | `26886a31-9735-44b7-9d7e-dd14eeb84c05` | Covers `www.theivies.in` + `www.theblume.in`. Auto-renews while its validation CNAMEs stay in GoDaddy (§8). Old certs were deleted. |
| IAM role | `theblume-github-deploy` | Assumed by GitHub Actions via OIDC. Trust: only `main` of this repo, subject `repo:icarus-4@153011853/theblume@1414159551:ref:refs/heads/main` (GitHub's immutable-ID format) and the legacy form. Inline policy: S3 list/get/put/delete on the site bucket + `CreateInvalidation` on this distribution only. |
| GitHub OIDC provider | shared, account-wide | Used by other projects too — reference it, **never modify it** |

**Do not touch** other projects in the account (CloudFront for finhance.ai and
thefairly.in, the `lms.internal` private zone, other roles/certificates).

**GitHub repo variables** (Settings → Variables, not secrets): `AWS_ROLE_ARN`,
`AWS_REGION` (`ap-south-1`), `S3_BUCKET`, `CF_DISTRIBUTION_ID`.
GitHub Pages is **disabled** for this repo.

---

## 8. DNS at GoDaddy (owner's choice: no Route 53)

**theivies.in**

| Type | Name | Value | Why |
|---|---|---|---|
| CNAME | `www` | `d1jukbwg07mpmm.cloudfront.net` | the website |
| CNAME | `_cc78f027862a53a870fdaafe8baad7da.www` | `_c4f5fecb9961a99e5994a91b9db7525f.wzccmgtwzk.acm-validations.aws` | **keep** — certificate renewal |
| Forwarding | `theivies.in` | `https://www.theivies.in` (301, forward only) | bare domain |
| CNAME | `via` | `d3112utkgwp4cl.cloudfront.net` | Via app (separate project) — currently broken, see §0 |
| (optional delete) | `_92b81e2f4e840c83ca9fa97f154dd878` | — | unused leftover (was entered without the leading underscore) |

**theblume.in** (old domain, now only redirects)

| Type | Name | Value | Why |
|---|---|---|---|
| CNAME | `www` | `d1jukbwg07mpmm.cloudfront.net` | CloudFront redirects it to www.theivies.in |
| CNAME | `_310e8901ace45b347312f447b64bf4e6.www` | `_92d4b035a33bd7d7e1364da337d52fe4.wzccmgtwzk.acm-validations.aws` | **keep** — certificate renewal |
| Forwarding | `theblume.in` | `https://www.theivies.in` (301) | bare domain |
| (optional delete) | `_a680d11321ac25ca5d74ebfd4c48c105` | — | unused leftover |

GoDaddy forwarding only redirects the bare domain itself (paths are not
forwarded) — share `www.` links. DNS TTLs are 1 hour; phones/ISPs may cache old
answers for up to an hour after changes.

---

## 9. Deploying and operating

- **Normal deploy:** commit and push to `main`. `.github/workflows/deploy.yml`
  runs `npm ci` → `npm run build` → assumes the AWS role via OIDC →
  `scripts/deploy-aws.sh` (fingerprinted assets cached 1 year; pages revalidate;
  then a CloudFront invalidation of `/*`). Takes ~1–2 minutes.
  Watch: `gh run watch <id> --repo icarus-4/theblume`.
- **Manual deploy** (needs AWS login):
  `S3_BUCKET=theblume-in-website CF_DISTRIBUTION_ID=E1Z0PRVKRFFOIU bash scripts/deploy-aws.sh`
- **Changing the CloudFront function:** edit `infra/cloudfront-function.js`, then
  `aws cloudfront update-function` → `test-function` (event via `fileb://`) →
  `publish-function`.
- **Local production check:** `npm run build && npm run preview` (serves the
  real `/` base). The dev server can look half-rendered right after file changes
  — check the production preview before assuming a bug.
- **Retaking Via screenshots:** `~/.claude/skills/seo/scripts/claude-seo run capture_screenshot.py <url> --viewport desktop --output <dir>`,
  convert to WebP ≤ 1600 px wide, replace `public/via/*.webp`, keep width/height
  in `src/components/ViaShots.jsx` in sync. Skip pages that look empty (e.g. a
  jobs page with 0 jobs).
- **Changing the domain:** update `.env` `VITE_SITE_URL`, the CloudFront aliases
  + certificate, and GoDaddy DNS together.
- **Refreshing the setup zip** (optional, since the setup script always pulls
  the latest `main`):
  ```bash
  git archive --format=zip --prefix=theblume/ -o ivies-website-setup.zip HEAD
  gh release create setup-YYYY-MM-DD ivies-website-setup.zip --title "..." --notes "..."
  ```
  The `releases/latest/download/ivies-website-setup.zip` link always serves the
  newest release. The zip must never contain secrets: the repo is public.

---

## 10. Timeline of what was asked and done

**2026-10-11**
1. Created the local repo and GitHub repo `icarus-4/theblume` (later made public).
2. Owner shared the logo and brand rule (small "the", highlighted "Blume").
3. Installed `framer-motion`; installed the `ui-ux-pro-max` skill (project-level).
4. Researched motionsites.ai "Anchor AI"; built the motion-heavy single-page site
   (particle field, loader, hero, bento, AI story, LMS showcase, process,
   industries, contact). "Blume" made white instead of green on request.
5. Added the "Start a project" modal form.
6. Added welikethisone (Play listing) and Fairly (from its project folder).
7. Installed the `claude-seo` skill (user-level).
8. SEO pass + research: prerendering, meta, JSON-LD, robots/sitemap/llms.txt,
   AI development services section, FAQ.
9. Built the services hub + 11 service pages (≥ 800 words each).
10. Deployed to GitHub Pages; tried to attach theblume.in → GitHub said the domain
    was claimed by another account's Pages site (previous owner). Reverted.
11. Moved hosting to AWS (S3 + CloudFront + ACM + OIDC deploy role), kept
    isolated from other projects at the owner's request; DNS kept at GoDaddy
    (www CNAME + bare-domain forwarding). Live at www.theblume.in.
12. Contact email set to hello@theblume.in; added project website links;
    corrected FinHance copy, then **removed FinHance entirely** on request.
13. Added dashtr and LANClip; fixed reveal animations on tall lists.

**2026-10-18**
14. **Renamed theBlume → Ivies**, email hello@theivies.in, new share image.
15. Moved to **www.theivies.in** (new certificate, CloudFront alias, function
    redirect from www.theblume.in, both bare domains forward to www.theivies.in).
16. Added **Via** (via.theivies.in): first as an app card, then — on request —
    as the **main product with its own `/via/` page**, nav link, home feature.
17. Removed phone mock-ups for Via (web-only) and replaced them with **real
    screenshots** of via.theivies.in + an "Inside Via" tour.

**2026-11-30**
18. Wrote this handoff and `CLAUDE.md` for the move to a new laptop. Found Via's
    domain no longer resolving (§0).

**2026-12-01**
19. Set the project up on a Mac (`~/dev/theblume`) and added `scripts/setup.sh`,
    the macOS version of the setup script. Via was still down (same DNS problem
    as in §0).

---

## 11. Gotchas learned the hard way

- **GitHub OIDC subject:** this repo uses GitHub's immutable subject format
  (`repo:owner@ID/repo@ID:...`). An AWS trust policy with only
  `repo:icarus-4/theblume:...` fails with "Not authorized to perform
  sts:AssumeRoleWithWebIdentity".
- **Don't add `environment:` to the deploy job** — it changes the OIDC subject to
  `...:environment:<name>` and breaks the role trust.
- **`vite preview` reports `command: 'serve'`** — use `isPreview` in
  `vite.config.js` so preview mirrors production.
- **Animated split headings** must put real spaces between word masks (not
  `&nbsp;` inside them) or text extractors read "grownintointelligent".
- **GoDaddy forwarding** gets its own HTTPS certificate ~10 minutes after it is
  enabled; before that `https://<bare-domain>` fails.
- **Windows `curl` (Schannel) can't do TLS 1.3** with GoDaddy's forwarding
  servers — test with Python/browsers instead.
- **GoDaddy CNAME values** must keep their leading underscore
  (`_abc…acm-validations.aws`) or ACM validation silently never completes.
- The intro loader only plays on the home page; sub-pages render immediately.
- The repo was originally in a OneDrive folder — prefer a non-synced folder.

---

## 12. Open TODOs (owner decides)

1. ⚠️ **Via is offline** — its CloudFront distribution behind `via.theivies.in`
   no longer exists. Restore Via's hosting (separate project), or temporarily
   soften the "Open Via" links on `/via/` and the home feature.
2. **Mailbox for hello@theivies.in** (GoDaddy / Zoho / Google Workspace) — then
   add the provider's MX/SPF records in GoDaddy.
3. **Form service** for "Start a project" (e.g. Formspree): paste its endpoint in
   `FORM_ENDPOINT` in `src/content.js`.
4. **Google Search Console** for www.theivies.in (TXT verification in GoDaddy),
   submit `https://www.theivies.in/sitemap.xml`; same in **Bing Webmaster Tools**.
5. Google Business Profile, Clutch/GoodFirms listings, links from the apps'
   store pages; case studies; an About/team section.
6. When Fairly / dashtr / LANClip launch: add store links and set status to live.
7. Optional: real icons for welikethisone and LANClip (site uses drawn ones).
8. Optional: rename the GitHub repo / AWS resources from "theblume" (cosmetic,
   requires recreating hosting — not recommended).

---

## 13. How the owner likes to work

- Wants things **built, deployed and verified**, and to see progress in the
  browser pane.
- Gives requirements in stages; when they say "don't build yet", record and wait.
- Expects exact, copy-paste GoDaddy steps for any DNS change, and does those
  changes themselves.
- Values honesty: don't fabricate content; flag placeholders and unverified
  claims.
