---
status: proposed
created: 2026-09-03
artifact:
---

# Playbook: hub from day one, enforced envelope, pushed map, guarded actions

The playbook is the spine file that holds procedures, evaluated tools,
and adopted conclusions. Today it has no enforced shape, no section
index, no push, and no sweep beyond the occasional health audit. This
proposal gives it all four, within the doctrine's limits, revised after
the 2026-09-03 Sonnet dry run (`dry-run-report.md`).

## 1. Shape

`docs/playbook.md` is a hub from the first real procedure. Fixed `##`
sections, in this order: Procedures, Tools, Adopted research
conclusions, Retired candidates.

- **Chapters** `docs/playbook/<slug>.md` for any procedure longer than
  about fifteen lines. File opens with:

  ```
  # <slug>
  use when: <one line, verb-first, in the words a user would say>
  last-verified: YYYY-MM-DD
  guards: <optional; command prefixes and paths, comma-separated>
  ```

- **Hub lines** under Procedures, one per chapter:
  `- playbook/<slug>.md — use when: <the chapter's line, verbatim>`.
  No date on the hub line. The chapter is the source of truth; the hub
  line is its display.
- **Inline entries** (tools, one-paragraph procedures) as
  `### <slug>` under the right section, followed by `use when:` and
  `last-verified:` lines.
- **Use-when writing rule:** one line, at most 120 characters,
  verb-first, front-loaded with the literal phrases a user would type
  ("staging or prod won't start, is down, or a deploy fails"). The dry
  run showed the pushed map works by lexical overlap with the user's
  words; write for that.

`caveats.md` keeps its shape (named `##` entries with a Validity
ladder) and gains nothing here except being listed by `browse.py` at
entry level.

## 2. Enforcement (pre-commit shape check, blocking like other shape rules)

On any commit touching `docs/playbook.md` or `docs/playbook/*.md`,
checked on the post-commit tree so a removed chapter is caught whenever
the hub is stale:

- Every chapter has `use when:` and `last-verified:` in its first six
  lines; `use when:` is one line, at most 120 characters; the date
  parses.
- Every chapter has exactly one hub line, and the hub line's text after
  the em dash equals the chapter's `use when:` line verbatim. On
  failure the hook prints the corrected hub line to paste.
- Every hub line resolves to an existing chapter.
- Every `###` entry under Tools or Procedures carries `use when:` and
  `last-verified:`. The four `##` section headers are whitelisted and
  never checked as entries.
- A change to any `last-verified:` line is rejected unless
  `LENORE_VERIFY_OK=1` is set, which only the landing flow and the
  maintenance review set. The rules block says so; the commit lint
  flags an agent setting it by hand.

