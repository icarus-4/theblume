<#
.SYNOPSIS
  One-time setup of the Ivies website project on a new Windows PC.

.DESCRIPTION
  Easiest: double-click setup.cmd in the project folder. Or run:

    powershell -ExecutionPolicy Bypass -File .\scripts\setup.ps1

  It checks the tools the project needs (offering to install missing ones with
  winget), connects the folder to GitHub and updates it to the latest main,
  installs npm packages, sets the git identity, runs a test build, optionally
  installs the claude-seo skill and prepares the AWS CLI profile.

  Steps that are already done are skipped, so it is safe to run again.
  It never asks for or stores passwords: GitHub and AWS sign-ins open in your
  browser. docs/HANDOFF.md section 1 has the same steps done by hand.

.PARAMETER Yes
  Answer every question with its default (no prompts).

.PARAMETER SkipSeoSkill
  Do not offer to install the claude-seo skill.
#>
[CmdletBinding()]
param(
  [switch]$Yes,
  [switch]$SkipSeoSkill
)

$ErrorActionPreference = 'Stop'
$ProjectRoot = Split-Path -Parent $PSScriptRoot
Set-Location $ProjectRoot

$RepoUrl    = 'https://github.com/icarus-4/theblume.git'
$GitName    = 'icarus-4'
$GitEmail   = '153011853+icarus-4@users.noreply.github.com'   # GitHub's private no-reply address
$AwsProfile = 'welikethisone'
$AwsRegion  = 'ap-south-1'
$SeoRepo    = 'https://github.com/AgriciDaniel/claude-seo'
$SeoTag     = 'v2.4.2'

function Write-Step([string]$Text) { Write-Host ''; Write-Host "==> $Text" -ForegroundColor Green }
function Write-Info([string]$Text) { Write-Host "    $Text" }
function Write-Attention([string]$Text) { Write-Host "    ! $Text" -ForegroundColor Yellow }

function Confirm-Choice([string]$Question, [bool]$Default = $true) {
  if ($Yes) { return $Default }
  $hint = if ($Default) { '[Y/n]' } else { '[y/N]' }
  $answer = Read-Host "    $Question $hint"
  if ([string]::IsNullOrWhiteSpace($answer)) { return $Default }
  return ($answer.Trim() -match '^(y|yes)$')
}

function Test-Command([string]$Name) {
  return [bool](Get-Command $Name -ErrorAction SilentlyContinue)
}

# The Microsoft Store "python" alias is a stub, not a real Python.
function Test-Python {
  $cmd = Get-Command python -ErrorAction SilentlyContinue
  return [bool]($cmd -and $cmd.Source -notlike '*\WindowsApps\*')
}

function Update-SessionPath {
  $machine = [Environment]::GetEnvironmentVariable('Path', 'Machine')
  $user = [Environment]::GetEnvironmentVariable('Path', 'User')
  $env:Path = "$machine;$user"
}

# Runs a program and stops the script if it fails.
function Invoke-Checked([string]$Exe, [string[]]$Arguments) {
  & $Exe @Arguments
  if ($LASTEXITCODE -ne 0) { throw "'$Exe $($Arguments -join ' ')' failed (exit code $LASTEXITCODE)." }
}

# Runs a program quietly and returns whether it succeeded plus its output.
function Get-NativeResult([string]$Exe, [string[]]$Arguments) {
  $previous = $ErrorActionPreference
  $ErrorActionPreference = 'Continue'
  try { $out = & $Exe @Arguments 2>$null } finally { $ErrorActionPreference = $previous }
  return [pscustomobject]@{ Ok = ($LASTEXITCODE -eq 0); Text = (($out | Out-String).Trim()) }
}

if (-not (Test-Path (Join-Path $ProjectRoot 'package.json'))) {
  throw "package.json not found in $ProjectRoot. Keep this script in the project's scripts folder."
}

Write-Host ''
Write-Host 'Ivies website: new machine setup' -ForegroundColor Cyan
Write-Info "Project folder: $ProjectRoot"

