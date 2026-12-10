# agent-rules for Windows (PowerShell 5.1+). No admin rights needed: uses directory junctions, not symlinks.
# Run without changing the machine's execution policy:
#   powershell -NoProfile -ExecutionPolicy Bypass -File .\agent-rules.ps1 install [-DryRun]
#   ... -File .\agent-rules.ps1 status         show how each tool is wired and which extensions are on
#   ... -File .\agent-rules.ps1 ext list | ext enable <name> | ext disable <name> | ext update
#   ... -File .\agent-rules.ps1 link <file>     copy core.md to <file> (file symlinks need admin on Windows; re-run after updates)
param(
  [Parameter(Position = 0)][string]$Command,
  [Parameter(Position = 1)][string]$Sub,
  [Parameter(Position = 2)][string]$Name,
  [switch]$DryRun
)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version 2

# The script may be launched through the ~/.agent-rules junction; $PSScriptRoot keeps that path, but link
# comparisons and junction targets need the real directory. Resolve reparse points before anything uses $Repo.
$Repo = $PSScriptRoot
$ri = Get-Item -LiteralPath $Repo -Force
for ($depth = 0; ($ri.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0 -and $depth -lt 8; $depth++) {
  $ri = Get-Item -LiteralPath @($ri.Target)[0] -Force
}
$Repo = $ri.FullName
$HomeLink = Join-Path $HOME '.agent-rules'
$Local    = Join-Path $Repo 'local'
$Manifest = Join-Path $Repo 'extensions\upstream.tsv'
$Defaults = Join-Path $Repo 'extensions\defaults'

# Kilo's config location on Windows is not verified; both candidates are checked.
$Harnesses = @(
  @{ Name = 'claude'; Config = (Join-Path $HOME '.claude');        Skills = (Join-Path $HOME '.claude\skills') },
  @{ Name = 'kilo';   Config = (Join-Path $HOME '.config\kilo');   Skills = (Join-Path $HOME '.kilo\skills') },
  @{ Name = 'kilo';   Config = (Join-Path $env:APPDATA 'kilo');    Skills = (Join-Path $HOME '.kilo\skills') },
  @{ Name = 'copilot'; Config = (Join-Path $HOME '.copilot');      Skills = (Join-Path $HOME '.copilot\skills') }
)
# VS Code Copilot already reads ~/.claude/skills, so skills are not linked twice when Claude Code exists.
function Skip-Harness($h) { ($h.Name -eq 'copilot') -and (Test-Path (Join-Path $HOME '.claude')) }

function Say($m) { Write-Host $m }
function Die($m) { Write-Error $m; exit 1 }

function Is-Junction($p) {
  if (-not (Test-Path -LiteralPath $p)) { return $false }
  $i = Get-Item -LiteralPath $p -Force
  return ($i.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0
}
function Junction-Target($p) { @((Get-Item -LiteralPath $p -Force).Target)[0] }
function Remove-Junction($p) { [IO.Directory]::Delete($p, $false) }   # removes the link only, never the target's contents

function New-Junction($link, $target) {
  if ($DryRun) { Say "would link: $link -> $target"; return }
  if (Is-Junction $link) { Remove-Junction $link }
  New-Item -ItemType Junction -Path $link -Target $target | Out-Null
  Say "linked: $link -> $target"
}

function Backup($f) {
  if (-not (Test-Path -LiteralPath $f)) { return }
  $dir = Join-Path $Local ("backups\" + (Get-Date -Format 'yyyyMMdd-HHmmss'))
  if ($DryRun) { Say "would back up: $f"; return }
  New-Item -ItemType Directory -Force -Path $dir | Out-Null
  Copy-Item -LiteralPath $f -Destination $dir
  Say "backed up $f -> $dir"
}

function Write-IfChanged($f, $content) {
  if ((Test-Path -LiteralPath $f) -and ((Get-Content -Raw -LiteralPath $f).TrimEnd() -eq $content.TrimEnd())) { Say "unchanged: $f"; return }
  Backup $f
  if ($DryRun) { Say "would write: $f"; return }
  [IO.File]::WriteAllText($f, $content + "`n", (New-Object Text.UTF8Encoding $false))
  Say "wrote: $f"
}

# ---------- core wiring ----------
function Link-Home {
  if ((Is-Junction $HomeLink) -and ((Junction-Target $HomeLink) -eq $Repo)) { Say "unchanged: $HomeLink"; return }
  if ((Test-Path -LiteralPath $HomeLink) -and -not (Is-Junction $HomeLink)) { Die "$HomeLink exists and is not a junction; move it away first" }
  New-Junction $HomeLink $Repo
}

function Wire-Claude {
  $dir = Join-Path $HOME '.claude'
  if (-not (Test-Path $dir)) { return }
  Write-IfChanged (Join-Path $dir 'CLAUDE.md') "<!-- agent-rules pointer for Claude Code. Other tools load the same rules through their own pointer, so do not open this path again. Edit ~/.agent-rules/core.md, not this file. -->`n@~/.agent-rules/core.md"
}

function Wire-Kilo {
  $target = (Join-Path $HomeLink 'core.md') -replace '\\', '/'
  foreach ($cfg in @((Join-Path $HOME '.config\kilo\kilo.jsonc'), (Join-Path $env:APPDATA 'kilo\kilo.jsonc'))) {
    if (-not (Test-Path -LiteralPath $cfg)) { continue }
    $s = Get-Content -Raw -LiteralPath $cfg
    $new = '"instructions": ["' + $target + '"]'
    $pat = '"instructions"\s*:\s*\[[^\]]*\]'
    if ($s -match [regex]::Escape($new)) { Say "unchanged: $cfg"; continue }
    $out = if ($s -match $pat) { ([regex]$pat).Replace($s, $new, 1) }
           elseif ($s -match '^\s*\{\s*\}\s*$') { "{`n  $new`n}`n" }
           else { ([regex]'\{').Replace($s, "{`n  $new,", 1) }
    Backup $cfg
    if ($DryRun) { Say "would set instructions in $cfg"; continue }
    [IO.File]::WriteAllText($cfg, $out, (New-Object Text.UTF8Encoding $false))
    Say "wrote: $cfg"
  }
}

# File symlinks need admin on Windows, so Copilot gets a copy; re-running install refreshes it.
function Wire-Copilot {
  $dir = Join-Path $HOME '.copilot'
  if (-not (Test-Path $dir)) { return }
  $f = Join-Path $dir 'instructions\agent-rules.instructions.md'
  if (-not $DryRun) { New-Item -ItemType Directory -Force -Path (Split-Path $f) | Out-Null }
  Write-IfChanged $f (Get-Content -Raw -LiteralPath (Join-Path $Repo 'core.md')).TrimEnd()
}

function Status {
  Say "repo:  $Repo"
  if ((Is-Junction $HomeLink) -and ((Junction-Target $HomeLink) -eq $Repo)) { Say "link:  $HomeLink -> repo  OK" } else { Say "link:  $HomeLink  MISSING (run install)" }
  Say ''; Say 'rules:'
  $c = Join-Path $HOME '.claude\CLAUDE.md'
  if (Test-Path (Join-Path $HOME '.claude')) { $ok = (Test-Path $c) -and ((Get-Content -Raw $c) -match '@~/.agent-rules/core.md'); Say ("  claude   CLAUDE.md imports core.md   " + $(if ($ok) { 'OK' } else { 'NOT WIRED' })) }
  foreach ($cfg in @((Join-Path $HOME '.config\kilo\kilo.jsonc'), (Join-Path $env:APPDATA 'kilo\kilo.jsonc'))) {
    if (Test-Path $cfg) { $ok = (Get-Content -Raw $cfg) -match [regex]::Escape(((Join-Path $HomeLink 'core.md') -replace '\\', '/')); Say ("  kilo     $cfg   " + $(if ($ok) { 'OK' } else { 'NOT WIRED' })) }
  }
  $f = Join-Path $HOME '.copilot\instructions\agent-rules.instructions.md'
  if (Test-Path (Join-Path $HOME '.copilot')) {
    $state = if (-not (Test-Path $f)) { 'NOT WIRED' } elseif ((Get-Content -Raw $f).TrimEnd() -eq (Get-Content -Raw (Join-Path $Repo 'core.md')).TrimEnd()) { 'OK' } else { 'STALE COPY (run install)' }
    Say "  copilot  agent-rules.instructions.md   $state"
  }
  Say ''; Say 'extensions:'
  foreach ($n in Ext-Names) {
    $line = if (Is-Junction (Join-Path $Local "skills\$n")) { "  on  $n" } else { "  off $n" }
    $seen = @{}
    foreach ($h in $Harnesses) {
      if (-not (Test-Path $h.Config)) { continue }
      if ($seen.ContainsKey($h.Name)) { continue }   # kilo has two config candidates; report each tool once
      $seen[$h.Name] = $true
      if (Skip-Harness $h) { $line += " $($h.Name):via-claude"; continue }
      $t = Join-Path $h.Skills $n
      $line += if (Is-Junction $t) { " $($h.Name):linked" } elseif (Test-Path $t) { " $($h.Name):OTHER-COPY" } else { " $($h.Name):-" }
    }
    Say $line
  }
}

# ---------- extensions ----------
function Get-Ext($n) {
  if ($n -notmatch '^[a-z0-9-]+$') { Die "invalid extension name: $n" }
  foreach ($line in Get-Content -LiteralPath $Manifest) {
    if ($line -match '^\s*#' -or -not $line.Trim()) { continue }
    $f = $line -split "`t"
    if ($f[0] -eq $n) { return @{ Name = $f[0]; Repo = $f[1]; Tag = $f[2]; Commit = $f[3]; Path = $f[4] } }
  }
  Die "unknown extension: $n (see extensions\upstream.tsv)"
}
function Is-LocalExt($n) { ($n -match '^[a-z0-9-]+$') -and (Test-Path (Join-Path $Repo "extensions\local\$n\SKILL.md")) }
function Ext-Names {
  Get-Content -LiteralPath $Manifest | Where-Object { $_ -and $_ -notmatch '^\s*#' } | ForEach-Object { ($_ -split "`t")[0] }
  Get-ChildItem -Directory (Join-Path $Repo 'extensions\local') -ErrorAction SilentlyContinue |
    Where-Object { Test-Path (Join-Path $_.FullName 'SKILL.md') } | ForEach-Object { $_.Name }
}

# Downloads the skill folder by commit hash (immutable), so no git is needed and the content cannot drift.
function Ext-Fetch($e) {
  $dest  = Join-Path $Local ("ext\" + $e.Name)
  $stamp = Join-Path $dest '.commit'
  if ((Test-Path $stamp) -and ((Get-Content -Raw $stamp).Trim() -eq $e.Commit)) { return }
  if ($DryRun) { Say ("would fetch: {0} {1} ({2})" -f $e.Name, $e.Tag, $e.Path); return }
  $slug = ($e.Repo -replace '^https://github.com/', '') -replace '\.git$', ''
  [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
  $tree = Invoke-RestMethod -UseBasicParsing -Headers @{ 'User-Agent' = 'agent-rules' } "https://api.github.com/repos/$slug/git/trees/$($e.Commit)?recursive=1"
  $want = @($tree.tree | Where-Object { $_.type -eq 'blob' -and ($_.path.StartsWith($e.Path + '/') -or $_.path -match '^(LICENSE|NOTICE)[^/]*$') })
  if (-not ($want | Where-Object { $_.path -eq "$($e.Path)/SKILL.md" })) { Die "$($e.Name): $($e.Path)/SKILL.md not found at $($e.Commit)" }
  if (Test-Path $dest) { Remove-Item -LiteralPath $dest -Recurse -Force }
  foreach ($b in $want) {
    $out = Join-Path $dest ($b.path -replace '/', '\')
    New-Item -ItemType Directory -Force -Path (Split-Path $out) | Out-Null
    Invoke-WebRequest -UseBasicParsing -OutFile $out "https://raw.githubusercontent.com/$slug/$($e.Commit)/$($b.path)"
  }
  Set-Content -LiteralPath $stamp -Value $e.Commit
  Say ("fetched: {0} {1} ({2})" -f $e.Name, $e.Tag, $e.Commit.Substring(0, 12))
}

function Ext-Enable($n) {
  if (Is-LocalExt $n) {
    $src = Join-Path $Repo "extensions\local\$n"      # your own skill, versioned in this repo
  } else {
    $e = Get-Ext $n
    Ext-Fetch $e
    $src = Join-Path $Local ("ext\$n\" + ($e.Path -replace '/', '\'))
  }
  $skillsDir = Join-Path $Local 'skills'
  if (-not $DryRun) { New-Item -ItemType Directory -Force -Path $skillsDir | Out-Null }
  New-Junction (Join-Path $skillsDir $n) $src
  $done = @{}
  foreach ($h in $Harnesses) {
    if (-not (Test-Path $h.Config) -or $done.ContainsKey($h.Skills) -or (Skip-Harness $h)) { continue }
    $done[$h.Skills] = $true
    $target = Join-Path $h.Skills $n
    if ((Test-Path -LiteralPath $target) -and -not (Is-Junction $target)) { Say "skip $($h.Name): $target exists and is not managed by agent-rules"; continue }
    if (-not $DryRun) { New-Item -ItemType Directory -Force -Path $h.Skills | Out-Null }
    New-Junction $target (Join-Path $skillsDir $n)
    Say "enabled: $n for $($h.Name)"
  }
  $flag = Join-Path $Local "disabled\$n"
  if ((Test-Path $flag) -and -not $DryRun) { Remove-Item $flag }
}

function Ext-Disable($n) {
  if (-not (Is-LocalExt $n)) { $null = Get-Ext $n }
  $ours = Join-Path $Local "skills\$n"
  foreach ($h in $Harnesses) {
    $target = Join-Path $h.Skills $n
    if ((Is-Junction $target) -and ((Junction-Target $target) -eq $ours)) {
      if ($DryRun) { Say "would disable: $n for $($h.Name)" } else { Remove-Junction $target; Say "disabled: $n for $($h.Name)" }
    }
  }
  if ((Is-Junction $ours) -and -not $DryRun) { Remove-Junction $ours }
  if (-not $DryRun) { New-Item -ItemType Directory -Force -Path (Join-Path $Local 'disabled') | Out-Null; Set-Content (Join-Path $Local "disabled\$n") '' }
}

function Ext-List { foreach ($n in Ext-Names) { if (Is-Junction (Join-Path $Local "skills\$n")) { Say "on   $n" } else { Say "off  $n" } } }
function Ext-Update { foreach ($n in Ext-Names) { if (Is-Junction (Join-Path $Local "skills\$n")) { Ext-Enable $n } } }

function Install {
  Link-Home
  Wire-Claude
  Wire-Kilo
  Wire-Copilot
  if (Test-Path $Defaults) {
    foreach ($n in (Get-Content $Defaults | Where-Object { $_ -and $_ -notmatch '^\s*#' })) {
      if (-not (Test-Path (Join-Path $Local "disabled\$n"))) { Ext-Enable $n }   # idempotent: re-links harnesses installed since
    }
  }
  Say 'done. Check: start a session in each tool and ask it to quote the first line of its shared rules.'
}

switch ($Command) {
  'install' { Install }
  'status'  { Status }
  'ext' {
    switch ($Sub) {
      'list'    { Ext-List }
      'enable'  { if (-not $Name) { Die 'usage: ext enable <name>' };  Ext-Enable $Name }
      'disable' { if (-not $Name) { Die 'usage: ext disable <name>' }; Ext-Disable $Name }
      'update'  { Ext-Update }
      default   { Die 'usage: ext list|enable <name>|disable <name>|update' }
    }
  }
  'link' {
    if (-not $Sub) { Die 'usage: link <file>' }
    Backup $Sub
    if ($DryRun) { Say "would copy core.md to $Sub" } else { Copy-Item -LiteralPath (Join-Path $Repo 'core.md') -Destination $Sub -Force; Say "copied to $Sub (re-run after updating the rules)" }
  }
  default { Get-Content -LiteralPath $PSCommandPath -TotalCount 6 | ForEach-Object { $_ -replace '^# ?', '' } }
}
