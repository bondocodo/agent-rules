# Progress tracking

Applies in a git repository when a task changes files. Skip it for questions and scratch work.

## Files
- `PROGRESS.md`: read first, in full. Section order is fixed by `~/.agent-rules/templates/PROGRESS.md`. Keep its `Last updated:` line current and fix stale statements when you see them.
- `PROGRESS-ARCHIVE.md`: append-only full logs, oldest first. Entries are immutable history: to correct one, append a new entry that references it. Never read it whole, and never open it with an editor tool that requires reading the file first.
- Never put secrets, credentials or personal data in either file, in either mode.

## Starting tracking (no `PROGRESS.md` in the project root)
Before the first file change, ask the user both questions:
1. Start progress tracking for this project? (Recommended.)
2. Local or tracked?
   - **Local:** gitignored, so the files stay on this machine only.
   - **Tracked:** committed with the project, so the files work on any machine. Anyone with access to the repository can read them, so warn the user if the repository is public.

Then follow the answer:
- **No:** skip this guide for the rest of the session. Store nothing; ask again next session.
- **Local:** add `PROGRESS.md` and `PROGRESS-ARCHIVE.md` to the project's `.gitignore`, then create both from `~/.agent-rules/templates/`.
- **Tracked:** create both from the templates and leave them out of `.gitignore`. They are committed with the related work. Committing and pushing still need approval, as for any change.

The mode of an existing project: `git check-ignore -q PROGRESS.md` succeeds means local, fails means tracked. Never switch modes unless the user asks.
Docs-only pushes (progress files, documentation) need no CI run: when the project's CI fires on every push to the default branch, include `[skip ci]` in the commit message.

## Session start and after context compaction
- Read `PROGRESS.md` before any other file and treat it as the source of truth. Do not reconstruct progress from source files.
- If the user asks to continue, do the Next step under Open To Do. Otherwise do what they asked.

## Stubs (Work done section of PROGRESS.md, newest first)
`- [A12](PROGRESS-ARCHIVE.md#a12) YYYY-MM-DD, PR #54 — <one sentence: the lasting outcome>`
- IDs A1, A2, ... are sequential per project and never reused. Give the PR number, or `no PR`.
- A stub records only what stays true. Current state (uncommitted, open, pending) goes under Open To Do or Open Issues.
- Keep the newest 20 stubs and delete older ones; the archive keeps them.
- A task is complete when its code is written and its checks pass. Update `PROGRESS.md` after every completed task, before starting the next. A failed check goes under Open Issues and the task stays open.
- When an item is finished: append its archive entry, remove it from Open To Do or Open Issues, and add its stub.
- Record file and function names, never code.

## Decisions and open issues
- Decisions kept (under Open To Do): `- Decided YYYY-MM-DD (<who>): <decision> — <why>. [A12](PROGRESS-ARCHIVE.md#a12)`. Keep only decisions that still constrain future work.
- Open Issues table: status is `Open`, `Accepted` or `Noted: <note>`. When an issue is fixed, archive it as a normal entry (Trigger = the issue, Built = the fix) and remove its row.

## Add an archive entry (append; never read the file)
```bash
cat >> PROGRESS-ARCHIVE.md <<'EOF'

## <a id="a12"></a>A12 — YYYY-MM-DD: <short title>
PR #54, branch <name>

**Trigger.** <Who asked for what, or what broke.>

**Built.** <What changed: files, functions.>

**Verified.** <Checks run and results; what was NOT verified.>

**Open.** <Follow-ups, also added to Open To Do or Open Issues. Omit if none.>
EOF
```
Optional paragraphs: **Cause.** (bugs, before Built), **Decisions.**
To find the next ID without reading the archive: `grep -oE '^## (<a id="a[0-9]+"></a>)?A[0-9]+' PROGRESS-ARCHIVE.md | tail -1`

## Read one archive entry
Only when a stub points to it or the user asks for history:
```bash
awk '/^## (<a id="a12"><\/a>)?A12( |$)/{f=1;print;next} /^## /{f=0} f' PROGRESS-ARCHIVE.md
```
