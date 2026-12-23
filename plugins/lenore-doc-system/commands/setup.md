---
description: Detect or install the Lenore doc system in this repo (propose-then-apply)
argument-hint: "[--write]"
allowed-tools: Bash(git:*), Bash(chmod:*), Bash(mkdir:*), Bash(ln:*), Bash(test:*), Read, Write, Edit, Glob, Grep
---

Set up the Lenore doc system (see the `doc-system` skill for the full
doctrine) in the current repository. This is **propose-then-apply**: show
the plan, apply only after the user confirms.

## 0. Resolve the docs root

- If root `CLAUDE.md` already has a line starting with `docs-root: `, that
  path is the docs root for the rest of this flow — use it silently
  (idempotent re-runs, including re-running `/setup` from a different
  worktree that already has the line via a prior commit on this branch).
- Otherwise ask the user for a docs root, defaulting to `docs`. Most repos
  should just accept the default; a custom root (e.g. `shrek/docs`) is for
  a shared repo where the top-level `docs/` is used by other authors or
  tooling not running Lenore, and this author wants an isolated tree.
- **Everywhere below, `docs/` means `<docs-root>/`** — every directory,
  file, and symlink path in the rest of this file is relative to the
  resolved root, not necessarily literal `docs/`.
- If the resolved root is non-default (anything other than `docs`), the
  `docs-system:` marker line written in step 3 gets a sibling line:
  `docs-root: <root>` — added to the same `CLAUDE.md` edit, same commit.
  Nothing is written for the default root; the scripts' resolver already
  falls back to `docs` when the line is absent.

## 1. Detect current state

