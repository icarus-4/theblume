# Ivies

Website for **Ivies** (formerly theBlume) — an AI development and software
company. Live at <https://www.theivies.in/> (www.theblume.in redirects there).

A motion-driven React site (Vite, framer-motion, three.js particle field, Lenis
smooth scrolling) with a home page, a product page for Via (`/via/`), a
services hub and 11 dedicated service pages. Every page is prerendered to static HTML at build time so search
engines and AI crawlers can read it without running JavaScript.

## Handoff

Full project history, decisions, infrastructure and new-machine setup:
[`docs/HANDOFF.md`](docs/HANDOFF.md). Rules for Claude: [`CLAUDE.md`](CLAUDE.md).

## Set up on a new PC

Download
[`ivies-website-setup.zip`](https://github.com/icarus-4/theblume/releases/latest/download/ivies-website-setup.zip)
from Releases. Unblock it (right-click → Properties), extract it outside OneDrive
and double-click `setup.cmd`. It installs what's missing, connects the folder to
GitHub, runs `npm ci` and a test build. Details are in [`docs/HANDOFF.md`](docs/HANDOFF.md) §1.

On a Mac, clone the repo to `~/dev/theblume` and run `bash scripts/setup.sh` in
Terminal (details in [`docs/NEW-MAC-SETUP.md`](docs/NEW-MAC-SETUP.md)), or paste
the prompt from that file into Claude.

## Develop

```bash
npm install
npm run dev        # http://localhost:5173
```

## Build

```bash
npm run build      # client build → server render → per-page HTML in dist/
npm run preview    # serve dist/ exactly as it will be deployed
```

`npm run build` also writes `sitemap.xml`, `robots.txt` and `llms.txt`.

## Where things live

| What | File |
|---|---|
| Home page copy, FAQs, apps | `src/content.js` |
| Service page content | `src/services-data.js` |
| Via product page content and prices | `src/via-data.js` |
| Per-page titles, meta tags, JSON-LD | `src/seo.js` |
| Site URL (canonical, sitemap, Open Graph) | `.env` → `VITE_SITE_URL` |

## Hosting

The site is hosted on AWS (S3 + CloudFront, account resources tagged
`Project=theblume` from the original name, isolated from other projects). DNS
for `theivies.in` and the old `theblume.in` stays at GoDaddy: each `www` is a
CNAME to CloudFront, and each bare domain forwards to `https://www.theivies.in`.
A CloudFront function (`infra/cloudfront-function.js`) 301-redirects
`www.theblume.in` to the same path on `www.theivies.in` and serves clean URLs. If the domain ever changes, update `VITE_SITE_URL`
and the CloudFront alternate domain names together.

## Deploy

Every push to `main` builds the site and publishes it to S3/CloudFront via
`.github/workflows/deploy.yml`, using GitHub OIDC (no stored AWS keys). The
`theblume-github-deploy` role can only write to the site bucket and refresh
its CDN. Manual deploy after `npm run build`:

```bash
S3_BUCKET=theblume-in-website CF_DISTRIBUTION_ID=E1Z0PRVKRFFOIU bash scripts/deploy-aws.sh
```
