# Progress tracking

Applies in a git repository when a task changes files. Skip it for questions and scratch work.

## Files
- `PROGRESS.md`: small, read first. Sections: Architecture (at most 10 lines), Status (stubs), Known issues, Next step.
- `PROGRESS-ARCHIVE.md`: append-only full logs, oldest first. Never read it whole, and never open it with an editor tool that requires reading the file first.
- Both are gitignored and never committed. When creating them, first add both to the project's `.gitignore`. Templates: `~/.agent-rules/templates/`.
- Docs-only pushes (progress files, documentation) need no CI run: when the project's CI fires on every push to the default branch, include `[skip ci]` in the commit message.

## Session start and after context compaction
- Read `PROGRESS.md` before any other file and treat it as the source of truth. Do not reconstruct progress from source files.
- If the user asks to continue, do the Next step. Otherwise do what they asked.

## Stubs (Status section of PROGRESS.md, newest first)
`- [A12](PROGRESS-ARCHIVE.md#a12) PR #54 — <one sentence: the lasting outcome>`
- IDs A1, A2, ... are sequential per project and never reused. Give the PR number, or `(no PR)`.
- A stub records only what stays true. Current state (uncommitted, open, pending) goes under Next step or Known issues.
- Keep the newest 20 stubs and delete older ones; the archive keeps them.
- A task is complete when its code is written and its checks pass. Update `PROGRESS.md` after every completed task, before starting the next. A failed check goes under Known issues and the task stays open.
- Record file and function names, never code.

## Add an archive entry (append; never read the file)
```bash
cat >> PROGRESS-ARCHIVE.md <<'EOF'

## <a id="a12"></a>A12 — <short title>
- PR #54, branch <name>
- What changed (files, functions), checks run, evidence.
EOF
```
To find the next ID without reading the archive: `grep -oE '^## (<a id="a[0-9]+"></a>)?A[0-9]+' PROGRESS-ARCHIVE.md | tail -1`

## Read one archive entry
Only when a stub points to it or the user asks for history:
```bash
awk '/^## (<a id="a12"><\/a>)?A12( |$)/{f=1;print;next} /^## /{f=0} f' PROGRESS-ARCHIVE.md
```