if ($ProjectRoot -match 'OneDrive') {
  Write-Attention 'This folder is inside OneDrive. OneDrive sync can corrupt the .git folder.'
  Write-Attention 'Better: move it to a folder like C:\dev\theblume and run setup again.'
  if (-not (Confirm-Choice 'Continue here anyway?' $false)) { exit 1 }
}

# ---------------------------------------------------------------- tools
Write-Step 'Checking the tools this project needs'
$tools = @(
  @{ Cmd = 'git';    Name = 'Git';           Id = 'Git.Git';            Need = 'required' },
  @{ Cmd = 'node';   Name = 'Node.js LTS';   Id = 'OpenJS.NodeJS.LTS';  Need = 'required' },
  @{ Cmd = 'gh';     Name = 'GitHub CLI';    Id = 'GitHub.cli';         Need = 'recommended, to push changes' },
  @{ Cmd = 'aws';    Name = 'AWS CLI v2';    Id = 'Amazon.AWSCLI';      Need = 'optional, only for AWS changes' },
  @{ Cmd = 'python'; Name = 'Python 3';      Id = 'Python.Python.3.13'; Need = 'optional, for the claude-seo skill' }
)
$hasWinget = Test-Command 'winget'
foreach ($tool in $tools) {
  $present = if ($tool.Cmd -eq 'python') { Test-Python } else { Test-Command $tool.Cmd }
  if ($present) { Write-Info "ok       $($tool.Name)"; continue }
  Write-Attention "missing  $($tool.Name) ($($tool.Need))"
  $installByDefault = -not $tool.Need.StartsWith('optional')
  if ($hasWinget -and (Confirm-Choice "Install $($tool.Name) with winget now?" $installByDefault)) {
    & winget install --id $tool.Id --exact --source winget
    Update-SessionPath
  } elseif (-not $hasWinget) {
    Write-Info "Install it from the web (winget id: $($tool.Id))."
  }
}

if (-not (Test-Command 'git') -or -not (Test-Command 'node')) {
  throw 'Git and Node.js are required. Install them (or open a new window if you just did) and run setup again.'
}
$nodeVersion = (& node -v).Trim().TrimStart('v')
$nodeParts = $nodeVersion.Split('.')
if ([int]$nodeParts[0] -lt 22 -or ([int]$nodeParts[0] -eq 22 -and [int]$nodeParts[1] -lt 12)) {
  throw "Node.js $nodeVersion is too old. The site needs Node 22.12 or newer (Node 24 LTS recommended)."
}
Write-Info "Node.js $nodeVersion"
Write-Info 'Also install the Claude desktop app (claude.ai/download) if it is not installed yet.'

# ---------------------------------------------------------------- git
Write-Step 'Connecting this folder to GitHub'
if (Test-Path (Join-Path $ProjectRoot '.git')) {
  Write-Info 'Already a git repository, leaving it as it is.'
} else {
  Write-Info "Fetching the latest version from $RepoUrl"
  Invoke-Checked git @('init', '--quiet', '-b', 'main')
  Invoke-Checked git @('remote', 'add', 'origin', $RepoUrl)
  Invoke-Checked git @('fetch', '--quiet', 'origin', 'main')
  # A zip has no history: match the folder exactly to the latest main on GitHub.
  Invoke-Checked git @('reset', '--quiet', '--hard', 'origin/main')
  Invoke-Checked git @('branch', '--quiet', '--set-upstream-to=origin/main', 'main')
  $leftovers = Get-NativeResult git @('status', '--porcelain')
  if ($leftovers.Text) {
    Write-Attention 'These files are no longer on GitHub (left over from the zip); you can delete them:'
    $leftovers.Text -split "`r?`n" | ForEach-Object { Write-Info $_ }
  }
  Write-Info 'Done: this folder now tracks github.com/icarus-4/theblume, branch main.'
}
Invoke-Checked git @('config', 'user.name', $GitName)
Invoke-Checked git @('config', 'user.email', $GitEmail)
Write-Info "Commits use the name $GitName and GitHub's no-reply email (your real email stays private)."

