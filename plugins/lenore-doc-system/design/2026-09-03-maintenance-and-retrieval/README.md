# Maintenance and retrieval review — 2026-09-03

Second design round for the Lenore doc system, triggered by shrek's
questions about where procedural docs (Figma workflows, EC2 operations)
live, how an agent learns they exist, how the playbook stays clean, and
how semantic search fits. Kept beside the 2026-08-18 taxonomy review for
the same reason: to score what ships against what was proposed.

Filing note: under Lenore doctrine these would be `docs/proposals/`
files with `status:` front-matter and a `docs/tasks/project.md` pointer
each. This repository does not run its own doc system, so they sit here
as proposal-shaped files; `proposal-dogfood-lenore.md` argues for fixing
that, and moving these into `docs/proposals/` is its first task.

## Contents

- `proposal-playbook-hub-and-push.md` — the playbook redesign: hub from
  the first real procedure, enforced use-when/last-verified envelope,
  session-start push of the map, verified-by-use with human approval,
  scheduled review lens, drift-prone claim markers, status counters,
  path-scoped triggers as guidance. Includes the Sonnet dry-run results.
- `dry-run-report.md` — the four behavioral runs (two tasks × current
  shape vs proposed shape) and the two critique reviews, with what
  changed in the proposal because of them.
- `proposal-nightly-maintenance.md` — scheduled, unattended maintenance
  across every Lenore repo on the owner's machine. Supersedes the settled
  decision "no scheduled jobs for doc maintenance", by the owner's call.
- `proposal-session-brief.md` — the human-facing resume brief: what the
  last session or two did, where things stand, what is next.
- `proposal-cloud-semantic-search.md` — semantic search for sessions
  without Apple Silicon (cloud agents): backend selection, Jina API
  fallback, index handling.
- `proposal-dogfood-lenore.md` — evaluation of whether this repository
  should run the Lenore doc system itself, with the evidence and a
  migration plan.

## Standing constraints (carried from the 2026-08-18 round, still binding)

- No decision records, no entry IDs, no hand-maintained indexes beyond a
  spine hub's one-line-per-chapter map.
- Anti-sprawl limits are enforced by hooks or they are advisory.
- Deleting or pruning doc content shows the diff and waits for the human.

## New constraints from this round (owner, 2026-09-03)

- Semantic search is a first-step discovery aid, not a replacement for
  the hub and grep. The Apple-Silicon-only limitation is a fact about the
  owner's machines, not a design reason; cloud sessions need a fallback.
- Living docs are present-tense contract. History appears only where it
  prevents a regression, phrased as a standing fact ("doing Y breaks Z,
  so we keep this shape"), without dates or references.
- Claims that depend on an external version or behavior are flagged for
  periodic re-verification without re-verifying every line every time.
- Maintenance is scheduled and unattended; anything destructive still
  waits for the human.
