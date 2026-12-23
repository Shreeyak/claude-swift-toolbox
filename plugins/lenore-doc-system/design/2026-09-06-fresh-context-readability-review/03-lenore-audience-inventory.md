# What Lenore's design says about who reads each document — inventory by a Sonnet agent

Read-only survey of README.md, skills/doc-system/SKILL.md, references/rules-tier1.md, routing.md, doc-hygiene-rules.md, doc-guidance.md, templates/docs-CLAUDE.md and the 2026-08-18 taxonomy review. Locators are relative to the plugin root. The agent's report follows, unedited except for heading levels.

## Audience table

| Doc class | Reader (stated) | Writer must assume reader knows | Shape rule | Truth vs history |
|---|---|---|---|---|
| Journal entry | Unstated — routing.md:10 sends "why is the code shaped like this" to journal for whoever asks, human or agent; feeds the human-only stakeholder brief (README.md:35-47) without being read directly by a lay human | Commit hashes, named experiments (self-defining per hygiene rule) | First line = event sentence; ≤10 lines/150 words; no headers/bullets/code; catch-up = ~20 lines (SKILL.md:148-156) | HISTORY, explicit: "non-authoritative history... never treated as a source of current truth" (rules-tier1.md:16-18) |
| Note | Unstated; `browse.py` display (doc-guidance.md:78-79) implies both an agent scanning and a human via the desk | "Notes are never authority" (routing.md:71-75) | Line 1 = one-sentence summary; immutable; bundle needs `index.md` (rules-tier1.md:86-99) | HISTORY |
| Bug | Unstated (implicitly the fixing session/agent) | Nothing beyond the anchor itself | One-line symptom + ≤5 lines (rules-tier1.md:100-105) | Neither — a disposable live queue (doc-guidance.md:67) |
| Task entry (`project.md`) | EXPLICIT — "a competent developer with none of the writing session's context" (doc-guidance.md:41-43) | Nothing — every referent must be locatable from the repo alone | One-line title + ≤5 lines; overflow → note (rules-tier1.md:83-85) | Working queue |
| Branch task file | This session's owner; other sessions read it "read-only" (doc-guidance.md:31-32) | UNSTATED — no self-containedness rule at all | Optional `## Stakeholder notes` (rules-tier1.md:73-82) | Disposable scratch |
| Proposal | Unstated; implied both | Unstated | `status:` front-matter + mandatory task pointer (rules-tier1.md:46-52) | "the ONE revisable dated class" |
| Spine chapter (`docs/system/`) | EXPLICIT human: "model.md as a single file is too much — user won't read a file that large" (05-synthesis.md:47-48); also agents before touching a subsystem | Wants "how it works now," no narrative | Hub + chapters, soft cap ~8, update in the falsifying commit (doc-guidance.md:120-125) | CURRENT TRUTH (rules-tier1.md:19-22) |
| Caveat entry | Unstated | Reads the Validity ladder "in order" (rules-tier1.md:24) | Named heading, Confirmed/Mechanism/Retracted | CURRENT TRUTH |
| Playbook entry | Unstated | Nothing beyond the format | use-when + last-verified (doc-guidance.md:149-154) | CURRENT TRUTH |
| Premises entry | EXPLICIT agent audience — "Before drafting a proposal, design, or experiment, read docs/system/premises.md" (rules-tier1.md:42-45) | The admission test | Named; `provenance:` + `consumers:`; soft cap ~15 | CURRENT TRUTH |
| Experiment README | EXPLICIT agent audience — "Picking an experiment back up: Read its README, then `cat notebook/*.md`" (SKILL.md:132) | Distilled truth, "no narrative" | Front-matter status/question/verdict; fixed heading order (rules-tier1.md:106-117) | CURRENT TRUTH |
| Notebook run entry | Agent doing catch-up via `cat notebook/*.md` | Will reproduce from the anchors | `# runNNN`; line-1 outcome; command/commit/inputs/outputs; What happened + Interpretation (doc-guidance.md:293-301) | HISTORY |
| Stakeholder brief | EXPLICIT — "readers with zero technical knowledge" (README.md:39-40) | Nothing: Hook→Problem→Why→Explanation→Example→Takeaway→CTA | One self-contained HTML note | Compiled snapshot |
| Openspec spec | Unstated by Lenore | Unstated | "updated in the same commit as the code" (rules-tier1.md:19) | CURRENT TRUTH |

