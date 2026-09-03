---
status: proposed
created: 2026-09-03
artifact:
---

# Nightly maintenance across every Lenore repo on the owner's machine

Unattended, scheduled doc maintenance that runs on the owner's Mac for
each checked-out repository that carries the `docs-system:` marker,
producing reviewable branches and a per-repo report, never merging and
never deleting on its own.

## Why

Every doc system dies of missing maintenance: docs grow, go stale, and
stop being trusted. Lenore's maintenance is event-driven today (`/doc-
cleanup`, `/doc-health`, the landing checks) and depends on a status-line
nag being noticed inside a coding session. The owner wants the sweep to
happen whether or not anyone opens the repo.

This supersedes the settled decision "No scheduled/cron jobs for doc
maintenance" (SKILL.md, settled decisions). The reason that decision
existed still holds and shapes the design: an unattended job must never
make a judgment call that the doctrine reserves for the human (deletes,
prunes, desk changes, merges). It may compute, propose, and stage.

## What runs

One driver, `lenore-maint`, shipped by the plugin (a script in
`templates/scripts/`, installed once per machine, not per repo), with a
machine-level config `~/.lenore/maint.toml` and a repo registry
`~/.lenore/repos` that `/lenore-doc-system:setup` appends to on install
(fallback: `lenore-maint --scan ~/work` finds `CLAUDE.md` files with the
marker).

Per repo, in order, each step skippable by config:

1. **Preconditions.** Repo reachable, default branch resolvable, no
   `maint-*` branch from today. Work happens in a dedicated worktree
   `.claude/worktrees/maint-YYYY-MM-DD` from the committed default
   branch, so the owner's checkout and uncommitted work are never touched
   (same isolation as `/doc-health`). A dirty main checkout is not a
   blocker; a repo mid-rebase or mid-merge is skipped with a reason.
2. **Deterministic tier** (no model, seconds): the status line;
   hub-to-chapter drift for every spine hub; dangling pointers; playbook
   entries past the last-verified threshold; drift-prone claims whose
   named dependency version no longer matches the manifest (see the
   playbook proposal); semantic index refresh (`docs-search.py
   --refresh`, a new no-query mode); orphaned store dirs; unreflected
   experiment runs; stale desk pins; open maint branches older than 14
   days. Output is a report; nothing is edited.
3. **Judgment tier** (model, minutes, budgeted): only when the
   deterministic tier found something or the repo's doc-health is due.
   Runs the existing `doc-health-auditor` prompt headlessly (as
   `scripts/doc-health.sh` does today, `claude -p` on Sonnet) with two
   added lenses: playbook review in rotation (oldest-reviewed chapters
   first, N per night, checking named scripts, flags, paths, and config
   keys against the tree) and the hygiene rulebook over living docs
   (present-tense contract, no narration, no reviewer-directed prose).
   Edits are committed on the maint branch, small and evidence-cited, as
   the auditor already does. Deletions are listed, never performed.
4. **Session brief** refresh for the repo (separate proposal).
5. **Report.** `~/.lenore/logs/YYYY-MM-DD/<repo>.md` plus, only when
   there is something to review, the maint branch. A repo with nothing
   to do leaves no branch and no note: quiet nights are quiet.

## How the human closes the loop

- The next session's status line shows `maint: branch maint-2026-09-03
  awaits review (3 edits, 2 proposed deletions)`.
- `/lenore-doc-system:review-maint` walks the branch: shows each edit's
  evidence, applies confirmed deletions as commits on the branch, then
  asks merge-now or leave-for-later, exactly as `/doc-health` step 4
  does today. Never merges without a yes in the conversation.
- One open maint branch per repo. A new nightly run on a repo with an
  open branch refreshes the deterministic report only, and the status
  line says so. An open branch older than 14 days is flagged as stale;
  the human decides whether to drop it.

## Scheduling

- macOS: a launchd agent `~/Library/LaunchAgents/com.lenore.maint.plist`
  with `StartCalendarInterval` at a configured hour (default 03:00).
  launchd runs a missed interval on wake, so a sleeping laptop catches
  up in the morning rather than skipping.
- Linux: a user cron or systemd timer, same driver.
- Installed and removed by a new command `/lenore-doc-system:schedule`
  (propose-then-apply, shows the plist, never installs without a yes).

## Cost controls (`~/.lenore/maint.toml`)

- `repos` with per-repo `enabled`, `judgment` (on/off), `model`.
- `max_judgment_repos_per_night` (default 3, round-robin by
  least-recently-audited) and a per-night token ceiling.
- `quiet_hours` and `skip_if_on_battery`.
- Logs kept 30 days.

## What it must never do

Merge, push, delete files, touch the desk, edit journal or notebook
entries, or run in the owner's checkout. These are the doctrine's human
calls and the reason the old settled decision existed.

## Open questions

- Whether the judgment tier should use the Claude CLI headlessly (as
  doc-health.sh does) or the Agent SDK. The CLI path exists and works
  today; the SDK gives structured output and budgets. Start with the CLI.
- Whether cloud sessions need any of this. They do not run it; they see
  the status-line result of the last local run through the maint branch.

## Done condition

A repo that has not been opened for a week has, waiting in it, a maint
branch whose edits a reviewer can accept in under five minutes, a fresh
session brief, and a status line that says both exist.