False-positive risks and their handling: wrapped use-when text (the cap
forbids it), unusual slugs (slug charset `[a-z0-9-]`), a chapter that
is really a hazard (route to caveats; the hook's message says so).

## 3. Push: the map at session start

`scripts/doc-status.sh` prints a second line after the status line,
computed from chapter files (not from the hub, so it cannot disagree
with the source of truth):

```
playbook (N): ec2-ops — staging or prod won't start, is down, or a deploy fails · figma-to-code — implementing or updating a screen from the Figma file · … · +K more: scripts/browse.py spine --plain
```

- At most 15 entries, hub order; the true overflow count is printed.
- Informational only. The imperative lives in the rules block.
- Reprinted on resume, clear, and compaction, which is why the cap is
  small.
- One trailing clause when semantic search is available: `· not
  listed? scripts/docs-search.py "<situation>"`.

## 4. Rules block additions (managed span, root CLAUDE.md)

> Before any operational or workflow task (deploying or touching
> infrastructure, design-tool work, tests and CI, releases, data
> capture), read the use-when lines in docs/playbook.md and follow the
> matching chapter; the session-start line lists them. When a procedure
> works as written, record it as one line under `## Verified` in the
> branch task file (chapter, what was exercised, on what); never edit
> `last-verified:` yourself. When a procedure does not work as written,
> fix the chapter in the same change or file a bug.

## 5. Verified by use, with human approval

The agent never stamps. Evidence accumulates as one line per use in the
branch task file's `## Verified` section. Two places consume it:

- **Landing (interactive):** step 4 lists the verified lines and asks
  which to stamp; confirmed stamps go in the landing commit. Autonomous
  landings move the lines to `project.md` tagged unreviewed, like other
  branch-task items.
- **Maintenance review:** the nightly run collects unconsumed verified
  lines across branch task files and lists them in the maint branch for
  the same yes/no.

The B ops dry-run agent stamped a date on the evidence of a sandbox
stub; this design makes that impossible without a human.

## 6. Scheduled review regardless of age

The nightly maintenance run (separate proposal) carries a playbook lens:
each night, the N least-recently-verified chapters (default 2) are
re-read against the tree. Deterministic checks first: every script,
path, flag, config key, and command the chapter names exists and
matches (`deploy/ec2.sh start|stop|status` is greppable against the
script's own usage line). Then a judgment pass on what the deterministic
check could not settle. Edits land on the maint branch with evidence;
nothing is stamped without the human's yes in the review.

Cost: two chapters per night per repo, a few thousand tokens.

## 7. Drift-prone claims: `[verify: <condition>]`

Living docs are present-tense contract. A "why" that keeps a step from
being reverted is written as a standing fact ("a raw `aws ec2 start`
skips the health wait and leaves the ALB on a cold host, so lifecycle
goes through the script"), with no dates or references. Some of those
facts depend on an external version or behavior and will silently go
false. Mark those, and only those, inline:

```
`df.append` is gone, so we build a list and concat once [verify: pandas >=3].
The ALB health path is /health [verify: when infra/alb.tf changes].
```

- The marker is a maintenance trigger, not a classification tag, on the
  same footing as `last-verified:`. One regex finds them all.
- **Machine-checkable conditions** (a package and a constraint) are
  compared nightly against the repo's manifest or lockfile
  (`pyproject.toml`, `package.json`, `Package.swift`, `uv.lock`); a
  violated or changed constraint flags that claim for the judgment
  pass. Nothing else in the file is re-verified.
- **Path conditions** (`when <path> changes`) flag when that path
  changed since the chapter's last-verified date.
- **Plain conditions** are reviewed only in the rotation of section 6.
- The status line counts flagged claims (`verify-due: N`).

Hazards that stand on their own still go to `docs/caveats.md` with a
Validity ladder; the marker is for the one-clause reasons embedded in
procedures and system chapters.

## 8. Guards: fire at the moment of risk

A chapter may carry `guards: aws ec2, terraform apply, deploy/`. The
plugin's existing PreToolUse hook on Bash (where the landing merge guard
lives) greps chapter `guards:` lines; when a command starts with a
listed prefix or touches a listed path, it blocks that one attempt and
prints the chapter path and use-when line; the identical retry
proceeds (warn-once, the landing guard's pattern). This is what makes
an agent read the chapter several turns after the session-start line
scrolled away. Codex gets the same through `.codex/hooks.json`.

Nested `CLAUDE.md` files in dangerous directories remain valid,
user-authored guidance (harness-native, zero cost until the directory
is touched, Codex honors nested `AGENTS.md`), documented in
doc-guidance.md with a cap of three per repo. The guard line is the
portable mechanism; the nested file is the belt to its braces.

## 9. Status counters (`doc-status.sh`)

Counters, never blockers, printed only when nonzero:

- `playbook-stale: N` — chapters or inline entries with last-verified
  older than 90 days.
- `playbook-drift: N` — hub lines that do not match their chapter, or
  chapters with no hub line (also hook-blocked at commit; the counter
  catches clones and merges that bypassed hooks).
- `playbook-entries: N (soft cap 20)` — consolidate before adding.
- `verify-due: N` — section 7.
- `verified-pending: N` — unconsumed `## Verified` lines awaiting a
  human.

`/doc-cleanup` gains a step: propose retiring entries stale past 180
days that no `## Verified` line has touched, human-confirmed.

## 10. Computed index

`browse.py spine --plain` lists chapters with their use-when line as
the summary, inline `###` entries the same way, and caveat entries by
name; structural `##` headers are not rows. This is the table of
contents, computed live; no hand-maintained index is added anywhere.

## 11. Semantic search as the first step

- `lenore-docs.py recall "<situation>"` becomes a subcommand (today
  recall runs only inside `proposal` and `experiment`). It searches the
  index when present, else greps hub use-when lines and note summaries,
  and prints pointers.
- Recall also runs before `note --research`, `task`, and `bug` create
  their files, for duplicate detection, and before `proposal` writes
  (today it runs after the file exists).
- Optional UserPromptSubmit hook (off by default until measured): embed
  the user's prompt, and when the top hit is a playbook chapter or a
  spine entry above a confidence threshold, inject one line naming it.
  Precedent: the code-intel plugin's intent router. Cost about one
  second per prompt on a Mac; the cloud search proposal removes the
  platform limit.

## 12. Commit-time hygiene on the spine

`doc-lint.sh` today lints journal, notes, bugs, tasks, and notebook
entries. Extend its trigger to `docs/system*`, `docs/caveats*`,
`docs/playbook*` for two rulebook checks only: history narration and
reviewer-directed prose. The corpus-wide version stays in the
maintenance and health lenses. Both halves, as the owner asked.

## Migration for existing repos

`/lenore-doc-system:setup`'s upgrade path: split inline procedures
longer than fifteen lines into chapters, generate hub lines from their
use-when lines, add `last-verified:` from the file's last commit date,
report what it did. Propose-then-apply, as always.

## Done condition

An agent given "staging is down" in a repo with forty docs reads the
hub and the ec2 chapter before any code, is stopped by the guard if it
reaches for `aws ec2` directly, records the run as evidence, and the
date moves only when a human says so.