- Detect an existing install by **any** of these signals — treat the repo
  as installed if at least one holds; never classify as fresh while any is
  present (blind-appending the rules block onto a repo that already has
  rules is the single most damaging failure mode):
  - `.githooks/pre-commit` exists **and** contains a lenore signature
    (grep it for `denied_names`) — a bare `.githooks/pre-commit` without
    that signature is someone else's hook framework: stop and ask, don't
    assume either way;
  - `<docs-root>/journal/` or `<docs-root>/log/` exists (root resolved per
    step 0);
  - `CLAUDE.md` contains a `docs-system:` line or a line beginning with
    `<!-- lenore:rules:start` (a partial install — rules appended but
    machinery never created — must land in the upgrade path, not fresh).
  The `docs-system:` marker (or the start-marker's tier annotation) tells
  you the tier; if the two disagree, ask the user which is right.
- If artifacts are found: this is an **upgrade**. Diff the repo's copies of
  `.githooks/pre-commit`, `.githooks/pre-push`, `.githooks/pre-merge-commit`,
  `.githooks/commit-msg`, `scripts/doc-status.sh`, `scripts/browse.py`,
  `scripts/docs-search.py`, `scripts/lenore-docs.py`, `scripts/doc-lint.sh`,
  `scripts/doc-lint-judge.md`, `scripts/doc-hygiene-rules.md`,
  `scripts/doc-health.sh`, `scripts/doc-health-auditor.md`,
  `scripts/land-guard.sh`, `scripts/truth-candidates.sh`,
  `scripts/code-doc-sync-reviewer.md`, `scripts/reverse-drift-check.md`,
  `.codex/hooks.json`,
  `docs/CLAUDE.md` against this plugin's `templates/` — propose replacing
  any that differ, and report the diffs. Do not touch `docs/journal/`,
  `docs/notes/`, or other content.
  **`.lenore/` migration (pre-0.8.0 installs):** all repo-local generated
  state now lives under one gitignored `.lenore/` dir — the embeddings
  index moved from `.docs-embeddings/` to `.lenore/embeddings/`
  (docs-search.py migrates the dir automatically on its next run; a
  manual `mv` also works) and warn-once stamps moved from
  `.git/lenore-*` to `.lenore/stamps/` (delete old stamps in `.git/`;
  a lost stamp only re-arms one warning). Update the repo's
  `.gitignore`: the old `.docs-embeddings` line becomes `.lenore/`
  (the gitignore-snippet diff step below covers this — show the diff).
  For the rules block in root `CLAUDE.md`: the managed span starts at the
  line **beginning with** `<!-- lenore:rules:start` (the shipped marker
  carries a tier annotation and warning text after that prefix — match the
  prefix, never the full literal) and runs through the first subsequent
  `<!-- lenore:rules:end -->` line, inclusive. If the span is present,
  replace exactly that span with the current tier's rules block, showing a
  diff first for any local edits inside it; everything outside the span —
  project-specific rules, qualifiers, exceptions — is never touched.
  Edge cases: a start marker with **no** end marker is a damaged span —
  never replace start-to-end-of-file; fall through to the legacy merge
  path below. **Multiple** start markers (a legacy double-append): replace
  the first span and include the deletion of the later span(s) in the
  shown diff — never silently leave a stale second block. If the repo has
  rules but no markers (legacy), do NOT append: show the user the current
  rules next to the template block, propose a merge that wraps the managed
  portion in the markers while keeping every project-specific qualifier
  outside them, and apply only what they confirm.
- If no artifacts are found: this is a **fresh install** — go to step 2.
- **Activation check — always run, on both upgrade and fresh install.**
  The `docs-system:` marker being present in `CLAUDE.md` only means the
  system was installed *once*; it does not mean *this clone* is active
  (`core.hooksPath` is local config that a `git clone` never carries over,
  and gitignored directories vanish on clone too). So regardless of which
  branch above you took, always also verify and repair:
  - `git config core.hooksPath` is `.githooks` (set it if missing or
    unset — see the "existing hooks" note below if it's set to something
    else).
  - `.githooks/pre-commit`, `.githooks/pre-push`, `.githooks/pre-merge-commit`,
    `.githooks/commit-msg`
    exist and are executable (`chmod +x` if not, restore from `templates/`
    if missing).
  - `AGENTS.md -> CLAUDE.md` exists at repo root and `docs/AGENTS.md ->
    CLAUDE.md` exists beside `docs/CLAUDE.md` (Tier 1) — recreate any
    missing symlink.
  - `docs/desk/` and `tmp/` exist (Tier 1) — both are gitignored and so
    do not survive a clone; recreate if missing.
  - `data/datasets/` and `data/experiments/` exist (Tier 1) — the store
    is gitignored and vanishes on clone; recreate if missing, and for
    each `experiments/*/data` symlink whose store dir is absent,
    `mkdir -p` the `{regen,keep,out}` trio so the symlink isn't dangling.
    **In a linked worktree** (`git rev-parse --git-dir` ≠
    `--git-common-dir`): do NOT create real store dirs — create/repair the
    single symlink `data -> <main worktree>/data` instead, so run-id
    reservation stays atomic across worktrees.
  - `experiments/PROMOTIONS.md` exists once any experiment does —
    scaffold it if missing (see the fresh-install step).
  - No repo-local `SessionStart` registration for `scripts/doc-status.sh`
    remains in `.claude/settings.json` — the plugin's own SessionStart
    hook covers it; a leftover repo entry prints the status line twice,
    so propose removing it.
  Report what was found broken and repaired, even if nothing else changed.

## 2. Ask the tier (fresh install only)

Ask the user: Tier 1 (real project — the system/caveats/playbook spine,
proposals, journal/notes/tasks/bugs split, openspec, experiments, desk)
or Tier 0 (small/experiment repo —
`docs/log/` only, no tracking machinery). Default to Tier 1 unless the repo
is clearly a weekend/experiment repo, and say why you're defaulting that
way.

## 3. Build the proposal

**Existing hooks check (both tiers, before touching hooks):** if
`core.hooksPath` is already set to something other than `.githooks`, or
`.githooks/` already exists with hook files this plugin didn't put there,
**stop and ask the user how to chain** (e.g. wrap the existing hook to also
exec this plugin's, or vice versa) rather than silently overwriting.

**Tier 1:**

- Create `docs/{journal,notes,proposals,tasks,bugs,system}/`, `docs/desk/`,
  and `tmp/` (each doc subdir gets a `.gitkeep` if needed for an empty dir
  to exist, except `tmp/` which is gitignored wholesale and `docs/desk/`
  which is also gitignored — see gitignore-snippet). Never create
  `docs/reference/` — it is retired; the closed-layout hook rejects it.
- Seed the spine files if absent (each a stub the repo grows into — show
  them in the proposal):
  - `docs/system.md`:

    ```markdown
    # System — how it works now

    One-page map. One line per chapter; substance lives in docs/system/.
    Update a chapter in the same commit that falsifies it.

    - system/premises.md — ground rules every design must satisfy (read before designing)
    <!-- add chapters as they are earned: architecture.md, data-flow.md, state-transitions.md, ... -->
    ```
  - `docs/system/premises.md`:

    ```markdown
    # Premises — ground rules every design must satisfy

    Named entries, never numbered — no IDs anywhere in docs. Cite a
    premise by its name in plain words. Admission test: would this
    still be true if we rewrote the entire pipeline in another language
    tomorrow? Soft cap ~15 entries.

    <!-- **<short-descriptive-name> — <the rule in one sentence>.**
         provenance: <note/experiment that established it> · consumers: <who depends on it> -->
    ```
  - `docs/caveats.md`:

    ```markdown
    # Caveats — where it fails now

    Known failure modes, limitations, data hazards. Entries are named,
    never numbered (## <short-descriptive-slug> — no IDs anywhere in
    docs); cite an entry by its name in plain words. Every entry: a
    Validity ladder read in order — Confirmed: / Mechanism: / Retracted:.
    ```
  - `docs/playbook.md`:

    ```markdown
    # Playbook — how we do things

    ## Procedures

    ## Tools
    <!-- per tool: use when ... · last-verified YYYY-MM-DD · how to invoke -->

    ## Adopted research conclusions
    <!-- one paragraph each + pointer to the dated research note -->

    ## Retired candidates
    <!-- one line per retired candidate system: name · git tag · why -->
    ```
- Create `docs/tasks/project.md` with `## Next` and `## Someday` headings
  if it does not already exist.
- Copy `templates/githooks/{pre-commit,pre-push,pre-merge-commit,commit-msg}`
  to `.githooks/`, then `chmod +x` all four.
- Copy `templates/scripts/{browse.py,doc-status.sh,docs-search.py,lenore-docs.py,doc-lint.sh,land-guard.sh,truth-candidates.sh}`
  and the plugin's `agents/doc-lint-judge.md`,
  `agents/doc-health-auditor.md`, `agents/code-doc-sync-reviewer.md`,
  `templates/scripts/doc-health.sh` (chmod +x), and
  `skills/doc-system/references/doc-hygiene-rules.md` and
  `skills/doc-system/references/reverse-drift-check.md` to `scripts/` (the committed
  lint + judge + reviewer copies are what Codex and CI invoke; Claude Code keeps using
  the plugin's own copies), then `chmod +x doc-status.sh lenore-docs.py doc-lint.sh land-guard.sh truth-candidates.sh` (`browse.py`/`docs-search.py`
  are invoked via `uv run`, executable bit optional but harmless to set).
  Mention to the user that `docs-search.py` (local semantic search, Apple
  Silicon only) is optional — its setup and troubleshooting live in
  `references/semantic-search-setup.md` in the `doc-system` skill, install
  only once grep starts missing things.
- Copy `templates/docs-CLAUDE.md` to `docs/CLAUDE.md`, replacing every
  `docs/` literal in it (including the title line) with `<docs-root>/`
  when the root is non-default.
- `git config core.hooksPath .githooks` (repo-local, once).
- `git config merge.ff false` and `git config pull.ff true` (repo-local).
  No git hook fires on a pure fast-forward merge (it is only a ref
  update), so `merge.ff false` forces every merge to create a merge
  commit — which makes `pre-merge-commit` (and its landing-flow guard)
  fire on ALL merges, manual ones included. `pull.ff true` keeps
  ordinary pulls fast-forwarding as normal.
- Symlink `AGENTS.md -> CLAUDE.md` at repo root, and `docs/AGENTS.md ->
  CLAUDE.md` beside `docs/CLAUDE.md` — skip creating a symlink that
  already points at the right target; if `AGENTS.md` exists and is
  *not* that symlink, stop and ask before overwriting it.
- Append the block from `skills/doc-system/references/rules-tier1.md`,
  with every `docs/` literal in it (including the title) replaced by
  `<docs-root>/` when the root is non-default, verbatim into the repo's
  `CLAUDE.md` (the block ships wrapped in `<!-- lenore:rules:start -->` /
  `<!-- lenore:rules:end -->` markers — keep them; they are what makes
  future upgrades surgical), followed by a line:
  `docs-system: lenore-v1 (tier 1)`, and — only when the root is
  non-default — a sibling line `docs-root: <root>` (see step 0) —
  **idempotent**: skip the append if the start marker or the
  `docs-system:` line is already present. Even on a fresh install, if
  `CLAUDE.md` already contains doc-related rules, show the user what the
  block would add next to what exists rather than appending blind — a
  project qualifier (an exception, a local naming rule, a "specs don't
  exist yet" caveat) must survive outside the managed span.
- Append `templates/gitignore-snippet` to `.gitignore` (create it if
  absent), replacing its `docs/desk/` line with `<docs-root>/desk/` when
  the root is non-default — **idempotent**: grep for the snippet's marker
  line first and skip if already present. If the marker is present but
  the block's entries differ from the current snippet (older installs
  ignored `experiments/*/data` and `experiments/*/out` instead of the
  single `/data/` store root), show the diff and propose updating the
  block.
- Create the experiment store root: `mkdir -p data/datasets
  data/experiments data/library` (gitignored — it will not survive
  clones; the activation check recreates it; `library/` holds papers and
  downloaded documents, listed by research notes). In a linked worktree,
  symlink `data -> <main worktree>/data` instead of creating real dirs.
- Create `experiments/PROMOTIONS.md` (committed, append-only — the
  pre-commit hook enforces that) with the header:

  ```markdown
  # Promotions ledger — append-only
  <!-- date | from (experiment path) | to (production path or notebook/) | why -->
  ```
- No Claude Code hook registration is needed for the status line: the
  plugin itself ships a `SessionStart` hook (no matcher, so it fires on
  startup, resume, clear, *and compact* — long auto-compacting sessions
  re-see the status line at every compaction) that runs the repo's
  committed `scripts/doc-status.sh` when present and exits silently
  elsewhere. **Upgrade path:** if an earlier install added a
  `doc-status.sh` `SessionStart` entry to this repo's
  `.claude/settings.json`, propose removing it — otherwise the status
  line prints twice per session start.
- Nothing to install for the advisory drift lint: `doc-lint.sh` runs as a
  plugin-level PreToolUse hook on Bash (from the plugin's `hooks/hooks.json`)
  in every repo where this plugin is enabled. It acts only on `git commit`
  commands that touch docs judgment-rule files or experiment run records,
  batching them (plus the affected experiments' READMEs as context, to catch
  a run contradicting a stale verdict) into one cheap Haiku check; violations block that one commit attempt with the reasons,
  and re-running the same commit unchanged proceeds (warn-once). Self-gated
  on `docs/CLAUDE.md` existing; disable with `LENORE_NO_LINT=1`.
  Always install `templates/codex-hooks.json` as `.codex/hooks.json`
  (merge, don't overwrite; install even if Codex isn't initialized in the
  project — the file is inert until a Codex session runs here): it registers
  `scripts/doc-status.sh` on Codex's `SessionStart` and `scripts/doc-lint.sh`
  as a Codex `PreToolUse` hook on Bash — the same commit-time lint, which
  auto-falls-back from `claude` (Haiku) to `codex exec` (gpt-5.6-terra,
  medium effort) as its judge backend. Codex requires per-repo hooks to be
  trusted: the first interactive `codex` session prompts once and records a
  per-hook `trusted_hash` (sha256) under `[hooks.state]` in
  `~/.codex/config.toml`; until then non-interactive `codex exec` runs skip
  the hooks (CI can pass `--dangerously-bypass-hook-trust` if it vets
  sources itself).
  Ask the user where the judgment lint should live: agent-harness hooks
  (default — right when all commits are made by Claude/Codex agents; manual
  commits never trigger a model call) or the git layer
  (`git config lenore.commitlint true` — right when the user commits
  manually or uses harnesses without hooks). Both may be on: the ok-hash
  handshake prevents double-judging.

**Tier 0:**

- Create `docs/log/`, with a `.gitkeep` inside it so the directory
  survives a fresh clone (it's otherwise empty and untracked-dir-vanishes
  on clone).
- Symlink `AGENTS.md -> CLAUDE.md` at repo root (Codex parity) — same
  existing-file check as Tier 1 above.
- Append the block from `skills/doc-system/references/rules-tier0.md`,
  with every `docs/` literal in it replaced by `<docs-root>/` when the
  root is non-default, verbatim into `CLAUDE.md`, followed by a line:
  `docs-system: lenore-v1 (tier 0)`, and — only when the root is
  non-default — a sibling line `docs-root: <root>` (see step 0) —
  idempotent (grep for the marker first), same as Tier 1.
- No hooks, no scripts, no tasks/bugs/reference machinery.

## 4. Show the proposal, then apply only on confirmation

Print every file to be created/modified and the diff for each modified
file (especially the `CLAUDE.md` append and any `.gitignore` change).
**Do not write anything until the user confirms.** Once confirmed, apply
in the order above so a failure partway through leaves a legible partial
state (hooks/scripts before the `CLAUDE.md` marker line, so a re-run can
detect "no marker yet" and resume).

## 5. Offer migration of legacy files (Tier 1 only, confirmable per item)

If any of these exist, propose — as separate, individually confirmable
diffs — the migration steps:

- `decisions.md` → split: still-true constraints into `CLAUDE.md`/specs;
  the rest becomes dated `docs/journal/` files (dated from git blame/log),
  IDs and supersession markers stripped.
- `state.md` → task content into `docs/tasks/project.md`; architecture
  content discarded (offer to generate a fresh dated architecture note
  instead); history backfilled as journal files for the 5-10 pivotal
  moments only — ask the user which those are, don't guess.
- `pending.md` / `TASKS.md` / `user-to-do.md` → sorted into
  `docs/tasks/project.md` under Next/Someday.
- Old reports/explorations/handoffs → `docs/notes/`, date-prefixed from
  git history.
- `docs/reference/` (pre-2026-08-20 installs) → split per file, shown as
  individually confirmable moves: external-tool how-tos into
  `docs/playbook.md` (## Tools, with a last-verified date set to the
  file's last commit date); internal explanations into `docs/system/`
  chapters; anything that was really dated research into `docs/notes/`
  with a date prefix from git history. Delete the empty dir last.
- A top-level `research/` dir (user habit) → each research effort becomes
  `docs/notes/YYYY-MM-DD-research-<topic>.md`, or a dated bundle dir if
  multi-file; PDFs move to `data/library/<topic>/` and get listed in the
  note. Date from git history.
- `docs/proposals/` files without front-matter → propose adding
  `status:` (infer from any status text in the body; default `proposed`)
  and a task pointer line in `project.md` for each `proposed`/`deferred`
  one.
- Undated dirs in `experiments/` that are really alternative
  architectures → propose `kind: candidate-system` front-matter + a
  document-map README section instead of forcing the dated/runNNN shape.
- `experiments/*/README.md` missing front-matter → propose adding
  `status`/`question`/`verdict`/`concluded` fields (question is required
  by the template). Legacy layout: propose renaming `runs/` to
  `notebook/`, creating the `data -> ../../data/experiments/<name>`
  symlink plus the store `{regen,keep,out}` trio, and moving loose
  output files into the store.

Never delete the legacy file until its replacement is written and the user
has confirmed the diff. This mirrors the standing rule that "deleting or pruning requires
showing the diff" rule.

## 6. Close out

No follow-up command is needed. Point the user at `uv run scripts/browse.py` to confirm the install looks
right, and remind them the pre-commit/pre-push hooks are now live for every
future commit and push in this clone.
