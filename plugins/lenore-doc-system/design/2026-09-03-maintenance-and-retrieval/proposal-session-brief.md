---
status: proposed
created: 2026-09-03
artifact:
---

# Session brief — what we were doing, where it stands, what is next

A short, regenerated brief the human reads when returning to a project:
the last session or two in plain words, the current state, and the next
steps. Produced by the nightly maintenance run and on demand, delivered
in chat at the start of a session after a gap.

## Why

The owner reads chat, not files (the 2026-08-18 workflow-fit review found
zero doc opens by the human across 101 turns). Returning to a project
after days means re-deriving context from `git log`, journal entries, the
branch task file, and open bugs. That derivation is mechanical and
should be done for them.

## Constraints from doctrine

- Not a tracking doc. `state.md`, `STATUS.md`, `HANDOFF.md` are on the
  deny list because hand-kept status rots and becomes false authority.
  The brief is **derived, regenerated, and gitignored**: it lives at
  `.lenore/brief.md`, is rebuilt from committed sources, and can never be
  the only place a fact lives. Anyone on any machine can regenerate it.
- Not a journal entry. The journal records milestones at milestone
  cadence; the brief summarizes a time window and is thrown away.

## Content (target: under 30 lines)

1. **Header line.** Repo, branch or branches with recent commits, last
   activity date, days since.
2. **Last session or two.** Derived from commits in the trailing window
   (grouped by day and branch), the last two journal entries verbatim
   (they are already one-sentence-first), and the branch task file's most
   recent items. Session boundaries are approximated by commit-time gaps
   longer than six hours.
3. **Where things stand.** Open branch task files and their open items;
   open bugs (count and titles); in-flight openspec changes with tasks
   checked over total; proposals still `proposed` or `deferred`;
   experiments `exploring` with their last run.
4. **Next.** The first five lines of `## Next` in `docs/tasks/project.md`.
5. **Needs you.** Stale desk pins, a maint branch awaiting review, a
   doc-health nag, unpointed proposals, a landing whose branch task file
   is still open.

## Generation

- `scripts/lenore-brief.py`, deterministic by default: everything above
  is computable from git and the doc tree. Fast enough for SessionStart.
- Optional narrative pass (config flag): a cheap model writes the
  three-sentence "what we were doing" paragraph from the same inputs.
  Off by default; on when the nightly run has budget.
- Runs at: nightly maintenance (writes `.lenore/brief.md`); on demand via
  `/lenore-doc-system:resume`; and the plugin's SessionStart hook prints
  the brief in full when the gap since the last commit or session is
  over twelve hours, otherwise one line saying it exists. That keeps the
  push bounded while giving the human the context in the chat they read.

## Relationship to the stakeholder brief

`/lenore-doc-system:stakeholder-brief` is a compiled HTML document for
non-technical readers at a landing. This brief is a technical resume note
for the owner and their agent at a session start. Different readers,
different cadence; they share nothing but the word.

## Open questions

- Whether the brief should also be pushed outside the terminal (a
  notification, an email digest across all repos from the nightly run).
  Useful and cheap once the generator exists; deferred until the in-chat
  version has been used for a few weeks.
- Whether cloud sessions should regenerate it at start. Yes when the
  script is present: it is deterministic and reads only the tree.

## Done condition

Opening a project after a week shows, before the first prompt, what was
done last, what is open, and what is next, in under thirty lines, and
nothing in that brief is stored anywhere else as authority.
