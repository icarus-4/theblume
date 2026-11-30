#!/usr/bin/env bash
# One-time setup of the Ivies website project on a new Mac.
#
# Run it in Terminal:
#
#     bash scripts/setup.sh
#
# It checks the tools the project needs (offering to install missing ones with
# Homebrew), connects the folder to GitHub, sets the git identity, installs npm
# packages, runs a test build, optionally installs the claude-seo skill and
# prepares the AWS CLI profile.
#
# Steps that are already done are skipped, so it is safe to run again. It never
# asks for or stores passwords itself: only the Homebrew installer asks for your
# Mac password, and the GitHub and AWS sign-ins open in your browser.
# docs/HANDOFF.md section 1 has the same steps done by hand. The Windows
# version is setup.cmd / scripts/setup.ps1.
#
# Options:
#   --yes             Answer every question with its default (no prompts).
#   --skip-seo-skill  Do not offer to install the claude-seo skill.
#   --help            Show this help.

if [ -z "${BASH_VERSION:-}" ]; then
  echo 'Run this script with bash:  bash scripts/setup.sh' >&2
  exit 1
fi

# Written for the bash 3.2 that comes with macOS. Everything runs inside main(),
# so bash has read the whole script before any step can change the folder.
set -euo pipefail

REPO_URL='https://github.com/icarus-4/theblume.git'
GIT_NAME='icarus-4'
GIT_EMAIL='153011853+icarus-4@users.noreply.github.com'   # GitHub's private no-reply address
AWS_PROFILE_NAME='welikethisone'
AWS_REGION_NAME='ap-south-1'
SEO_REPO='https://github.com/AgriciDaniel/claude-seo'
SEO_TAG='v2.4.2'
SEO_COMMIT='c167521da73bf560660b1dbb0a7650f7b37b1eb5'   # what v2.4.2 pointed to when it was reviewed

ASSUME_DEFAULTS=0
SKIP_SEO=0
INTERACTIVE=0
BREW_PREFIX=''
BREW=''
TO_INSTALL=''
PROFILE=''
PROFILE_LABEL=''
PROFILE_CHANGED=0
SEO_TMP=''
trap 'if [ -n "$SEO_TMP" ]; then rm -rf "$SEO_TMP"; fi' EXIT

if [ -t 1 ]; then
  GREEN=$'\033[32m'; YELLOW=$'\033[33m'; CYAN=$'\033[36m'; RESET=$'\033[0m'
else
  GREEN=''; YELLOW=''; CYAN=''; RESET=''
fi

step()      { printf '\n%s==> %s%s\n' "$GREEN" "$1" "$RESET"; }
info()      { printf '    %s\n' "$1"; }
attention() { printf '    %s! %s%s\n' "$YELLOW" "$1" "$RESET"; }
fail()      { printf '\n%sSetup stopped: %s%s\n' "$YELLOW" "$1" "$RESET" >&2; exit 1; }
has()       { command -v "$1" >/dev/null 2>&1; }

# confirm QUESTION yes|no: asks a yes/no question; an empty answer means the
# default, and closed input (Ctrl-D) means no.
confirm() {
  local default=$2 hint='[y/N]' answer=''
  if [ "$default" = yes ]; then hint='[Y/n]'; fi
  if [ "$ASSUME_DEFAULTS" = 1 ]; then
    info "$1 $hint $default"
  elif ! read -r -p "    $1 $hint " answer; then
    printf '\n'
    return 1
  fi
  case "$answer" in
    '') if [ "$default" = yes ]; then return 0; else return 1; fi ;;
    [Yy]|[Yy][Ee][Ss]) return 0 ;;
    *) return 1 ;;
  esac
}

# add_to_profile LINE MARKER WHY: adds LINE to the shell profile, unless a line
# containing MARKER is already there.
add_to_profile() {
  if [ -f "$PROFILE" ] && grep -qF -- "$2" "$PROFILE"; then return 0; fi
  printf '\n# %s (added by scripts/setup.sh)\n%s\n' "$3" "$1" >> "$PROFILE"
  info "Added to $PROFILE_LABEL:  $1"
  PROFILE_CHANGED=1
}