## Self-containedness rules

- Task entries: "must be readable with none of this session's context: name the files, commits, and parameters — no 'the fix' / 'the sweep' shorthand" (rules-tier1.md:139-141); "must pass the stranger test — every referent locatable from the repo alone" (SKILL.md:129).
- Session-opaque references (doc-hygiene-rules.md:51-71): "Every name a doc uses must be resolvable by a fresh reader with only the repo... defined near first use or resolves to a canonical artifact." Applies to journal/notes ("highest value: these files are immutable"), living docs, code docstrings.
- Notes/journal line-1 summary (rules-tier1.md:128-129) — a shape rule, not a self-containedness rule.
- Gaps: branch task files are exempt ("write freely"); bugs have no "readable cold" language; the present-tense rule explicitly does NOT apply to journal and notes; proposals, playbook, caveats, premises have no callout beyond the general living-doc rule.

## Entry points

- Starting a new task/design: root CLAUDE.md (auto) → docs/system/premises.md → grep or browse.py over notes and experiment READMEs → the routing-table target. Four files minimum (rules-tier1.md:42-45, SKILL.md:121).
- Continuing existing work: "Read its README, then `cat notebook/*.md`" (SKILL.md:132). The 2026-08-18 design (02-agent-workflow.md:24-30) said a SessionStart should read only root CLAUDE.md, the active branch task and active openspec change, and the status line — "not automatically read journal, notes, literature, tool references, or every spec."
- Current-state question: routing.md's "Who answers which question" table (lines 8-23): hub then chapter (2 files); caveats directly (1 file).

## Human-reader provisions

The stakeholder brief (README.md:35-47); the desk (doc-guidance.md:404-409, "a human-facing reading set"); browse.py first-line summaries (doc-guidance.md:78-79); the spine's hub-and-chapter split, justified by "user won't read a file that large" (05-synthesis.md:47-48). Everywhere except the brief, the design assumes "a competent contributor" (01-information-architecture.md:34) with no vocabulary scaffolding.

## Context cost

- templates/docs-CLAUDE.md (becomes docs/CLAUDE.md, read on demand): 3,689 words.
- references/rules-tier1.md (the block setup pastes into the project's root CLAUDE.md, auto-loaded every session): 1,817 words; the live project CLAUDE.md is 1,823.
- skills/doc-system/SKILL.md: 3,405 words, loaded only on skill invocation.
- SessionStart hook injects one status line, not rules (SKILL.md:41-42).
- Net standing per-session cost in a set-up repo ≈ 1,817 words of rules, before the user's global CLAUDE.md.

## Where human-intent and agent-intent pull apart

- Spine granularity: the human wants small browsable chapters (05-synthesis.md:47-48); the agent design warns docs "rot if not read" and agents with "strong recency bias" under-read many small files (02-agent-workflow.md:4, 34-35).
- Immutability vs currency: many small immutable files serve agents (no merge conflicts, clear provenance); the human loses a single up-to-date narrative and must read the journal in date order — the gap the stakeholder brief patches on demand.
- No entry IDs vs reference by name: the rule targets an agent tendency ("agents number, renumber, police, and cross-reference by ID", 07-final-design.md:127-129) and costs the human the conversational shorthand.
- Session-opaque-reference rule vs branch-file freedom: journal/notes must be resolvable cold; branch task files are exempt, yet "other sessions read it" — a sibling agent is a first-class reader of the one class exempted from the rule.
