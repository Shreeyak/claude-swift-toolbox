---
status: proposed
created: 2026-09-03
artifact:
---

# Should this repository run the Lenore doc system itself?

Verdict: yes, Tier 1, with three adaptations. The evidence is that this
repo already has every failure the system exists to prevent, in miniature.

## Evidence (2026-09-03, branch claude/lenore-doc-organization-wqj879)

- **No agent hub.** There is no root `CLAUDE.md`. A session in this repo
  has no rules, no tier, no pointer to where anything lives; the plugin's
  own doctrine is invisible to an agent working on the plugin.
- **An undocumented recurring procedure.** Every plugin release is two
  commits: the version bump, then "Repin codex skill raw URLs to
  <sha>". Twenty-plus such commits in the log; no script, no doc, no
  playbook. This is exactly the procedural knowledge the playbook exists
  to hold, and it lives only in the author's head and `git log`.
- **Hub-to-chapter drift, live.** `.claude-plugin/marketplace.json`
  lists lenore-doc-system at version 0.1.0; the plugin's own
  `plugin.json` says 0.9.1. The marketplace file is a hand-maintained
  map that nobody re-verified. The same drift the playbook proposal's
  counter would catch.
- **A stale tracking doc on the deny list.** Root `CHANGELOG.md` stops
  at 1.1.0 / 2026-08-05 while the plugin went 0.5.0 to 0.9.1 after that
  date. Lenore's pre-commit hook rejects adding a `CHANGELOG.md`
  precisely because hand-kept changelogs rot; this one proves the point.
- **History with ordering prefixes.** `design/2026-08-18-taxonomy-review/`
  files are numbered 00 to 07, the ordering-prefix pattern the hygiene
  rulebook calls "IDs wearing a slug costume". It predates the rule, but
  the reference implementation carries the anti-pattern.
- **Proposals with no home.** This round's proposals (nightly
  maintenance, session brief, cloud search, playbook hub) had nowhere
  doctrinal to go and sit in `design/` as proposal-shaped files.
- **Procedures documented for other repos, not this one.** SKILL.md tells
  adopters to run `tests/doc-lint/run-suite.sh` before changing the judge
  prompt. That is a procedure of this repo, filed as doctrine for others.

## Why it matters beyond tidiness

The plugin author is the person best placed to feel every friction in
the system. Every hook false positive, every awkward filing, every
missing counter shows up first in the repo where the system is built,
if the system runs there. Today none of it does.

## Adaptations

1. **CHANGELOG.md goes.** Plugin consumers get release notes from git
   tags and GitHub releases; the project's own story is the journal.
   Keeping it would need a deny-list exemption, and it is already stale.
   Delete it in the setup migration with the diff shown.
2. **`design/` becomes note bundles.** `docs/notes/2026-08-18-taxonomy-
   review/` with the current `00-README.md` as `index.md` and the
   members renamed without numeric prefixes (git history keeps the
   originals). Members are other agents' reports, which is the bundle
   criterion exactly. This round's `design/2026-09-03-maintenance-and-
   retrieval/` splits: proposals to `docs/proposals/` with their pointers
   in `docs/tasks/project.md`, the dry-run report to `docs/notes/`.
3. **The spine seeds with real content on day one**, not stubs:
   - `docs/system/architecture.md` — the three agents and one rulebook,
     the two hook layers (git hooks in the repo, harness hooks in the
     plugin), the copied-into-repo scripts versus the plugin's canonical
     copies and which is authoritative when. Today this is spread across
     README.md and SKILL.md.
   - `docs/playbook/release-a-plugin.md` — bump `plugin.json` and
     `marketplace.json` together, `claude plugin validate .`, commit,
     repin the codex skill's raw URLs (turn the manual step into
     `scripts/repin-codex-urls.sh`), tag.
   - `docs/playbook/change-the-doc-lint-judge.md` — run the regression
     suite, what a `borderline_*` flip means.
   - `docs/caveats.md` — known limitations of the hooks (web-UI merges,
     `--no-verify`, clones without activation).

## Costs

- The landing flow on every feature branch. This repo already works in
  feature branches (`feat/dart-language-server` merged 2026-08); the
  ceremony is the product being tested.
- Hooks active in the clone. The plugin's own tests write under
  `plugins/lenore-doc-system/tests/`, not `docs/`, so the closed-layout
  check does not interfere.
- One-time migration, propose-then-apply, via `/lenore-doc-system:setup`
  once this branch lands.

## Steps

1. Land this branch.
2. Run `/lenore-doc-system:setup` here; take the Tier 1 path; accept the
   migration diffs for CHANGELOG.md, `design/`, and marketplace.json.
3. Write the three spine chapters above from the existing README and
   SKILL.md text; add the repin script.
4. Move this round's proposals into `docs/proposals/` with pointers.

## Done condition

An agent opening this repo reads a `CLAUDE.md` that names the tier,
finds the release procedure in the playbook, and can file a proposal
about the plugin in the place the plugin tells everyone else to file one.