# check_formula FORMULA NAME NEED DEFAULT: reports a Homebrew formula and, if it
# is missing, asks whether to install it.
check_formula() {
  local version
  version=$("$BREW" list --versions "$1" 2>/dev/null || true)
  if [ -n "$version" ]; then
    info "ok       $2 (${version#"$1 "})"
  else
    attention "missing  $2 ($3)"
    if confirm "Install $2 with Homebrew now?" "$4"; then TO_INSTALL="$TO_INSTALL $1"; fi
  fi
}

# Lets git push to GitHub with the GitHub CLI's sign-in.
connect_git_to_gh() {
  if git config --global --get-all credential.https://github.com.helper 2>/dev/null | grep -q 'gh auth git-credential'; then
    info 'git already pushes with the GitHub CLI sign-in.'
  else
    gh auth setup-git --hostname github.com
    info 'git now pushes with the GitHub CLI sign-in.'
  fi
}

# install_seo_skill PYTHON: installs the reviewed claude-seo release with its own
# installer, building the skill's Python environment with PYTHON.
install_seo_skill() {
  SEO_TMP=$(mktemp -d)
  git -c advice.detachedHead=false clone --quiet --depth 1 --branch "$SEO_TAG" "$SEO_REPO" "$SEO_TMP/claude-seo"
  if [ "$(git -C "$SEO_TMP/claude-seo" rev-parse HEAD)" != "$SEO_COMMIT" ]; then
    fail "claude-seo $SEO_TAG no longer points to the commit that was reviewed, so it was not installed. Ask Claude to review the new version first."
  fi
  if ! (cd "$SEO_TMP" && CLAUDE_SEO_PYTHON="$1" bash "$SEO_TMP/claude-seo/install.sh"); then
    fail 'The claude-seo installer failed (see above).'
  fi
  rm -rf "$SEO_TMP"
  SEO_TMP=''
}

# The skill's Python environment only works with the Python version that built
# it, so every new Terminal (and Claude) is pointed at that version.
check_seo_skill() {
  local seo_dir="$HOME/.claude/skills/seo" built_with python
  built_with=$(sed -n 's/.*"python": *"\([0-9][0-9.]*\)".*/\1/p' "$seo_dir/runtime-state.json" 2>/dev/null || true)
  python="$BREW_PREFIX/bin/python$built_with"
  if [ -n "$built_with" ] && [ -x "$python" ]; then
    add_to_profile "export CLAUDE_SEO_PYTHON=$python" 'CLAUDE_SEO_PYTHON=' "Python for the claude-seo skill (its environment is built on $built_with)"
    if [ -z "${CLAUDE_SEO_PYTHON:-}" ]; then export CLAUDE_SEO_PYTHON="$python"; fi
  fi
  if "$seo_dir/scripts/claude-seo" doctor 2>&1 | sed 's/^/    /'; then
    info 'Check it any time with:  ~/.claude/skills/seo/scripts/claude-seo doctor'
  else
    attention 'claude-seo doctor found a problem (see above). Running its installer again usually fixes it.'
  fi
}