# ---------------------------------------------------------------- GitHub sign-in
Write-Step 'GitHub sign-in (needed to push; a push to main deploys the site)'
if (Test-Command 'gh') {
  if ((Get-NativeResult gh @('auth', 'status')).Ok) {
    Write-Info 'Already signed in to GitHub.'
  } elseif (Confirm-Choice 'Sign in to GitHub now? (opens your browser; use the icarus-4 account)' $true) {
    & gh auth login --hostname github.com --git-protocol https --web
    if ($LASTEXITCODE -eq 0) { Invoke-Checked gh @('auth', 'setup-git') }
  } else {
    Write-Info 'Later, run:  gh auth login   and then   gh auth setup-git'
  }
} else {
  Write-Attention 'GitHub CLI is not installed. Install it later to push: winget install GitHub.cli'
}

# ---------------------------------------------------------------- npm
Write-Step 'Installing npm packages (npm ci)'
Invoke-Checked 'npm.cmd' @('ci', '--no-audit', '--no-fund')

if (Confirm-Choice 'Build the site once to check everything works? (about a minute)' $true) {
  Write-Step 'Test build (npm run build)'
  Invoke-Checked 'npm.cmd' @('run', 'build')
  Write-Info 'Build OK: the prerendered pages are in dist\'
}

# ---------------------------------------------------------------- Claude skills
Write-Step 'Claude skills'
Write-Info 'ui-ux-pro-max: included in this repo (.claude\skills), nothing to do.'
$seoSkill = Join-Path $HOME '.claude\skills\seo\SKILL.md'
if (Test-Path $seoSkill) {
  Write-Info 'seo (claude-seo): already installed.'
} elseif ($SkipSeoSkill) {
  Write-Info 'seo (claude-seo): skipped.'
} elseif (-not (Test-Python)) {
  Write-Attention 'seo (claude-seo) needs Python 3.10 or newer. Install Python, then run setup again.'
} elseif (Confirm-Choice "Install the claude-seo skill $SeoTag? (third-party, MIT licence, $SeoRepo; several hundred MB incl. Chromium)" $true) {
  $seoParent = $env:TEMP
  $seoDir = Join-Path $seoParent "claude-seo-$SeoTag"
  if (-not (Test-Path $seoDir)) {
    Invoke-Checked git @('clone', '--quiet', '--depth', '1', '--branch', $SeoTag, $SeoRepo, $seoDir)
  }
  Push-Location $seoParent
  try {
    Invoke-Checked 'powershell.exe' @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', (Join-Path $seoDir 'install.ps1'))
  } finally { Pop-Location }
  Write-Info 'Installed. Check it any time with:  ~\.claude\skills\seo\scripts\claude-seo doctor'
}

# ---------------------------------------------------------------- AWS
Write-Step 'AWS CLI profile (only for infrastructure changes; normal deploys run on GitHub)'
if (Test-Command 'aws') {
  $region = Get-NativeResult aws @('configure', 'get', 'region', '--profile', $AwsProfile)
  if ($region.Ok -and $region.Text) {
    Write-Info "Profile '$AwsProfile' already set up (region $($region.Text))."
  } else {
    Invoke-Checked aws @('configure', 'set', 'region', $AwsRegion, '--profile', $AwsProfile)
    Write-Info "Created profile '$AwsProfile' with region $AwsRegion."
  }
  if (Confirm-Choice "Sign in to AWS now? (opens your browser; you can do it later)" $false) {
    & aws login --profile $AwsProfile
  } else {
    Write-Info "Later, run:  aws login --profile $AwsProfile"
  }
} else {
  Write-Info 'AWS CLI not installed; skip this unless you need to change AWS resources.'
}

# ---------------------------------------------------------------- done
Write-Step 'All set'
Write-Info 'Run the site locally:   npm run dev    (then open http://localhost:5173)'
Write-Info 'Open this folder in the Claude desktop app (Code tab) and say:'
Write-Info '    Read docs/HANDOFF.md and continue.'
Write-Info 'Publishing a change = push to main on GitHub; the GitHub Action deploys it to AWS.'
Write-Host ''
