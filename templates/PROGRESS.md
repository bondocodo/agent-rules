# PROGRESS

Single source of truth for the current state of the <PROJECT> project: goals, architecture, workflow, guardrails, open work and open issues.
Last updated: YYYY-MM-DD (<short reason>).

**How to use this file.** Read this file first and in full. Open [PROGRESS-ARCHIVE.md](PROGRESS-ARCHIVE.md) only for the entries a task needs; the "Work done" stubs link to them. Follow `~/.agent-rules/guides/progress.md`.

## Goals

- <Outcome the project exists for.>
- <Priorities, e.g. "Accuracy first, then time and cost.">

## Architecture

| Component | Launch / entry point | Purpose |
|---|---|---|
| **<Name>** (`<path>`) | `<command>` | <What it does> |

- **Repo layout:** <folders and what is gitignored>.
- **Runtime:** <language, dependencies>.
- **External APIs:** <systems, and how they authenticate (never the secret itself)>.

## Workflow

1. **<Step>** (<who>): <what happens>.

## Guardrails

- <Project-specific safety rules.>

## Commands

| Need | Command |
|---|---|
| <Tests> | `<command>` (expect N passed) |

## Gotchas

- <Non-obvious pitfall and the workaround.>

## Open To Do

Next step: <one concrete action, including any current state: branch, uncommitted work, open PR>.

Decisions kept:
- Decided YYYY-MM-DD (<who>): <decision> — <why>. [A1](PROGRESS-ARCHIVE.md#a1)

<Owner / group name>:
- [ ] <Task>

Later (optional):
- [ ] <Task>

## Open Issues

| Issue | Impact | Status |
|---|---|---|
| <Issue> (`<file>`, `<function>`) | <Effect> | Open / Accepted / Noted: <note> |

## Work done

Newest first, at most 20; older entries stay in [PROGRESS-ARCHIVE.md](PROGRESS-ARCHIVE.md).

- [A1](PROGRESS-ARCHIVE.md#a1) YYYY-MM-DD, no PR — <one sentence: the lasting outcome>