main() {
  local arg
  for arg in "$@"; do
    case "$arg" in
      -y|--yes) ASSUME_DEFAULTS=1 ;;
      --skip-seo-skill) SKIP_SEO=1 ;;
      -h|--help) awk 'NR > 1 && /^#/ { sub(/^# ?/, ""); print; next } NR > 1 { exit }' "${BASH_SOURCE[0]}"; return 0 ;;
      *) fail "Unknown option: $arg (see --help)" ;;
    esac
  done

  if [ -t 0 ]; then INTERACTIVE=1; fi
  if [ "$INTERACTIVE" = 0 ] && [ "$ASSUME_DEFAULTS" = 0 ]; then
    fail 'This script asks questions: run it in Terminal, or add --yes to accept every default.'
  fi
  [ "$(uname -s)" = Darwin ] || fail 'This script is for macOS. On Windows, double-click setup.cmd instead.'

  local project_root
  project_root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)
  cd "$project_root"
  [ -f package.json ] || fail "package.json not found in $project_root. Keep this script in the project's scripts folder."

  case "$(basename "${SHELL:-/bin/zsh}")" in
    bash) PROFILE="$HOME/.bash_profile" ;;
    *)    PROFILE="$HOME/.zprofile" ;;
  esac
  # shellcheck disable=SC2088 # shown to the user, not expanded
  PROFILE_LABEL="~/$(basename "$PROFILE")"

  printf '\n%sIvies website: new Mac setup%s\n' "$CYAN" "$RESET"
  info "Project folder: $project_root"

  case "$project_root/" in
    "$HOME/Desktop/"*|"$HOME/Documents/"*|"$HOME/Library/Mobile Documents/"*|"$HOME/Library/CloudStorage/"*|*/Dropbox/*|*/OneDrive*/*)
      attention 'This folder may be synced by iCloud, Dropbox, OneDrive or Google Drive. Sync can corrupt the .git folder.'
      attention 'Better: move it to a folder like ~/dev/theblume and run setup again.'
      confirm 'Continue here anyway?' no || fail 'Move the folder out of the synced location, then run setup again.'
      ;;
  esac

  # -------------------------------------------------------------- tools
  step 'Checking the tools this project needs'
  if [ "$(sysctl -n sysctl.proc_translated 2>/dev/null || true)" = 1 ]; then
    fail 'Terminal is running in Intel mode (Rosetta). In Finder, select Applications > Utilities > Terminal, choose File > Get Info, untick "Open using Rosetta", then run setup again.'
  fi
  if [ "$(uname -m)" = arm64 ]; then
    BREW_PREFIX=/opt/homebrew
    info 'Mac with Apple silicon'
  else
    BREW_PREFIX=/usr/local
    info 'Mac with an Intel processor'
  fi

  if xcode-select -p >/dev/null 2>&1; then
    info 'ok       Xcode Command Line Tools'
  else
    attention 'missing  Xcode Command Line Tools (required: they include git and what Homebrew needs)'
    if [ "$INTERACTIVE" = 1 ] && confirm 'Open their installer now? (a macOS window asks you to confirm)' yes; then
      xcode-select --install || true
    else
      info 'Run:  xcode-select --install'
    fi
    fail 'Finish installing the Command Line Tools, then run setup again.'
  fi

  BREW="$BREW_PREFIX/bin/brew"
  if [ ! -x "$BREW" ]; then
    attention 'missing  Homebrew (required: it installs the other tools)'
    if [ "$INTERACTIVE" = 1 ] && confirm 'Install Homebrew now with the official installer from brew.sh? (it asks for your Mac password)' yes; then
      /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
    else
      info 'Install it with the command from https://brew.sh (it asks for your Mac password):'
      # shellcheck disable=SC2016 # printed for the user to run, not run here
      info '  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"'
      fail 'Install Homebrew, then run setup again.'
    fi
    [ -x "$BREW" ] || fail "Homebrew is not at $BREW. Open a new Terminal window and run setup again."
  fi
  eval "$("$BREW" shellenv)"
  add_to_profile "eval \"\$($BREW shellenv)\"" 'brew shellenv' 'Homebrew'
  info "ok       $("$BREW" --version | sed -n 1p)"

  # Python is only needed for the claude-seo skill, so it defaults to yes when
  # the skill will be offered.
  local python_default=no
  if [ "$SKIP_SEO" = 0 ] && [ ! -f "$HOME/.claude/skills/seo/SKILL.md" ]; then python_default=yes; fi
  TO_INSTALL=''
  check_formula git         'Git'         "recommended, newer than Apple's git" yes
  check_formula node@24     'Node.js 24'  'required (the deploy uses Node 24)'  yes
  check_formula gh          'GitHub CLI'  'recommended, to push changes'        yes
  check_formula awscli      'AWS CLI v2'  'optional, only for AWS changes'      no
  check_formula python@3.13 'Python 3.13' 'for the claude-seo skill'            "$python_default"
  if [ -n "$TO_INSTALL" ]; then
    info "Installing:$TO_INSTALL"
    # shellcheck disable=SC2086 # one word per formula
    "$BREW" install $TO_INSTALL
  fi

  # node@24 is keg-only: Homebrew does not put it on PATH by itself.
  local node_bin="$BREW_PREFIX/opt/node@24/bin"
  if [ -x "$node_bin/node" ]; then
    export PATH="$node_bin:$PATH"
    add_to_profile "export PATH=\"$node_bin:\$PATH\"" 'opt/node@24/bin' 'Node.js 24 from Homebrew'
  fi
  has git || fail 'Git is required. Install it (brew install git) and run setup again.'
  has node || fail 'Node.js is required. Install it (brew install node@24) and run setup again.'
  local node_version node_major node_minor
  node_version=$(node -p 'process.versions.node')
  node_major=${node_version%%.*}
  node_minor=${node_version#*.}
  node_minor=${node_minor%%.*}
  if [ "$node_major" -lt 22 ] || { [ "$node_major" -eq 22 ] && [ "$node_minor" -lt 12 ]; }; then
    fail "Node.js $node_version is too old. The site needs Node 22.12 or newer (Node 24 recommended)."
  fi
  info "Using Node.js $node_version"
  if [ -d /Applications/Claude.app ] || [ -d "$HOME/Applications/Claude.app" ]; then
    info 'ok       Claude desktop app'
  else
    info 'Also install the Claude desktop app (claude.ai/download) if it is not installed yet.'
  fi

  # -------------------------------------------------------------- git
  step 'Connecting this folder to GitHub'
  if [ -e .git ]; then
    info 'Already a git repository, leaving it as it is.'
  else
    info "Fetching the latest version from $REPO_URL"
    git init --quiet -b main
    git remote add origin "$REPO_URL"
    git fetch --quiet origin main
    # A zip has no history: match the folder exactly to the latest main on GitHub.
    git reset --quiet --hard origin/main
    git branch --quiet --set-upstream-to=origin/main main
    local leftovers
    leftovers=$(git status --porcelain)
    if [ -n "$leftovers" ]; then
      attention 'These files are no longer on GitHub (left over from the zip); you can delete them:'
      printf '%s\n' "$leftovers" | sed 's/^/      /'
    fi
    info 'Done: this folder now tracks github.com/icarus-4/theblume, branch main.'
  fi
  git config user.name "$GIT_NAME"
  git config user.email "$GIT_EMAIL"
  info "Commits use the name $GIT_NAME and GitHub's no-reply email (your real email stays private)."

  # -------------------------------------------------------------- GitHub sign-in
  step 'GitHub sign-in (needed to push; a push to main deploys the site)'
  if ! has gh; then
    attention 'GitHub CLI is not installed. Install it later to push:  brew install gh'
  elif gh auth status --hostname github.com >/dev/null 2>&1; then
    local account
    account=$(gh auth status --hostname github.com 2>&1 | sed -n 's/.*Logged in to github.com account \([^ ]*\).*/\1/p' | sed -n 1p)
    info "Already signed in to GitHub${account:+ as $account}."
    connect_git_to_gh
  elif [ "$INTERACTIVE" = 1 ] && confirm 'Sign in to GitHub now? (opens your browser; use the icarus-4 account)' yes; then
    if gh auth login --hostname github.com --git-protocol https --web; then
      connect_git_to_gh
    else
      attention 'GitHub sign-in did not finish. Later, run:  gh auth login --web   and then   gh auth setup-git'
    fi
  else
    info 'Later, run:  gh auth login --hostname github.com --git-protocol https --web'
    info 'and then:    gh auth setup-git'
  fi

  # -------------------------------------------------------------- npm
  step 'Installing npm packages (npm ci)'
  npm ci --no-audit --no-fund
  if confirm 'Build the site once to check everything works? (takes under a minute)' yes; then
    step 'Test build (npm run build)'
    npm run build
    info 'Build OK: the prerendered pages are in dist/'
  fi

  # -------------------------------------------------------------- Claude skills
  step 'Claude skills'
  info 'ui-ux-pro-max: included in this repo (.claude/skills), nothing to do.'
  local seo_python="$BREW_PREFIX/bin/python3.13"
  if [ -f "$HOME/.claude/skills/seo/SKILL.md" ]; then
    info 'seo (claude-seo): already installed.'
  elif [ "$SKIP_SEO" = 1 ]; then
    info 'seo (claude-seo): skipped.'
  elif [ ! -x "$seo_python" ]; then
    attention 'seo (claude-seo) needs Python 3.13. Install it (brew install python@3.13), then run setup again.'
  elif confirm "Install the claude-seo skill $SEO_TAG? (third-party, MIT licence, $SEO_REPO; about 1.2 GB incl. Chromium)" yes; then
    install_seo_skill "$seo_python"
  fi
  if [ -f "$HOME/.claude/skills/seo/SKILL.md" ]; then
    check_seo_skill
  fi

  # -------------------------------------------------------------- AWS
  step 'AWS CLI profile (only for infrastructure changes; normal deploys run on GitHub)'
  if has aws; then
    local region arn
    region=$(aws configure get region --profile "$AWS_PROFILE_NAME" 2>/dev/null || true)
    if [ -n "$region" ]; then
      info "Profile '$AWS_PROFILE_NAME' already set up (region $region)."
    else
      aws configure set region "$AWS_REGION_NAME" --profile "$AWS_PROFILE_NAME"
      info "Created profile '$AWS_PROFILE_NAME' with region $AWS_REGION_NAME."
    fi
    if arn=$(aws sts get-caller-identity --profile "$AWS_PROFILE_NAME" --query Arn --output text 2>/dev/null); then
      info 'Already signed in to AWS.'
      case "$arn" in
        *:root) attention 'Signed in as the AWS root user. Safer: sign this profile in with an IAM or Identity Center admin user.' ;;
      esac
    elif [ "$INTERACTIVE" = 1 ] && confirm 'Sign in to AWS now? (opens your browser; you can do it later)' no; then
      aws login --profile "$AWS_PROFILE_NAME" || attention "AWS sign-in did not finish. Later, run:  aws login --profile $AWS_PROFILE_NAME"
    else
      info "Later, run:  aws login --profile $AWS_PROFILE_NAME"
    fi
  else
    info 'AWS CLI not installed; skip this unless you need to change AWS resources.'
  fi

  # -------------------------------------------------------------- done
  step 'Versions'
  info "git      $(git --version | sed 's/^git version //')"
  info "node     $(node -v)   (npm $(npm -v))"
  if has gh; then info "gh       $(gh --version | sed -n 's/^gh version \([^ ]*\).*/\1/p')"; fi
  if has aws; then info "aws      $(aws --version 2>&1 | sed -n 's/^aws-cli\/\([^ ]*\).*/\1/p')"; fi
  if [ -x "$seo_python" ]; then info "python   $("$seo_python" --version 2>&1 | sed 's/^Python //')"; fi

  step 'All set'
  info 'Run the site locally:   npm run dev    (then open http://localhost:5173)'
  info 'Open this folder in the Claude desktop app (Code tab) and say:'
  info '    Read docs/HANDOFF.md and continue.'
  info 'Publishing a change = push to main on GitHub; the GitHub Action deploys it to AWS.'
  if [ "$PROFILE_CHANGED" = 1 ]; then
    attention "$PROFILE_LABEL changed: open a new Terminal window and restart the Claude app so they pick it up."
  fi
  printf '\n'
}

main "$@"; exit
