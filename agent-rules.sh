#!/usr/bin/env bash
# agent-rules: wire the shared rules into every installed harness and manage optional skill extensions.
# Usage:
#   bash agent-rules.sh status                  show how each tool is wired and which extensions are on
#   bash agent-rules.sh install [--dry-run]     link ~/.agent-rules, wire harnesses, enable default extensions
#   bash agent-rules.sh ext list                show extensions and whether each is enabled
#   bash agent-rules.sh ext enable  <name>      fetch (pinned, verified) and link into every harness
#   bash agent-rules.sh ext disable <name>      unlink from every harness (the core rules are untouched)
#   bash agent-rules.sh ext update              re-fetch enabled extensions after editing extensions/upstream.tsv
#   bash agent-rules.sh link <file>             symlink core.md to <file>, for a tool without a pointer setting
set -euo pipefail

REPO="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)"
HOME_LINK="$HOME/.agent-rules"           # stable path every pointer uses
LOCAL="$REPO/local"                      # per-machine state; gitignored
MANIFEST="$REPO/extensions/upstream.tsv"
DEFAULTS="$REPO/extensions/defaults"
DRY=0

# harness name | config dir that must exist | skills dir
HARNESSES=(
  "claude|$HOME/.claude|$HOME/.claude/skills"
  "kilo|$HOME/.config/kilo|$HOME/.kilo/skills"
  "copilot|$HOME/.copilot|$HOME/.copilot/skills"   # skipped when Claude Code exists: VS Code Copilot already reads ~/.claude/skills
)

skip_harness() { [ "$1" = copilot ] && [ -d "$HOME/.claude" ]; }

say() { printf '%s\n' "$*"; }
die() { printf 'error: %s\n' "$*" >&2; exit 1; }
run() { if [ "$DRY" = 1 ]; then say "would: $*"; else "$@"; fi; }

backup() {
  local f="$1" dir
  [ -e "$f" ] || [ -L "$f" ] || return 0
  dir="$LOCAL/backups/$(date +%Y%m%d-%H%M%S)"
  run mkdir -p "$dir"
  run cp -a "$f" "$dir/"
  say "backed up $f -> $dir/"
}

write_if_changed() {   # write_if_changed <file> <content>
  local f="$1" content="$2"
  if [ -f "$f" ] && [ "$(cat "$f")" = "$content" ]; then say "unchanged: $f"; return 0; fi
  backup "$f"
  if [ "$DRY" = 1 ]; then say "would write: $f"; else printf '%s\n' "$content" > "$f"; say "wrote: $f"; fi
}

# ---------- core wiring ----------
link_home() {
  if [ -L "$HOME_LINK" ] && [ "$(readlink -f "$HOME_LINK")" = "$REPO" ]; then say "unchanged: $HOME_LINK"; return; fi
  [ -e "$HOME_LINK" ] && ! [ -L "$HOME_LINK" ] && die "$HOME_LINK exists and is not a symlink; move it away first"
  run ln -sfn "$REPO" "$HOME_LINK"
  [ "$DRY" = 1 ] || say "linked: $HOME_LINK -> $REPO"
}

wire_claude() {
  [ -d "$HOME/.claude" ] || return 0
  write_if_changed "$HOME/.claude/CLAUDE.md" "<!-- agent-rules pointer for Claude Code. Other tools load the same rules through their own pointer, so do not open this path again. Edit ~/.agent-rules/core.md, not this file. -->
@~/.agent-rules/core.md"
}

wire_kilo() {
  local cfg="$HOME/.config/kilo/kilo.jsonc"
  [ -f "$cfg" ] || return 0
  command -v python3 >/dev/null || { say "manual: set \"instructions\": [\"$HOME_LINK/core.md\"] in $cfg"; return; }
  if python3 -I - "$cfg" "$HOME_LINK/core.md" check <<'PY'
import re, sys
p, target = sys.argv[1], sys.argv[2]
s = open(p).read()
sys.exit(0 if re.search(r'"instructions"\s*:\s*\[\s*"%s"\s*\]' % re.escape(target), s) else 1)
PY
  then say "unchanged: $cfg"; return; fi
  backup "$cfg"
  [ "$DRY" = 1 ] && { say "would set instructions in $cfg"; return; }
  python3 -I - "$cfg" "$HOME_LINK/core.md" <<'PY'
import re, sys
p, target = sys.argv[1], sys.argv[2]
s = open(p).read()
new = '"instructions": ["%s"]' % target
pat = r'"instructions"\s*:\s*\[[^\]]*\]'
if re.search(pat, s):
    out = re.sub(pat, lambda m: new, s, count=1)
elif re.fullmatch(r'\s*\{\s*\}\s*', s):
    out = '{\n  ' + new + '\n}\n'
else:
    out = s.replace('{', '{\n  ' + new + ',', 1)
open(p, 'w').write(out)
print("wrote:", p)
PY
  if [ -d "$HOME/.config/kilo/rules" ]; then
    say "note: $HOME/.config/kilo/rules is no longer loaded; delete it once you have checked the new setup"
  fi
}

