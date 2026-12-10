# Progress archive

Append-only, oldest first. Entries are immutable: to correct one, append a new entry that references it. Add entries with `cat >> PROGRESS-ARCHIVE.md`; read one with the awk command in `~/.agent-rules/guides/progress.md`. Statements such as "open" or "uncommitted" describe the state on the entry's date; `PROGRESS.md` has the current state.

## <a id="a1"></a>A1 — YYYY-MM-DD: <short title>
PR, branch

**Trigger.** <Who asked for what, or what broke.>

**Built.** <What changed: files, functions.>

**Verified.** <Checks run and results; what was NOT verified.>
