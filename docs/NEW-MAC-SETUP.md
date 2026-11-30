# Setting up on a Mac: prompt for Claude

1. Install the Claude desktop app on the Mac.
2. Open the Code tab in your home folder.
3. Paste the prompt below. Use the copy button on the code block.

Claude does the work itself. It stops and tells you exactly what to do when a step needs you: your Mac password, browser sign-ins, or a macOS pop-up.

```text
Set up my company website project "Ivies" on this Mac so it is fully working,
exactly like on my old Windows laptop.

About the project:
- It is a Vite + React site.
- The repo is https://github.com/icarus-4/theblume (public).
- It is live at https://www.theivies.in/.
- GitHub Actions deploys it to AWS on every push to main.

Work step by step and run the commands yourself. Stop and tell me exactly what
to do whenever a step needs me: my Mac password/sudo, a browser sign-in, or a
macOS permission pop-up. Never type passwords, codes or keys for me, and never
put secrets or my personal email in the repo (it is public).

1. TOOLS
   - Check whether this Mac is Apple Silicon or Intel.
   - Xcode Command Line Tools: check with `xcode-select -p`. If they are missing,
     tell me to run `xcode-select --install`.
   - Homebrew: if it is missing, give me the official install command to run
     myself. It needs my password. Then add brew to PATH the way the installer
     says.
   - With brew install: git, node@24 (CI uses Node 24), gh, awscli and
     python@3.13.
   - node@24 is keg-only, so add it to PATH in ~/.zprofile so that `node -v`
     shows v24.x in new terminals.
   - Show me all the versions when done.

2. GET THE CODE
   - Clone into ~/dev/theblume. Do NOT use Desktop or Documents if iCloud
     syncs them: sync can corrupt .git.
   - GitHub sign-in: run `gh auth login --hostname github.com --git-protocol https --web`.
     I will finish it in the browser with my account icarus-4. Then run
     `gh auth setup-git`.
   - Inside the repo, set the git identity:
       git config user.name "icarus-4"
       git config user.email "153011853+icarus-4@users.noreply.github.com"
     That email is GitHub's private no-reply address. Never use my real email.
   - Switch your working folder to ~/dev/theblume.

3. READ THE PROJECT DOCS BEFORE CHANGING ANYTHING
   - CLAUDE.md has my rules and must always be followed.
   - docs/HANDOFF.md has the full history, every decision, and the AWS and DNS
     setup.
   - setup.cmd and scripts/setup.ps1 are Windows-only. Do not run them here;
     do their steps the Mac way.

4. INSTALL AND VERIFY THE SITE
   - Run `npm ci`.
   - Run `npm run build`. It must print "prerendered 14 pages for
     https://www.theivies.in/", and every service page in the word table must
     be at least 800.
   - Start the "theblume-preview" server from .claude/launch.json and open it
     in your browser. Check that these load with no console errors:
       - the home page
       - /via/
       - /services/
       - one service page
   - Then check that "theblume-dev" (npm run dev, http://localhost:5173)
     works too.
   - Stop the servers when done.

5. CLAUDE SKILLS
   - ui-ux-pro-max is already in the repo (.claude/skills), so there is
     nothing to do.
   - Install the user-level claude-seo skill v2.4.2 (MIT licence,
     https://github.com/AgriciDaniel/claude-seo):
       - Clone tag v2.4.2 into a temp folder.
       - Tell me briefly what install.sh will do and wait for my OK.
       - Run `bash install.sh`.
       - Check it with `~/.claude/skills/seo/scripts/claude-seo doctor`.
       - Tell me if I need to restart Claude for the skill to appear.

6. AWS
   You only need this for infrastructure changes. Normal deploys run on GitHub.
   - Run `aws configure set region ap-south-1 --profile welikethisone`.
   - Ask me to run `aws login --profile welikethisone` (a browser sign-in).
     Then check with `aws sts get-caller-identity --profile welikethisone`.
   - Read-only check: confirm that CloudFront distribution E1Z0PRVKRFFOIU and
     S3 bucket theblume-in-website exist.
   - Do NOT change anything in AWS. The account also hosts my other projects:
     never touch anything that is not named theblume-* or tagged
     Project=theblume.

7. HEALTH CHECK (read-only)
   - `gh run list --repo icarus-4/theblume --limit 3`: the latest "Deploy to
     AWS" run should be a success.
   - https://www.theivies.in/ should return 200.
   - https://www.theblume.in/ should 301 to https://www.theivies.in/.
   - Check whether https://via.theivies.in/ is back up. It was down on
     2026-11-30 because its DNS pointed to a deleted CloudFront distribution.
     It is a separate project: just report its status, don't fix it.

8. MEMORY
   Save a few short memories for future sessions on this Mac:
   - who I am
   - that CLAUDE.md and docs/HANDOFF.md hold the rules and the history
   - where the project lives
   Point to those files instead of copying them.

9. CHANGES
   - Don't commit or push anything unless a file really has to change for the
     Mac.
   - If something does, follow CLAUDE.md: build, check in the browser, commit,
     push (that deploys), verify the live site.
   - You may offer to add a macOS version of the setup script (scripts/setup.sh),
     but ask me first.

Finish with a short report covering:
- the installed tools and their versions
- what works
- anything I still have to do myself
- the status of the live site and of Via
```
