# agent-rules

One set of rules, plus a shared project memory, for every AI coding agent, harness and app. Clone the repo on any machine and run one script. Claude Code, Kilo and GitHub Copilot then load the same rules through a pointer, never a copy, so there is one place to edit and nothing drifts. Rules load in layers: a small core every session, and everything else only when a task needs it. Each project keeps its state in progress files, so any agent, in any tool, on any machine, picks up where the last one stopped.

Every agent works under the same priorities:
1. Security, safety and privacy.
2. Performance.
3. Readable code.

Every agent also follows the same working rules: state only verified facts, ask before major or destructive changes and before pushing, and keep docs true.

## How it's built

| Layer | What it holds | Loaded |
|---|---|---|
| **Core** (`core.md`, about 750 tokens) | Priorities, facts, autonomy, docs, context economy, and a table of when to open each guide | Every session |
| **Guides** (`guides/`) | Progress tracking, testing, commit and PR writing | Only when the core's trigger for that guide applies |
| **Project memory** (`PROGRESS.md`, `PROGRESS-ARCHIVE.md` in each project) | Current state: goals, architecture, workflow, guardrails, decisions, open work, the newest 20 finished tasks. Plus an append-only archive of every finished task | `PROGRESS.md` at session start; one archive entry by id, only when needed |
| **Templates** (`templates/`) | Starting `PROGRESS.md` and `PROGRESS-ARCHIVE.md` | When a project starts tracking. The agent first asks whether to track, and whether the files stay local (gitignored) or are committed |
| **Extensions** (`extensions/`) | Optional skills: pinned third-party ones (caveman, ponytail) and your own | Names and descriptions every session; a skill's body only when it is invoked |
| **Installer** (`agent-rules.sh`, `agent-rules.ps1`) | Links `~/.agent-rules` to this repo and adds one pointer per tool | Once per machine; `status` checks it |

Diagrams and per-tool userflows: [docs/how-it-works.md](docs/how-it-works.md). To check a machine, run `bash agent-rules.sh status` (Windows: `agent-rules.ps1 status`).

## Why agent-rules

Projects grow, and so does what an agent needs to know about them. The usual approach is one instructions file per tool, read on every request, with history piled on top. It breaks down in four ways:
- **Maintenance:** rules are copied into each tool and drift apart.
- **Knowledge:** each new session or agent rediscovers the project and argues settled decisions again.
- **Context:** the rules crowd out the actual work, and small windows can't hold them at all.
- **Cost:** you pay for the same text on every request.

agent-rules keeps one source, keeps the always-loaded part small, and keeps project knowledge where any agent can find it.