wire_copilot() {
  [ -d "$HOME/.copilot" ] || return 0
  local f="$HOME/.copilot/instructions/agent-rules.instructions.md"
  if [ -L "$f" ] && [ "$(readlink "$f")" = "$HOME_LINK/core.md" ]; then say "unchanged: $f"; return 0; fi
  if [ -e "$f" ] && ! [ -L "$f" ]; then backup "$f"; fi
  run mkdir -p "$(dirname "$f")"
  run ln -sfn "$HOME_LINK/core.md" "$f"
  [ "$DRY" = 1 ] || say "linked: $f -> $HOME_LINK/core.md"
}

# ---------- status ----------
status() {
  local entry hname cfgdir skills n target state
  say "repo:  $REPO ($(git -C "$REPO" rev-parse --short HEAD 2>/dev/null || echo 'no commits'))"
  if [ -L "$HOME_LINK" ] && [ "$(readlink -f "$HOME_LINK")" = "$REPO" ]; then say "link:  $HOME_LINK -> repo  OK"; else say "link:  $HOME_LINK  MISSING (run install)"; fi
  say ""
  say "rules:"
  if [ -d "$HOME/.claude" ]; then
    grep -q '^@~/.agent-rules/core.md' "$HOME/.claude/CLAUDE.md" 2>/dev/null && state=OK || state="NOT WIRED"
    say "  claude   ~/.claude/CLAUDE.md imports core.md            $state"
  fi
  if [ -f "$HOME/.config/kilo/kilo.jsonc" ]; then
    grep -q "\"$HOME_LINK/core.md\"" "$HOME/.config/kilo/kilo.jsonc" && state=OK || state="NOT WIRED"
    say "  kilo     kilo.jsonc instructions -> core.md             $state"
  fi
  if [ -d "$HOME/.copilot" ]; then
    [ "$(readlink "$HOME/.copilot/instructions/agent-rules.instructions.md" 2>/dev/null)" = "$HOME_LINK/core.md" ] && state=OK || state="NOT WIRED"
    say "  copilot  ~/.copilot/instructions/agent-rules.instructions.md  $state"
  fi
  say ""
  say "extensions (on/off, then where each tool sees it):"
  for n in $(ext_names); do
    if [ -L "$LOCAL/skills/$n" ]; then state="on "; else state="off"; fi
    printf '  %s %-18s' "$state" "$n"
    for entry in "${HARNESSES[@]}"; do
      IFS='|' read -r hname cfgdir skills <<<"$entry"
      [ -d "$cfgdir" ] || continue
      if skip_harness "$hname"; then printf ' %s:via-claude' "$hname"; continue; fi
      target="$skills/$n"
      if [ -L "$target" ] && [ "$(readlink "$target")" = "$HOME_LINK/local/skills/$n" ]; then printf ' %s:linked' "$hname"
      elif [ -e "$target" ]; then printf ' %s:OTHER-COPY' "$hname"
      else printf ' %s:-' "$hname"; fi
    done
    printf '\n'
  done
}

# ---------- extensions ----------
manifest_line() {   # prints: repo tag commit path
  [[ "$1" =~ ^[a-z0-9-]+$ ]] || die "invalid extension name: $1"
  awk -F'\t' -v n="$1" '!/^#/ && $1==n {print $2, $3, $4, $5; f=1} END{exit !f}' "$MANIFEST" \
    || die "unknown extension: $1 (see extensions/upstream.tsv)"
}

ext_fetch() {
  local name="$1" repo tag commit path dest
  read -r repo tag commit path < <(manifest_line "$name")
  dest="$LOCAL/ext/$name"
  if [ -d "$dest/.git" ] && [ "$(git -C "$dest" rev-parse HEAD)" = "$commit" ]; then return 0; fi
  [ "$DRY" = 1 ] && { say "would fetch: $name $tag ($path)"; return 0; }
  rm -rf -- "$dest"
  mkdir -p "$LOCAL/ext"
  # Fetch the pinned commit itself (immutable); check out only the skill folder and license files.
  git init --quiet "$dest"
  git -C "$dest" fetch --quiet --depth 1 --filter=blob:none "$repo" "$commit" \
    || { rm -rf -- "$dest"; die "$name: could not fetch commit $commit from $repo"; }
  git -C "$dest" sparse-checkout set --no-cone "/$path/" '/LICENSE*' '/NOTICE*'
  git -C "$dest" -c advice.detachedHead=false checkout --quiet FETCH_HEAD
  if [ "$(git -C "$dest" rev-parse HEAD)" != "$commit" ]; then
    rm -rf -- "$dest"; die "$name: fetched content does not match the pinned commit $commit; not installed"
  fi
  [ -f "$dest/$path/SKILL.md" ] || { rm -rf -- "$dest"; die "$name: $path/SKILL.md not found upstream"; }
  say "fetched: $name $tag (${commit:0:12})"
}

