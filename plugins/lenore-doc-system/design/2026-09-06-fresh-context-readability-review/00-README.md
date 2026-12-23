# Fresh-context readability review of Lenore, using research-grid-detection as the specimen

Lenore's docs in research-grid-detection answer agents correctly but expensively, and answer a cold human reader barely at all: seven single-file cold reads scored the journal 1-2/5 and the task entry 2/5, while thirteen task-driven Sonnet sessions all reached the right k1 answer at a cost set by how many files the doctrine made them open, not by how big the files were.

Bundle members: `01-cold-reader-reports.md` (seven fresh Haiku/Sonnet readers, one file each), `02-adversarial-agent-experiments.md` (a Fable agent's thirteen `claude -p` Sonnet sessions at low and high effort, graded against ground truth, with proposals P1-P8), `03-lenore-audience-inventory.md` (what the design says about who reads each doc class), `sessions/` (per-session tool sequences and the runner scripts). Specimen repo: research-grid-detection at 5f5222f, one day old, 30k words of docs across 3 journal entries, 2 proposals, 4 caveats, 1 spine chapter, 2 experiment READMEs and 19 notebook entries.

## How the investigation was run, and how to keep running it

Three probes, each answering a different question.

Cold reads answer "what does a reader with no context get from one file". A fresh Haiku or Sonnet agent, told it is a new engineer or a product manager, may open exactly one file and must report what it understood, every term it could not resolve, what it would need to ask, and a rewrite. Haiku is the better proxy for a tired human: it resolves less from general knowledge (Sonnet quietly filled in "plumb-line" and "Brown-Conrady" from training), so its gaps are closer to the user's own reaction to the journal entry.

Task-driven sessions answer "what does an agent actually open, and what does it cost". `env -u CLAUDECODE claude -p` from the repo root, Sonnet, `--effort low` and `--effort high`, read-only tool allowlist, stream-json captured, graded against a ground truth written down before the runs. Four scenarios: start the Next task, catch up from fresh context, a direct question with a stale-number trap, cold orientation. One limit to state plainly: Sonnet emitted no thinking text in print mode at either effort, only thinking-token counts, so the "patterns" in `02-` rest on tool-call sequences and the agents' own visible reasoning, not on hidden traces. Rerunning with a model that returns thinking, or with `--include-partial-messages`, is the first thing to try if trace-level evidence is wanted.

The design inventory answers "what did Lenore intend". It is the control: a critique that targets a rule's intent rather than its wording.

To make this repeatable, the runner in `sessions/run.sh` plus the four prompts and the ground-truth block in `02-` are already a benchmark. The proposal is to promote them to `tests/readability/` in this plugin, with a scenario file per specimen repo, and to rerun the affected scenario after every rule change (each proposal in `02-` names the rerun that verifies it). Two specimen repos would be better than one; this repo is a day old and has no openspec, no notes, no bugs, so several rule classes went unexercised.

## Findings

The human and the fresh agent want the same three things, and the docs give neither of them. They want the answer before the history, one home per fact, and vocabulary defined where it is used. The reason both audiences fail is the same in each case, so most fixes serve both.

**Nothing reachable from the journal says what the project is.** Both journal readers could not say what instrument the calibration serves, and the Sonnet reader learned the word "grid" from the file path. The one-page map `docs/system.md` "tells me where to look, not what the words mean" (reader 3). The cold-orientation sessions (D) read `docs/system.md` first and got a correct summary in 360 words, because agents compensate by opening a second file; a human stops. Lenore has no orientation slot: the spine hub is a table of contents by rule ("one line per chapter"), premises are ground rules, and the stakeholder brief is compiled on demand at landing.

**The journal's shape rule produces the sentence the user could not read.** "Name experiments and restate verdicts inline" yields "LSD chaining wins, k1-only fixed-center model (k1=0.1231)": a verdict in the project's own vocabulary. Every reader asked the same first question, what is this for. At the same time the journal was the cheapest correct entry point for agents (D sessions, $0.22, 150 words), so the shape is right for one audience and wrong for the other. The audience inventory confirms the design never states who the journal is for.

**Living docs carry history in place, with the live reading last.** The caveat named neubauer-triple-line-fusion-unstable puts its current scope in the `Retracted:` rung at the bottom of 599 words; the Haiku reader called the ladder "temporal backward" and one session read 930 words for a five-line answer. The spine chapter opens with a confident present-tense description of a pipeline that has no number, then spends roughly 60% of its 2,354 words on retracted beliefs (reader 7, PM proxy: "misleading by omission"; three agent sessions ingested all of it). The rule "update a chapter in the same commit that falsifies it" says nothing about where the falsified text goes, so it stays, flagged FIXED.

**Two homes for current truth, and the wrong one is stale.** The doctrine names experiment READMEs as current truth alongside the spine. The concluded README still recommends k1=0.1231 as "current best, PROVISIONAL" and says the redetection is "not done yet". Reader 5 found "Final", "provisional" and "superseded" describing the same number in four places of one file. Agents that started from the README stopped there ("the README was already authoritative"), skipped the task file a grep had listed, and gave a generic next step; the sessions that started from the spine were cheaper and more precise. No rule says which wins.

**The same finding is restated in eight to twelve files.** The endpoint-trim result appears in 8 files, the 80% endpoint statistic in 9, k1=0.1231 in 12. One high-effort session met the trim finding four times on the way to one answer. README sections and spine entries are each required to be self-contained, so each restates the figures.

**Task entries name numbers the code does not enforce.** The Next entry says r_d 0.62; the fitting script's gate is 0.70. All three new-task sessions spent one to five tool calls reconciling it, the single largest waste in those traces. The stranger test in the rules asks for named parameters, not for the parameter the named code uses.

**An immutable file describes the working tree.** The latest journal entry ends "uncommitted"; both orientation sessions reported that as current state after the commit had landed.

**Cost is turns, not words.** Every session paid about 60k tokens of context before its first action, and Lenore's share of that is about 5% (the 1,823-word project CLAUDE.md plus a status line); the rest is the harness system prompt, some 200 tool schemas and 160 slash commands from other plugins. Each turn re-reads the cached prefix, so a 19-turn session cost 892k cache-read tokens against a 2-turn session's 60k. Shrinking the rules buys almost nothing; making the first file an agent opens answer the question buys everything.

**What worked, and should be protected.** Slug-named caveats (one grep found the entry and all eight citations); the one-sentence journal line as an agent entry point; `grep -H "^verdict:"` from CLAUDE.md, used verbatim; a section heading that states the answer, which let one session answer from a single grep; and the commit subject "k1 still uncalibrated", which reached two sessions through the system prompt's recent-commits block at zero tool calls. Never opened in thirteen sessions: browse.py, docs-search.py, docs/CLAUDE.md, premises.md, and any of the 19 notebook entries (9,500 words). Notebook cost falls entirely on the writer and on the READMEs that mirror them.

## Which documents are for whom

The inventory shows Lenore declares a reader for five of thirteen doc classes. The proposal is to declare all of them, because the shape rules only make sense once the reader is named:

- Human catch-up, plain words: journal line 1, the orientation paragraph (new), the stakeholder brief, the desk.
- Both audiences, answer first: spine chapters, caveats, premises, playbook. These need a status line at the top and vocabulary defined at first use.
- Agent with fresh context, stranger test: task entries, proposals, experiment README front-matter, bugs.
- Writer-side evidence, rarely read: notebook entries, notes. Their shape should minimise writing cost (evidence, anchors, one interpretation paragraph; the Haiku reader judged 35-40% of a run entry cuttable).

The one real tension between audiences is history in place. A human who follows the project daily wants to see a belief reverse where it lived; a cold reader of either kind wants the live reading first and the reversal elsewhere. The recommendation is live-first with the history moved to a dated note, because the daily follower also has the journal, and because the cost of the current shape was measured on both audiences. That is the user's call and is flagged as such in P3.

## Proposals

Numbered P1-P8 in `02-` with rule text, agent benefit, human cost and the verifying rerun. Ranked here, with the human-side additions this synthesis adds.

1. Superseded marker and precedence (P1): concluded READMEs get a one-line `superseded-by:` front-matter field naming the file and the claim; where a README and a spine chapter disagree, the chapter wins. Fixes the stale-README detour and the generic next step.
2. Task entries cite the parameter the named code enforces, with its symbol (P5). Fixes the largest single waste in the new-task traces.
3. An orientation paragraph at the top of `docs/system.md` (new): 100-150 words on what the product is, what the instrument produces, what the pipeline must do, plus a glossary of the project's ten or so recurring terms defined in one line each. Every cold reader asked for exactly this; agents read the hub first when cold. This is the smallest change with the largest effect on the user's own complaint.
4. Journal line 1 written for a human (new, replaces the current shape rule): "what changed for the project, in plain words, then the finding in parentheses with the experiment name". The Sonnet reader's 67-word rewrite is the target register; the current 13-word line is the anti-pattern. Pair with P7 (the commit subject is the journal line) so the same sentence reaches agents for free.
5. Journal entries never describe the working tree (P2).
6. Live rung first in caveats and chapters, history to a dated note (P3). Largest word savings; the human trade-off is stated above.
7. One home per number, others cite by name (P4). Weakens README self-containment, which P1 already subordinates to the chapter.
8. Render CLAUDE.md rules per repo, dropping absent machinery (P6); browse.py shows the experiment name and a two-sentence verdict (P8, unmeasured).
9. Promote the runner and scenarios to a readability benchmark in this plugin, and add the single-file cold read as a lint the doc-lint-judge can run on a journal line: "could a reader who knows the domain but not the project say what this is for".
