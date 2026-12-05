# Migrating a machine to agent-rules (instructions for an AI agent)

The user has pointed you at this repository and asked you to set up their machine to use it. Follow these steps in order. **Make no destructive changes:** never delete anything, move only what the framework replaces, and leave every skill, workflow and setting the framework does not cover exactly as it is.

## Ground rules
- **Back up before every change.** Copy or move each file you change to `<repo>/local/backups/pre-migration-<YYYYMMDD>/`, keeping its path under home (for example `.../pre-migration-20261205/.config/kilo/rules/`). Never use `rm -rf` on user files.
- **Touch only:** global rule or instruction files that this framework replaces, and skill folders that are exact copies of a framework extension. Do not touch permissions, providers, models, API keys, MCP servers, plugins, agents, commands, project files, or skills that are not in the framework.
- **Ask the user first** before:
  - adding anything to this repo, such as an unique rule or a personal skill;
  - committing or pushing;
  - any step this guide does not cover.
- **Facts only:** check that each path exists before reporting on it. The paths below are candidates to check, not a claim that those tools are installed.
- **Keep secrets and machine details out of the repo**: no keys, tokens, hostnames, usernames or absolute home paths.

## 1. Get the repo
- If it is not on this machine yet, clone it (default `~/agent-rules`). The repo is private, so if git asks for credentials, the user signs in; never handle the credentials yourself.
- Requirements:
  - **Linux and macOS:** `bash` and `git`, plus `python3` for the Kilo step.
  - **Windows:** PowerShell 5.1 or later. No admin rights are needed.

## 2. Take stock (read-only)
List what exists. Check each candidate and record the size and modification date of every hit:

| Tool | Global rules | Skills | Notes |
|---|---|---|---|
| Claude Code | `~/.claude/CLAUDE.md` | `~/.claude/skills/` | Per-project memory in `~/.claude/projects/*/memory/`: report it, don't change it |
| Kilo | `~/.config/kilo/kilo.jsonc` → `"instructions"` and the files it points to (often `~/.config/kilo/rules/`) | `~/.kilo/skills/`, `~/.kilocode/skills/` | `kilo debug config` and `kilo debug skill` show what Kilo actually loads |
| OpenCode | `~/.config/opencode/` (`opencode.json` `"instructions"`, `AGENTS.md`) | `~/.config/opencode/skills/` | Check whether `opencode` is even installed |
| Others | any `AGENTS.md`, `GEMINI.md`, `.cursor/rules`, `.windsurf/rules` under home | their `skills/` folders | Report only, unless the user names the tool |

On Windows, also check `%USERPROFILE%` and `%APPDATA%` for the same names.

## 3. Sort every item into one bucket
1. **Covered by the framework:** global rules on facts, priorities, progress tracking, testing, commits and PRs, or docs. These get retired: backed up, then no longer loaded.
2. **An exact copy of a framework extension:** `diff -r` against the extension shows no difference. Move it to the backup so the installer can link the framework's copy in its place.
3. **Not covered:** the user's own skills, workflows, agents and commands, and rules on topics the framework does not mention. **Leave them in place.** List them in the report, and offer to add useful ones to `extensions/local/` (ask first, and check them for secrets).
4. **Machine config:** permissions, providers, keys and models. Don't touch it. The installer changes only the one rules-pointer setting.

Before retiring anything in bucket 1, compare it with `core.md` and `guides/`. If it has a rule the framework lacks, don't drop it silently: show the user the difference and ask whether to add it to the repo. The backup keeps the original either way.

## 4. Back up, then install
1. Move the bucket 1 and 2 items into the backup folder. The installer backs up the files it rewrites (`CLAUDE.md`, `kilo.jsonc`) by itself.
2. Run a dry run and read its output:
   - **Linux and macOS:** `bash <repo>/agent-rules.sh install --dry-run`
   - **Windows:** `powershell -NoProfile -ExecutionPolicy Bypass -File <repo>\agent-rules.ps1 install -DryRun`
3. If the dry run touches only what step 3 sorted, run it again without the dry-run flag.
4. If the output says `skip <tool>: ... exists and is not managed by agent-rules`, that skill name is already taken by something else. Leave it in place and report it, unless step 3 showed it is an identical copy.

## 5. Verify
For each tool that is installed:
1. **Config check:**
   - **Claude Code:** `~/.claude/CLAUDE.md` contains the import line.
   - **Kilo:** `kilo debug config` shows `instructions` pointing at `~/.agent-rules/core.md`.
2. **Skills check:** the tool's skill listing shows `ponytail`, `caveman` and the local extensions. For Kilo, use `kilo debug skill`.
3. **Live check (one short prompt, cheapest model):** "Do not use any tools. Quote verbatim the line in your instructions that begins with '1. **Security'. If there is no such line, reply NOT LOADED."
   - **Claude Code:** `claude -p --model haiku "..."`
   - **Kilo:** `kilo run -m <cheap model> --agent ask "..."`

   If the CLI isn't signed in, report that and leave signing in to the user.

## 6. Report to the user
- A table with one row per item: path, bucket, action taken, and backup location.
- The items left untouched (bucket 3), with your offers to add any to the repo.
- The verification result for each tool, including anything you could not verify, and why.
- **How to undo:** copy the backups back to their original paths, delete the `~/.agent-rules` link, and restore `CLAUDE.md` and `kilo.jsonc` from `local/backups/`.
