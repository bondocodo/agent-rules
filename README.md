# agent-rules

One set of rules for every AI coding agent, harness and app. Clone it on any machine, run one script, and every supported tool loads the same rules. Nothing is copied into a tool's own config, so nothing drifts.

- **Core** (`core.md`, about 2.5 KB): loaded at the start of every session. It covers priorities (security, safety and privacy first, then performance), facts, autonomy, docs, and context economy.
- **Guides** (`guides/`): read only when a task needs them (progress tracking, testing, commits and PRs), so they add nothing to the startup context.
- **Templates** (`templates/`): `PROGRESS.md` and `PROGRESS-ARCHIVE.md`, used when a project starts progress tracking.
- **Extensions** (`extensions/`): optional third-party skills, pinned to an upstream commit, fetched at install time, and switched on or off per machine.

**How it fits together, with diagrams and Claude Code, Kilo and Copilot userflows:** [docs/how-it-works.md](docs/how-it-works.md). To see your own setup, run `bash agent-rules.sh status` (Windows: `agent-rules.ps1 status`).

## Migrating a machine that already has agent rules

Point any agent at this repo and say: "Set up this machine to use agent-rules, following MIGRATE.md." [MIGRATE.md](MIGRATE.md) walks it through this:
1. List the existing rules and skills.
2. Back up whatever the framework replaces.
3. Run the installer.
4. Check each tool.
5. Report.

Skills and workflows the framework doesn't cover are left untouched.

## Install

No admin rights or compiled binaries; the scripts run through their interpreter.

Linux and macOS (needs `git`; `python3` for the Kilo step):
```bash
git clone <this repo> ~/agent-rules && cd ~/agent-rules
bash agent-rules.sh install --dry-run   # show what would change
bash agent-rules.sh install
```

Windows (PowerShell 5.1+, no git needed):
```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\agent-rules.ps1 install -DryRun
powershell -NoProfile -ExecutionPolicy Bypass -File .\agent-rules.ps1 install
```
`-ExecutionPolicy Bypass` applies to that one process only; the machine's policy is unchanged. Links are directory junctions, which any user can create.

`install` is safe to re-run. It backs up every file it changes to `local/backups/` before writing.

## What install does

| Step | Result |
|---|---|
| Stable path | `~/.agent-rules` links to this clone (a symlink, or a junction on Windows) |
| Claude Code | `~/.claude/CLAUDE.md` becomes one import line: `@~/.agent-rules/core.md` |
| Kilo | `kilo.jsonc` `"instructions"` points at `~/.agent-rules/core.md` |
| GitHub Copilot (VS Code) | `~/.copilot/instructions/agent-rules.instructions.md` links to `core.md` (a copy on Windows) |
| Extensions | each default extension is linked into `~/.claude/skills/` and `~/.kilo/skills/`, and into `~/.copilot/skills/` when Claude Code isn't installed |
| Other tools | `agent-rules link <tool's rules file>` symlinks `core.md` there (on Windows it copies, since file symlinks need admin) |

To add a harness, add a line to the `HARNESSES` list in both scripts and, if it has a rules-file setting, a `wire_<name>` function.

## Extensions

```bash
bash agent-rules.sh ext list
bash agent-rules.sh ext disable caveman    # stays off on this machine, even after re-running install
bash agent-rules.sh ext enable caveman
bash agent-rules.sh ext update             # after changing a pin in extensions/upstream.tsv
```
In tools with a skill system, invoke them like any skill (for example `/ponytail` or `/caveman` in Claude Code). Tools without one are told in `core.md` where the `SKILL.md` files are.

| Extension | What it does | License |
|---|---|---|
| [ponytail](https://github.com/DietrichGebert/ponytail) | Smallest change that fully solves the task | MIT |
| [caveman](https://github.com/JuliusBrussee/caveman) | Terse answers that keep every technical fact | Apache-2.0 |
| greenpt-true-up (`extensions/local/`) | Your own skill: syncs GreenPT model pricing into tool configs | Yours |

Only the skill folder and the license files are downloaded, from the exact pinned commit; nothing is executed. The upstream hooks, proxy and installers are not used. See [THIRD_PARTY.md](THIRD_PARTY.md) for license and trademark notes.

## Per-project progress tracking

In a project, agents keep a small `PROGRESS.md` (one-line stubs) and an append-only `PROGRESS-ARCHIVE.md`. They read single archive entries by ID and never load the whole archive. Both files stay out of git. Details are in [guides/progress.md](guides/progress.md).