### 1. Many agents, one framework, less maintenance
```mermaid
flowchart TD
  subgraph before["Before: one copy per tool"]
    r1[CLAUDE.md rules] ~~~ r2[Kilo rules] ~~~ r3[Copilot instructions]
    e1([Rule change]) --> r1 & r2 & r3
  end
  subgraph after["agent-rules: one source"]
    core[core.md + guides] --> t1[Claude Code] & t2[Kilo] & t3[Copilot] & t4[Subagents and new tools]
    e2([Rule change]) --> core
  end
```
- **A rule change is one edit, and every tool picks it up on its next session.** Nothing is copied, so copies can't drift apart and one tool can't follow stale rules.
- **Every agent and subagent inherits the same priorities and safeguards**, whichever tool runs it.
- **Each subagent starts fresh and loads the rules again.** With agent-rules that costs about 860 tokens each. With one file it costs about 6k (rules only) or about 36k (100-entry history). Five fresh subagents save about 26k or about 177k tokens.
- **Adding a tool means adding one pointer** (see [docs/how-it-works.md](docs/how-it-works.md#1-one-source-many-pointers)), not writing another copy of the rules.

### 2. Knowledge transfer as the project grows
```mermaid
flowchart LR
  s1["Session 1<br/>(Claude Code, laptop)"] -->|finishes task| P[("PROGRESS.md<br/>+ archive")]
  P -->|"reads current state<br/>(goals, decisions, next step)"| s2["Session 2<br/>(Kilo, desktop)"]
  s2 -->|finishes task| P
  P --> s3["Session 3<br/>(Copilot, new agent)"]
  P -. "one entry, by id,<br/>only when needed" .-> s3
```
- **Every session starts from the same facts:** what the project is for, how it is built, which decisions are settled and why, what is open, and the next step.
- **History is kept, but it isn't loaded.** Each finished task leaves a full entry (Trigger, Built, Verified) that any later agent can pull up by id. The archive can grow without limit, but each session still reads one fixed-size `PROGRESS.md`.
- **Tracked mode moves this knowledge across machines and people:** clone the repo and the next agent has it. Local mode keeps it on one machine.

### 3. Proper context in small context windows
The rules take the same number of tokens in every session. The smaller the window, the larger the share they take:

| Context window | agent-rules, full task (4,607) | One file, rules only (5,987) | One file + 100-entry history (36,244) |
|---|---:|---:|---:|
| 8k (small local models) | 58% | 75% | does not fit |
| 32k | 14% | 19% | does not fit |
| 128k | 4% | 5% | 28% |
| 200k | 2% | 3% | 18% |

With one file, a grown project cannot run in a 32k window at all. With agent-rules, the same project still leaves 86% of a 32k window for code and conversation. This makes smaller, cheaper models and sessions practical: they get the context they need instead of every rule and every past task.

### 4. Cost savings, measured
Rules a tool loads stay in the context and are sent again with every request in the session, so every token saved is saved on every request. The figures below are measured: token counts per request, made with Anthropic's tokenizer as described in [docs/how-it-works.md](docs/how-it-works.md#8-token-cost-how-it-was-measured), with the percentages worked out from them.

| Scenario | agent-rules | vs one file, rules only (5,987) | vs one file + 100-entry history (36,244) |
|---|---:|---:|---:|
| Question, no file changes | 863 | −86% | −98% |
| New project: set up tracking | 2,684 | −55% | −93% |
| Code change in a tracked repo | 4,033 | −33% | −89% |
| Code change + tests | 4,165 | −30% | −89% |
| Full task to PR | 4,607 | −23% | −87% |
| Full task to PR + one skill | 5,842 | −2% | −84% |

```mermaid
xychart-beta
  title "Tokens per request: agent-rules (bars) vs one always-loaded file (lines)"
  x-axis ["Question", "New project", "Code change", "+ tests", "Full task to PR", "+ one skill"]
  y-axis "Tokens" 0 --> 40000
  bar [863, 2684, 4033, 4165, 4607, 5842]
  line [36244, 36244, 36244, 36244, 36244, 36244]
  line [5987, 5987, 5987, 5987, 5987, 5987]
```
Bars: agent-rules. Upper line: everything in one file, plus progress history of 100 entries kept in one file read in full. Lower line: everything in one file, rules only.

The saving grows with the project, because one file grows with history and agent-rules stays flat:

| Finished tasks in history | One file | agent-rules | Saving |
|---|---:|---:|---:|
| 10 | 10,864 | 4,607 | −58% |
| 50 | 22,144 | 4,607 | −79% |
| 100 | 36,244 | 4,607 | −87% |
| 200 | 64,444 | 4,607 | −93% |

```mermaid
xychart-beta
  title "Tokens per request as history grows (full task to PR)"
  x-axis "Finished tasks in history" [10, 50, 100, 200]
  y-axis "Tokens" 0 --> 66000
  line [10864, 22144, 36244, 64444]
  line [4607, 4607, 4607, 4607]
```
Upper line: one file. Lower line: agent-rules.

The figures below are a projection from the owner's measured usage: 26 sessions and 375 requests a month (about 14 requests per session), on a project with 100 finished tasks:

| | Reduction | Tokens saved per session | Tokens saved per month | Opus 5.5 ($4) | Sonnet 5.5 ($2) | Haiku 5.5 ($0.10) | GPT-6 Luna ($0.10) |
|---|---:|---:|---:|---:|---:|---:|---:|
| vs one file, rules only | 23% | 19,320 | 517,500 | $2.07/mo ($25/yr) | $1.03/mo ($12/yr) | $0.05/mo ($0.62/yr) | $0.05/mo ($0.62/yr) |
| vs one file + 100-entry history | 87% | 442,918 | 11,863,875 | $47.46/mo ($569/yr) | $23.73/mo ($285/yr) | $1.19/mo ($14/yr) | $1.19/mo ($14/yr) |

The dollar columns show input cost saved per month at each model's standard input price per million tokens, as of December 2026:
- **Claude:** Anthropic's first-party API rates. Haiku 5.5's rate applies to prompts up to 100K tokens.
- **GPT-6 Luna:** OpenAI's standard rate, as reported by third-party price trackers.

Prices change, so recheck them before relying on these figures. Savings scale with requests per month: to estimate your own, multiply 31,637 tokens saved per request (100-entry history) or 1,380 (rules only) by your monthly requests and your model's price per million input tokens.

Prompt caching bills repeated text at a lower rate, so the real dollar saving is smaller when caching applies. The context window saving in the table above does not change with caching.

**GitHub Copilot (AI credits).** Copilot bills model use in AI credits. One credit is $0.01, and each model is charged per token at its listed rate, so the credit figures follow directly from the dollar figures above. These figures assume each seat includes 2,000 credits a month in the organization's shared pool. Usage beyond the pool is billed at $0.01 per credit. The table shows credits spent each month on the rules alone, at the same usage (375 requests a month):

| Model | One file + 100-entry history | agent-rules | Credits saved / month | Share of a seat's 2,000 credits (one file → agent-rules) | Overage per seat / month (one file → agent-rules) | USD saved / month at $0.01 per credit |
|---|---:|---:|---:|---:|---:|---:|
| Claude Opus 5.5 | 5,437 | 691 | 4,746 | 272% → 35% | $34.37 → $0 | $47.46 |
| Claude Sonnet 5.5 | 2,718 | 346 | 2,373 | 136% → 17% | $7.18 → $0 | $23.73 |
| Claude Haiku 5.5 | 136 | 17 | 119 | 7% → 0.9% | $0 → $0 | $1.19 |
| GPT-6 Luna | 136 | 17 | 119 | 7% → 0.9% | $0 → $0 | $1.19 |

- **With one file, the rules alone overrun a seat** on both Opus 5.5 (2.7 times the seat's credits) and Sonnet 5.5 (1.4 times), before any actual coding.
- **With agent-rules, the rules stay inside the seat's credits on every model.** They leave about 1,300 credits for real work on Opus 5.5 and about 1,650 on Sonnet 5.5.
- **Haiku 5.5 and GPT-6 Luna stay inside the pool either way**, so the saving there is headroom for real work, not cash.
- **Paying per credit with no seat pool:** every credit saved is $0.01, so the last column is the cash saving.

These figures count uncached input tokens. They come from third-party guides that agree with each other; GitHub's own pricing page couldn't be reached when this was written. Check [GitHub's models and pricing page](https://docs.github.com/en/copilot/reference/copilot-billing/models-and-pricing) before relying on them.

The owner's own measurement on the reference machine went from about 38k to about 7k tokens per prompt (−82%). That fits the 100-entry row.

**Not included: savings from the default extensions.** The installer enables [caveman](https://github.com/JuliusBrussee/caveman), [ponytail](https://github.com/DietrichGebert/ponytail) and [hallmark](https://github.com/Nutlope/hallmark) by default, and `core.md` tells tools without a skill system where to find them. Hallmark's body is only loaded when a design build is invoked, so it costs nothing on prompts that don't build pages. The figures above count only what loading them costs: their descriptions in every row, and one skill body in the "+ one skill" row. They leave out what using them saves:
- **caveman:** terse answers that keep every technical fact. This cuts output tokens on every reply.
- **ponytail:** the smallest change that fully solves the task, with a reply readable in one pass. This means fewer lines written and fewer tokens spent on output and on later reviews.

These savings depend on the task and the model, so they weren't measured here. Once a skill saves more than its body costs to load (about 1,200 tokens for caveman), the total saving is larger than the figures above show.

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
| [hallmark](https://github.com/Nutlope/hallmark) | Anti-AI-slop design skill: themed pages built and linted against AI-slop tells | MIT |

Only the skill folder and the license files are downloaded, from the exact pinned commit; nothing is executed. The upstream hooks, proxy and installers are not used. See [THIRD_PARTY.md](THIRD_PARTY.md) for license and trademark notes.

## Per-project progress tracking

In a project, agents keep a `PROGRESS.md` (current state, plus the newest 20 one-line stubs) and an append-only `PROGRESS-ARCHIVE.md`. They read single archive entries by ID and never load the whole archive. In a repository that has no `PROGRESS.md`, agents first ask whether to start tracking and whether the files should be local (gitignored) or tracked (committed). Details are in [guides/progress.md](guides/progress.md).
