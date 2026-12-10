# How agent-rules works

This page shows where your rules live, how each tool finds them, and how to check your own setup. GitHub renders the diagrams.

Why this design matters (knowledge transfer, small context windows, cost, maintenance) is in the [README](../README.md#why-agent-rules). Section 8 explains how the token figures were measured.

## 1. One source, many pointers

Rules are written only in this repo. Each tool holds a pointer to it, never a copy (the one exception, Copilot on Windows, is noted below).

```mermaid
flowchart LR
  subgraph repo["agent-rules repo (git)"]
    A[core.md<br/>core, always loaded]
    G[guides/*.md<br/>read on demand]
    T[templates/*.md]
    X[extensions/<br/>upstream.tsv + local/]
  end
  L["~/.agent-rules<br/>(symlink or junction)"] --> repo

  subgraph tools["Tools on this machine"]
    C["Claude Code<br/>~/.claude/CLAUDE.md<br/>@~/.agent-rules/core.md"]
    K["Kilo<br/>kilo.jsonc instructions:<br/>~/.agent-rules/core.md"]
    P["GitHub Copilot (VS Code)<br/>~/.copilot/instructions/<br/>agent-rules.instructions.md"]
  end
  C -->|import| L
  K -->|instructions path| L
  P -->|symlink| L

  S["local/skills/&lt;name&gt;"] --> X
  CS["~/.claude/skills/&lt;name&gt;"] --> S
  KS["~/.kilo/skills/&lt;name&gt;"] --> S
  P -. reads skills from .-> CS
```

| Piece | Location | Loaded |
|---|---|---|
| Core rules | `core.md` | At the start of every session (about 3 KB, about 750 tokens) |
| Guides | `guides/progress.md`, `testing.md`, `pr-prose.md` | Only when the core's trigger table applies |
| Templates | `templates/PROGRESS*.md` | Only when a project starts progress tracking |
| Extensions | `extensions/upstream.tsv` (pinned third-party), `extensions/local/` (your own) | As skills, when invoked or when the tool picks them |
| Machine state | `local/` (gitignored): backups, fetched extensions, enabled links | Never by agents |

## 2. What a session loads

```mermaid
sequenceDiagram
  participant U as You
  participant H as Tool (Claude Code, Kilo, Copilot)
  participant R as ~/.agent-rules
  participant P as Project
  H->>R: load core.md (core, about 750 tokens)
  H->>H: list skill names and descriptions (not their bodies)
  U->>H: task
  alt git repo and task changes files
    H->>P: read PROGRESS.md (current state + stubs)
    opt stub points at history
      H->>P: awk prints one PROGRESS-ARCHIVE.md entry
    end
  end
  opt running tests / writing a PR / finishing a task
    H->>R: read the one guide the trigger names
  end
  opt you invoke /ponytail, /caveman, ...
    H->>R: load that skill's SKILL.md
  end
  H->>P: work, then append an archive entry (cat >>) and update the stub
```

The archive is never read whole and never opened with an editor tool, so its size doesn't matter. Section 7 shows progress tracking in detail.

## 3. Userflows by tool

### Claude Code
```mermaid
flowchart TD
  start([New session]) --> md["~/.claude/CLAUDE.md"]
  md -->|"@~/.agent-rules/core.md"| core[Core rules in context]
  start --> sk["~/.claude/skills/*"]
  sk -->|symlinks| ext["ponytail, caveman, greenpt-true-up<br/>available as /ponytail, /caveman, ..."]
  core --> task{Task}
  task -->|edits files in a repo| prog[guides/progress.md]
  task -->|tests| test[guides/testing.md]
  task -->|commit or PR| pr[guides/pr-prose.md]
```
- **Check it:** `~/.claude/CLAUDE.md` contains only the import line, and `/skills` (or the skill list in the app) shows the extensions.
- **Project rules:** a project's own `CLAUDE.md` adds to the core. Keep project facts there or in tracked docs, not in Claude's per-project memory, so other tools see them too.

### Kilo
```mermaid
flowchart TD
  start([New session]) --> cfg["~/.config/kilo/kilo.jsonc"]
  cfg -->|"instructions: ~/.agent-rules/core.md"| core[Core rules in context]
  start --> sk["~/.kilo/skills/*"]
  sk -->|symlinks| ext[Extensions via Kilo's skill tool]
  core --> task{Task}
  task --> guides[Guides on demand]
```
- **Check it:** `kilo debug config` should show `instructions` set to the `core.md` path. `kilo debug skill` should list the extensions, each with a `location` under `~/.kilo/skills/`.
- Everything else in `kilo.jsonc` (providers, models, permissions) belongs to that machine and is never changed by the installer.

### GitHub Copilot (VS Code)
```mermaid
flowchart TD
  start([Copilot Chat request]) --> inst["~/.copilot/instructions/<br/>agent-rules.instructions.md"]
  inst -->|"symlink to core.md<br/>frontmatter applyTo: '**'"| core[Core rules applied to every request]
  start --> sk{Skill folders VS Code scans}
  sk --> c1["~/.claude/skills (Claude Code installed)"]
  sk --> c2["~/.copilot/skills (no Claude Code)"]
  c1 & c2 --> ext[Extensions]
```
- **How VS Code finds these files:** the defaults, as read from VS Code's code on the reference machine, are:
  - user instruction files in `~/.copilot/instructions`;
  - user skills in `~/.agents/skills`, `~/.copilot/skills` and `~/.claude/skills`;
  - the settings `chat.useAgentSkills`, `chat.instructionsFilesLocations` and `chat.agentSkillsLocations`.

  Check those settings if something is not picked up.
- **Skills:** linked into `~/.copilot/skills` only when Claude Code is not installed. Otherwise Copilot would list every skill twice.
- **Windows:** file symlinks need admin, so the instructions file is a copy. `status` reports `STALE COPY` after the rules change, and re-running `install` refreshes it.
- **Copilot CLI:** `~/.copilot` is also used by the Copilot CLI. It has not been verified whether the CLI reads `~/.copilot/instructions`.

## 4. No double loading

Several tools also read other tools' folders. The setup is arranged so the core loads **once per tool**, and the only extra is a pointer of about 45 tokens:

| Tool | Loads the core from | Also reads | Measured effect |
|---|---|---|---|
| Claude Code | `~/.claude/CLAUDE.md` → `@` import | — | Core once |
| Kilo | `kilo.jsonc` `instructions` | `~/.claude/CLAUDE.md` (the pointer), `~/.claude/skills` | Core once. Kilo does not follow the `@` import: with `instructions` removed, a session saw the pointer but not the core. Same-named skills are merged; `kilo debug skill` lists each one once |
| Copilot (VS Code) | `~/.copilot/instructions/agent-rules.instructions.md` | `~/.claude/CLAUDE.md` when `chat.useClaudeMdFile` is on; `~/.claude/skills` | Core once. VS Code's code reads `CLAUDE.md` with no import handling, so it sees only the pointer. Skills aren't linked into `~/.copilot/skills` when `~/.claude/skills` exists |

Measures that keep it this way:
- **The core file is `core.md`, not `AGENTS.md` or `CLAUDE.md`.** Tools that load those names from a project don't load the core a second time when you work inside this repo.
- **The Claude pointer says** "Other tools load the same rules through their own pointer, so do not open this path again", so an agent that sees it doesn't read the core again.
- **Guides, templates and skill bodies are never preloaded.** Tools list only skill names and short descriptions.

## 5. Extensions: on, off, swapped

```mermaid
stateDiagram-v2
  [*] --> Listed: added to upstream.tsv or extensions/local/
  Listed --> Fetched: enable (upstream only; pinned commit, verified)
  Fetched --> On: link into each tool's skills folder
  Listed --> On: enable (local, no fetch)
  On --> Off: disable (unlink; marker local/disabled/name)
  Off --> On: enable
  On --> On: update (new pin in upstream.tsv)
```
- A disabled extension stays off when `install` runs again.
- **Swapping one:** disable the old extension, add the new one, then enable it. The core rules never change.

## 6. Install and migration

```mermaid
flowchart TD
  A([Agent pointed at repo]) --> B[Take stock of existing rules and skills, read-only]
  B --> C{Sort each item}
  C -->|covered by core or guides| D[Compare; ask about unique rules; move to local/backups]
  C -->|exact copy of an extension| E[Move to local/backups]
  C -->|not covered: own skills, workflows| F[Leave in place; report]
  C -->|machine config: keys, models, permissions| G[Do not touch]
  D & E --> H[install --dry-run, then install]
  H --> I[Check each tool: config, skills, one live prompt]
  I --> J[Report, with how to undo]
```
The full procedure is in [MIGRATE.md](../MIGRATE.md).

## 7. Progress tracking

### Starting in a project
```mermaid
flowchart TD
  s([Session in a git repo, task changes files]) --> e{PROGRESS.md in project root?}
  e -->|yes| m{"git check-ignore PROGRESS.md"}
  m -->|ignored| loc[Local mode]
  m -->|not ignored| trk[Tracked mode]
  loc & trk --> read[Read PROGRESS.md in full, then work]
  e -->|no| q1{"Ask: start progress tracking? (recommended)"}
  q1 -->|no| skip["Skip for this session<br/>nothing stored; asked again next session"]
  q1 -->|yes| q2{"Ask: local or tracked?"}
  q2 -->|"local: this machine only"| gi[Add both files to .gitignore] --> mk[Create both from templates/]
  q2 -->|"tracked: any machine, readable by anyone with repo access"| mk
  mk --> read
```
- **Local:** the files never leave the machine.
- **Tracked:** the files are committed with the related work, and committing and pushing still need approval. The agent warns you if the repository is public.
- The mode is never switched unless you ask.

### What PROGRESS.md holds
```mermaid
flowchart LR
  subgraph P["PROGRESS.md (read in full every session)"]
    direction TB
    g[Goals] --> a[Architecture] --> w[Workflow] --> gr[Guardrails] --> c[Commands] --> gt[Gotchas]
    gt --> td["Open To Do<br/>Next step, Decisions kept, tasks"] --> oi[Open Issues table] --> wd["Work done<br/>newest 20 stubs"]
  end
  subgraph A["PROGRESS-ARCHIVE.md (append-only, never read whole)"]
    e1["A1 — Trigger / Built / Verified / Open"]
    e2["A2 ..."]
    en["A120 ..."]
  end
  wd -. "stub links to its entry" .-> en
```

### Finishing a task
```mermaid
flowchart TD
  done([Code written, checks pass]) --> id["Next id:<br/>grep the archive headings"]
  id --> app["Append entry with cat >><br/>Trigger, Built, Verified, Open"]
  app --> rm[Remove the item from Open To Do or Open Issues]
  rm --> stub[Add a stub at the top of Work done]
  stub --> cap{More than 20 stubs?}
  cap -->|yes| trim[Delete the oldest stubs; the archive keeps them]
  cap -->|no| upd
  trim --> upd["Update 'Last updated' and Next step"]
  fail([A check fails]) --> issue[Add it to Open Issues; the task stays open]
```
Archive entries are immutable. To correct one, append a new entry that references it.

## 8. Token cost: how it was measured

```mermaid
flowchart LR
  subgraph mono["One always-loaded file"]
    direction TB
    m1[Core + all guides + templates + all skill bodies]
    m2[Progress history in one file, read in full]
  end
  subgraph fw["agent-rules"]
    direction TB
    f1["core.md + skill descriptions (always)"]
    f2["One guide (when its trigger applies)"]
    f3["PROGRESS.md (capped at 20 stubs)"]
    f4[One archive entry, when needed]
    f5[One skill body, when invoked]
  end
  mono -->|every request| ctx[(Context sent with each request)]
  fw -->|only what the task needs| ctx
```

- **Tokenizers:** Anthropic's `@anthropic-ai/tokenizer`, used for the README figures, and OpenAI's `o200k_base` (via `js-tiktoken`) as a cross-check. o200k counts were 5–8% lower. The Anthropic package is the tokenizer of older Claude models, so treat the figures as close estimates, not exact counts for a current model.
- **Inputs:** the files in this repo, the pinned upstream `SKILL.md` of each default extension, and a sample project:
  - a filled-in `PROGRESS.md` with 5 components, 3 decisions, 6 tasks, 3 open issues and 20 stubs (about 2,060 tokens);
  - archive entries of about 280 tokens each.
- **Scenarios:**
  - agent-rules counts only what that task loads: the core and skill descriptions always, plus the guide, `PROGRESS.md`, archive entry and skill body as each one applies.
  - The single file counts everything, every time.
- **Not counted:** the tool's own system prompt, your messages, and code the agent reads. These are the same either way.
- **Per request, not per session:** loaded text stays in the context, so it is sent again with every request. Prompt caching lowers the price of repeated text, but not the context window space it takes.
- The script ran in a throwaway folder and is not part of this repo.

## 9. Check your setup

```bash
bash ~/.agent-rules/agent-rules.sh status
```
```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File $HOME\.agent-rules\agent-rules.ps1 status
```
Example output:
```
link:  ~/.agent-rules -> repo  OK
rules:
  claude   ~/.claude/CLAUDE.md imports core.md            OK
  kilo     kilo.jsonc instructions -> core.md             OK
  copilot  ~/.copilot/instructions/agent-rules.instructions.md  OK
extensions (on/off, then where each tool sees it):
  on  ponytail           claude:linked kilo:linked copilot:via-claude
```
- **`NOT WIRED`:** run `install`.
- **`OTHER-COPY`:** a skill with the same name exists that agent-rules didn't create, so it was left alone.
- **Live check in any tool:** ask "Quote verbatim the line in your instructions that begins with '1. **Security'".
