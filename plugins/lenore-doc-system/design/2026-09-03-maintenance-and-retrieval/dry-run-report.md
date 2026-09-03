Sonnet dry run of the playbook redesign: both shapes reached the right procedure, the proposed shape reached it first and with less exploratory reading, and the verified-by-use rule as first drafted produced a false last-verified stamp on a stub run.

# Dry run — 2026-09-03

Six Sonnet agents against two mockup repos of a small service ("Orchard":
FastAPI API, TypeScript screens from Figma, EC2 staging/prod, three
procedures: figma-to-code, ec2-ops, testing-and-ci). Scripts were stubs
that print what they would do. Mockup A is today's Lenore shape (one
playbook file, three inline procedures, no push). Mockup B is the
proposal (hub + chapters, use-when/last-verified envelope, a
session-start line listing the map, a project rule to consult it, a
one-line `deploy/CLAUDE.md`). Behavioral agents were given a user task
and told nothing about the test. Critique agents read the proposal, the
doctrine, and both mockups.

Caveats on the method: the mockup has about twenty-five files and one
doc that holds procedures, so a directory listing or a single grep
lands on the playbook. Real repos are larger and noisier; the control's
success here is an upper bound. Subagents cannot receive a real
SessionStart hook or nested-CLAUDE.md loading, so both were simulated
in the prompt or left for the agent to find by reading.

## Behavioral runs

| Run | Read order until the procedure | Followed it | Notes |
|---|---|---|---|
| A ops ("staging is down") | CLAUDE.md, ls, `deploy/ec2.sh`, playbook (3rd) | yes | Read the script before the procedure; found the playbook via the rules block and a listing |
| B ops | CLAUDE.md, playbook hub, `ec2-ops` chapter (3rd), `deploy/CLAUDE.md`, script | yes | Then bumped last-verified in hub AND chapter and committed, citing the project rule, on a stub run |
| A Figma ("implement Forgot Password") | CLAUDE.md, survey, tokens, registry, Login.tsx, Login.md, notes script, grep "figma", playbook (6th) | yes, stopped at the Section warning | Five code files before the procedure; found it by grepping the user's word |
| B Figma | CLAUDE.md, playbook hub, `figma-to-code` chapter (3rd) | yes, stopped at the Section warning | Read the procedure before any code |

What this shows:

- **The Tier 1 rules block already routes procedural tasks to the
  playbook**, at least on Sonnet in a small repo. Both control runs
  found and followed the procedure. The 2026-08-18 assumption that
  agents "rarely browse just in case" was not what limited the control;
  repo size would be.
- **The proposed shape moves the procedure read to position two or
  three and removes the exploratory reads.** In the Figma control the
  agent read five implementation files and then grepped for the user's
  word before it found the procedure; in the proposal it read the hub
  and the chapter and nothing else first.
- **Verified-by-use, as first written, is unsafe.** The B ops agent
  treated one successful stub run as proof, stamped two dates, and
  committed. A single run must never stamp; the agent records evidence
  and the human approves at a landing or a maintenance review. The
  proposal was rewritten accordingly (see the playbook proposal).
- **Dates in two places drift on the first bump.** The same run edited
  the hub's date and the chapter's date together; a less careful run
  would have edited one. last-verified lives only on the chapter.
- **Both critics judged the push line effective for a lexical reason:**
  the user's words ("staging", "Figma") appear in the use-when text.
  Use-when lines must be written in the words a user would type,
  verb-first, front-loaded. This is now writing guidance in the
  proposal and a length cap in the envelope.

## Critique: agent-behavior judge

Verdict: directionally sound; the push line's effectiveness is lexical
and must be designed for; the self-stamp rule will not survive task
pressure; nothing fires at the moment of risk.

Adopted:

- Use-when written verb-first with the literal trigger phrases a user
  would say.
- Push line cap by count and characters; it reprints on every
  compaction, so it must stay small. Last-verified off the pushed line.
- The nested `deploy/CLAUDE.md` earns its place because it fires when
  the directory is touched, several turns after the session-start line
  has scrolled out of attention. Keep it rare.
- Gate the action, not the read: a PreToolUse guard on dangerous
  command prefixes that surfaces the chapter before the call proceeds,
  on the pattern of the existing landing merge guard. Adopted as the
  `guards:` line in the chapter envelope.
- `browse.py spine` emitted empty rows for structural headers; filter.

## Critique: adversarial doctrine review

Verdict: workable but enforces presence of shape, not consistency of
content, and caps the display rather than the store.

Adopted:

- Hub-to-chapter text drift is invisible to a bijection check. Fix:
  one source of truth. The chapter's `use when:` line is authoritative;
  the hub line must match it verbatim, hook-checked, with the exact
  corrected line printed on failure.
- The envelope check would false-positive on structural headers
  (`## Tools`, `## Retired candidates`). Fix: the four section headers
  are fixed `##`; inline entries are `###`; chapters are files.
- Cap the store, not just the push: a soft total-entry cap in the
  status line, and the push prints the true overflow count.
- Use-when gets a one-line, 120-character cap like every other entry
  shape.
- last-verified only on the chapter (same finding as the judge).
- Settled-decision conflicts: the hub is precedented by system.md and
  is acceptable only with the verbatim-match rule; slugs are names,
  not IDs; the push line stays informational, the imperative stays in
  the rules block.

Considered and not adopted:

- Routing every "library X breaks if Y" sentence into `docs/caveats.md`
  with its Validity ladder. Right for standalone hazards, wrong for the
  one-clause "why" that keeps a procedure step from being reverted;
  moving those fragments the procedures. The proposal uses an inline
  `[verify: <condition>]` marker for claims embedded in living prose and
  leaves caveats for hazards.

## What changed in the proposal because of this run

1. Verified-by-use: agent records evidence, never stamps; human
   approves at landing or maintenance review; the hook blocks
   last-verified edits outside those two paths.
2. Hub line text must equal the chapter's use-when verbatim
   (hook-checked); no date on hub lines.
3. Envelope: `##` sections fixed, `###` inline entries, chapters as
   files; use-when one line, 120 characters, verb-first.
4. New `guards:` line and a PreToolUse guard for command prefixes and
   paths; nested CLAUDE.md demoted to optional guidance.
5. Caps: 20 entries total (status-line nag), push shows 15 with a true
   overflow count.
6. `[verify: <condition>]` markers for drift-prone claims, checked
   deterministically against manifests when the condition names a
   package, otherwise reviewed in rotation.