is_local_ext() { [[ "$1" =~ ^[a-z0-9-]+$ ]] && [ -f "$REPO/extensions/local/$1/SKILL.md" ]; }

ext_enable() {
  local name="$1" repo tag commit path entry hname cfgdir skills target src
  if is_local_ext "$name"; then
    src="$REPO/extensions/local/$name"            # your own skill, versioned in this repo
  else
    read -r repo tag commit path < <(manifest_line "$name")
    ext_fetch "$name"
    src="$LOCAL/ext/$name/$path"
  fi
  run mkdir -p "$LOCAL/skills"
  run ln -sfn "$src" "$LOCAL/skills/$name"
  for entry in "${HARNESSES[@]}"; do
    IFS='|' read -r hname cfgdir skills <<<"$entry"
    [ -d "$cfgdir" ] || continue
    skip_harness "$hname" && continue
    target="$skills/$name"
    if [ -e "$target" ] && ! [ -L "$target" ]; then say "skip $hname: $target exists and is not managed by agent-rules"; continue; fi
    run mkdir -p "$skills"
    run ln -sfn "$HOME_LINK/local/skills/$name" "$target"
    say "enabled: $name for $hname"
  done
}

ext_disable() {
  local name="$1" entry hname cfgdir skills target
  is_local_ext "$name" || manifest_line "$name" >/dev/null
  for entry in "${HARNESSES[@]}"; do
    IFS='|' read -r hname cfgdir skills <<<"$entry"
    target="$skills/$name"
    if [ -L "$target" ] && [ "$(readlink "$target")" = "$HOME_LINK/local/skills/$name" ]; then
      run rm -- "$target"; say "disabled: $name for $hname"
    fi
  done
  [ -L "$LOCAL/skills/$name" ] && run rm -- "$LOCAL/skills/$name"
  return 0
}

ext_names() {
  awk -F'\t' '!/^#/ && NF {print $1}' "$MANIFEST"
  local d
  for d in "$REPO"/extensions/local/*/; do [ -f "$d/SKILL.md" ] && basename "$d"; done
  return 0
}

ext_list() {
  local n
  for n in $(ext_names); do
    if [ -L "$LOCAL/skills/$n" ]; then say "on   $n"; else say "off  $n"; fi
  done
}

ext_update() {
  local n
  for n in $(ext_names); do [ -L "$LOCAL/skills/$n" ] && ext_enable "$n"; done
  return 0
}

install() {
  link_home
  wire_claude
  wire_kilo
  wire_copilot
  if [ -f "$DEFAULTS" ]; then
    local n
    for n in $(grep -v '^#' "$DEFAULTS"); do
      [ -f "$LOCAL/disabled/$n" ] || ext_enable "$n"   # idempotent: re-links harnesses installed since
    done
  fi
  say "done. Check: start a session in each tool and ask it to quote the first line of its shared rules."
}

[ "${*: -1}" = "--dry-run" ] 2>/dev/null && { DRY=1; set -- "${@:1:$(($#-1))}"; }
case "${1:-}" in
  install) install ;;
  status) status ;;
  ext)
    case "${2:-}" in
      list) ext_list ;;
      enable)  [ -n "${3:-}" ] || die "usage: ext enable <name>";  ext_enable "$3";  run rm -f "$LOCAL/disabled/$3" ;;
      disable) [ -n "${3:-}" ] || die "usage: ext disable <name>"; ext_disable "$3"; run mkdir -p "$LOCAL/disabled"; run touch "$LOCAL/disabled/$3" ;;
      update) ext_update ;;
      *) die "usage: ext list|enable <name>|disable <name>|update" ;;
    esac ;;
  link) [ -n "${2:-}" ] || die "usage: link <file>"; backup "$2"; run ln -sfn "$HOME_LINK/core.md" "$2"; say "linked: $2" ;;
  *) sed -n '2,10p' "$0" | sed 's/^# \{0,1\}//' ;;
esac
